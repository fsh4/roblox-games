-- Step 6, the journey core (D2-D4, E1): lays this run's Region 1 chunks in seeded order, streams them in and out
-- around the caravan, walks the caravan head along the road at camel pace, keeps the katar slots, applies
-- "the caravan waits" (120 / 200 studs), rests at stops and counts the km. Camels (CamelService) read their slot here.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Journey = require(ReplicatedStorage.Shared.Journey)
local Net = require(ReplicatedStorage.Shared.Net)

local CW = Config.CAMEL.WALK
local LOAD_BEHIND, LOAD_AHEAD = 450, 900
local UNLOAD_SLACK = 250
local TILE = 400
local TILE_LATERAL = 420

local JourneyService = {}

local S = {
	chunks = nil,
	length = 0,
	headS = 0,
	speed = 0,
	mode = "Depart",
	timer = 0,
	restAt = nil,
	stops = {},
	katar = {}, -- ordered camel states
	loaded = {}, -- chunk index -> model
	tiles = {}, -- "ix,iz" -> part
	nowaitUntil = 0,
	halted = false,
	trackers = {}, -- extra positions (tests): name -> fn() -> Vector3?
	clock = 0,
	streamT = 0,
	attrT = 0,
}
JourneyService.state = S

local folder, chunkFolder, groundFolder
local templates = {}

local function setAttr(inst, k, v)
	if inst:GetAttribute(k) ~= v then
		inst:SetAttribute(k, v)
	end
end

local function hrp(player)
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		return ch:FindFirstChild("HumanoidRootPart")
	end
	return nil
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- every position the wait rule and the streaming care about: players and test walkers
local function trackedPositions()
	local out = {}
	for _, p in Players:GetPlayers() do
		local r = hrp(p)
		if r then
			table.insert(out, { name = p.DisplayName, pos = r.Position, player = p })
		end
	end
	for name, fn in S.trackers do
		local pos = fn()
		if pos then
			table.insert(out, { name = name, pos = pos })
		end
	end
	return out
end

-- chunks ---------------------------------------------------------------------------------------------

local function readTemplates(kit)
	local list = {}
	for _, m in kit:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("Length") then
			templates[m:GetAttribute("ChunkId")] = m
			table.insert(list, { id = m:GetAttribute("ChunkId"), length = m:GetAttribute("Length"), fixed = m:GetAttribute("Fixed") })
		end
	end
	return list
end

local function jointPad(c, parent)
	local p = Instance.new("Part")
	p.Name = "Joint"
	p.Shape = Enum.PartType.Cylinder
	p.Anchored = true
	p.Size = Vector3.new(0.32, Journey.ROAD_W + 4, Journey.ROAD_W + 4)
	p.CFrame = CFrame.new(c.cf.Position + Vector3.new(0, 0.16, 0)) * CFrame.Angles(0, 0, math.rad(90))
	p.Color = Color3.fromRGB(214, 172, 124)
	p.Material = Enum.Material.Plastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
end

local function milestone(parent, km, pos, look)
	local right = look:Cross(Vector3.yAxis)
	local base = CFrame.lookAt(pos + right * (Journey.ROAD_W / 2 + 3.5), pos + right * (Journey.ROAD_W / 2 + 3.5) - look)
	local function block(name, size, y, color)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = size
		p.CFrame = base * CFrame.new(0, y, 0)
		p.Color = color
		p.Material = Enum.Material.Plastic
		p.Parent = parent
		return p
	end
	block("MilestoneBase", Vector3.new(2.4, 0.6, 1.8), 0.3, Color3.fromRGB(222, 178, 130))
	local face = block("Milestone", Vector3.new(1.8, 3.4, 1.0), 2.3, Color3.fromRGB(240, 212, 170))
	block("MilestoneCap", Vector3.new(2.0, 0.5, 1.2), 4.25, Color3.fromRGB(222, 178, 130))
	face:SetAttribute("Km", km)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.4
	gui.MaxDistance = 160
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.FontFace = Font.new("rbxasset://fonts/families/Fondamento.json", Enum.FontWeight.Bold)
	t.Text = tostring(km) .. "\nkm"
	t.TextSize = 34
	t.TextColor3 = Color3.fromRGB(92, 58, 38)
	t.Parent = gui
	gui.Parent = face
end

local function loadChunk(i)
	if S.loaded[i] then
		return S.loaded[i]
	end
	local c = S.chunks[i]
	local model = templates[c.id]:Clone()
	model.Name = string.format("%02d_%s", i, c.id)
	model:SetAttribute("Index", i)
	model:SetAttribute("S0", c.s0)
	local parts, cfs = {}, {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			table.insert(parts, d)
			table.insert(cfs, c.cf * d.CFrame)
		end
	end
	for n, p in parts do
		p.CFrame = cfs[n]
	end
	if i > 1 then
		jointPad(c, model)
	end
	local first = math.ceil(c.s0 / Journey.KM)
	for km = math.max(first, 1), math.floor((c.s1 - 1) / Journey.KM) do
		local pos, look = Journey.pointAt(S.chunks, km * Journey.KM)
		milestone(model, km, pos, look)
	end
	model.Parent = chunkFolder
	S.loaded[i] = model
	return model
end

local function unloadChunk(i)
	local m = S.loaded[i]
	if m then
		S.loaded[i] = nil
		m:Destroy()
	end
end

-- ground: big sand tiles on a grid, kept under the loaded road and around every player
local function tileKey(ix, iz)
	return ix .. "," .. iz
end

local function wantTilesAround(set, pos, r)
	local x0, x1 = math.floor((pos.X - r) / TILE), math.floor((pos.X + r) / TILE)
	local z0, z1 = math.floor((pos.Z - r) / TILE), math.floor((pos.Z + r) / TILE)
	for ix = x0, x1 do
		for iz = z0, z1 do
			set[tileKey(ix, iz)] = Vector2.new(ix, iz)
		end
	end
end

local function updateGround(points)
	local want = {}
	for i in S.loaded do
		local c = S.chunks[i]
		local a = 0
		while a <= c.length do
			local p = c.cf * CFrame.new(0, 0, -a)
			for _, lat in { -TILE_LATERAL, 0, TILE_LATERAL } do
				wantTilesAround(want, (p * CFrame.new(lat, 0, 0)).Position, 0)
			end
			a += TILE / 2
		end
	end
	for _, pos in points do
		wantTilesAround(want, pos, 260)
	end
	for key, part in S.tiles do
		if not want[key] then
			part:Destroy()
			S.tiles[key] = nil
		end
	end
	for key, ij in want do
		if not S.tiles[key] then
			local p = Instance.new("Part")
			p.Name = "Sand"
			p.Anchored = true
			p.Size = Vector3.new(TILE, 4, TILE)
			p.CFrame = CFrame.new((ij.X + 0.5) * TILE, -2, (ij.Y + 0.5) * TILE)
			p.Color = Color3.fromRGB(226, 190, 134)
			p.Material = Enum.Material.Plastic
			p.TopSurface = Enum.SurfaceType.Studs
			p.Parent = groundFolder
			S.tiles[key] = p
		end
	end
end

function JourneyService.stream()
	local sMin, sMax = S.headS, S.headS
	local points = { (Journey.pointAt(S.chunks, S.headS)) }
	for _, st in S.katar do
		local root = st.model:FindFirstChild("Root")
		if root then
			table.insert(points, root.Position)
		end
	end
	for _, t in trackedPositions() do
		table.insert(points, t.pos)
	end
	for _, pos in points do
		local s, _, d = Journey.project(S.chunks, pos)
		if d < 600 then
			sMin, sMax = math.min(sMin, s), math.max(sMax, s)
		end
	end
	for i, c in S.chunks do
		local inRange = c.s1 > sMin - LOAD_BEHIND and c.s0 < sMax + LOAD_AHEAD
		local keep = c.s1 > sMin - LOAD_BEHIND - UNLOAD_SLACK and c.s0 < sMax + LOAD_AHEAD + UNLOAD_SLACK
		if inRange then
			loadChunk(i)
		elseif not keep then
			unloadChunk(i)
		end
	end
	updateGround(points)
end

-- katar ----------------------------------------------------------------------------------------------

-- ride camels in join order, pack camels behind them
local function reorder()
	table.sort(S.katar, function(a, b)
		local pa, pb = a.kind == "Pack" and 1 or 0, b.kind == "Pack" and 1 or 0
		if pa ~= pb then
			return pa < pb
		end
		return (a.katarJoin or 0) < (b.katarJoin or 0)
	end)
	for i, st in S.katar do
		st.katarIndex = i
		setAttr(st.model, "KatarIndex", i)
	end
end

local joinCount = 0
function JourneyService.join(st)
	if table.find(S.katar, st) then
		return
	end
	joinCount += 1
	st.katarJoin = joinCount
	st.inKatar = true
	setAttr(st.model, "InKatar", true)
	table.insert(S.katar, st)
	reorder()
end

function JourneyService.leave(st)
	local i = table.find(S.katar, st)
	if i then
		table.remove(S.katar, i)
		reorder()
	end
end

-- where a camel's katar slot is: position on the road and heading
function JourneyService.slot(st)
	local s = Journey.slotS(S.headS, st.katarIndex or 1)
	local pos, dir = Journey.pointAt(S.chunks, s)
	if s < 0 then
		pos = pos + dir * s
	end
	return pos, dir
end

function JourneyService.slotCF(index)
	local s = Journey.slotS(S.headS, index)
	local pos, dir = Journey.pointAt(S.chunks, s)
	return CFrame.lookAt(pos, pos + dir)
end

function JourneyService.headSpeed()
	return S.speed
end

function JourneyService.setTracker(name, fn)
	S.trackers[name] = fn
end

-- D4 -------------------------------------------------------------------------------------------------

-- distance from one player to the caravan; nil = does not hold it up (ahead of the head)
local function lagOf(pos)
	local s = Journey.project(S.chunks, pos)
	if s > S.headS - 5 then
		return nil
	end
	local best = math.huge
	for _, st in S.katar do
		local root = st.model:FindFirstChild("Root")
		if root then
			best = math.min(best, flat(root.Position - pos).Magnitude)
		end
	end
	if best == math.huge then
		best = flat((Journey.pointAt(S.chunks, S.headS)) - pos).Magnitude
	end
	return best
end

function JourneyService.waitState()
	local factor, worst, who = 1, 0, nil
	local lagging = {}
	for _, t in trackedPositions() do
		local d = lagOf(t.pos)
		if d then
			if t.player then
				lagging[t.player] = d > Journey.WAIT_SLOW
			end
			if d > worst then
				worst, who = d, t.name
			end
		elseif t.player then
			lagging[t.player] = false
		end
	end
	factor = Journey.waitFactor(worst)
	if S.clock < S.nowaitUntil then
		factor = 1
	end
	return factor, (if worst > Journey.WAIT_SLOW then who else nil), worst, lagging
end

-- commands -------------------------------------------------------------------------------------------

local function leaderId()
	local id = Workspace:GetAttribute("CaravanLeaderId") or 0
	if id ~= 0 and Players:GetPlayerByUserId(id) then
		return id
	end
	local first = Players:GetPlayers()[1]
	id = first and first.UserId or 0
	Workspace:SetAttribute("CaravanLeaderId", id)
	return id
end

function JourneyService.command(player, action)
	local isLeader = player == true or (typeof(player) == "Instance" and player.UserId == leaderId())
	if not isLeader then
		return false
	end
	if action == "go" then
		if S.mode == "Depart" or S.mode == "Resting" then
			S.mode, S.timer = "Moving", 0
		end
		S.halted = false
	elseif action == "halt" then
		if S.mode ~= "Arrived" then
			S.halted = true
		end
	elseif action == "nowait" then
		S.nowaitUntil = S.clock + Journey.NOWAIT_TIME
	else
		return false
	end
	return true
end

-- step -----------------------------------------------------------------------------------------------

function JourneyService.step(dt)
	S.clock += dt
	leaderId()
	local factor, waitingFor, _, lagging = JourneyService.waitState()
	for p, lag in lagging do
		setAttr(p, "CaravanWaiting", lag)
	end

	local target = 0
	if S.mode == "Depart" then
		S.timer -= dt
		if S.timer <= 0 then
			S.mode = "Moving"
		end
	elseif S.mode == "Resting" then
		S.timer -= dt
		if S.timer <= 0 then
			S.mode = "Moving"
		end
	elseif S.mode == "Moving" and not S.halted then
		target = CW * factor
	end
	local step = Journey.HEAD_ACCEL * dt
	S.speed += math.clamp(target - S.speed, -step * 2, step)
	S.headS = math.min(S.headS + S.speed * dt, S.length)

	if S.mode == "Moving" then
		for _, stop in S.stops do
			if not stop.done and S.headS >= stop.s then
				stop.done = true
				S.mode, S.timer, S.restAt = "Resting", Journey.REST_TIME, stop.name
			end
		end
		if S.headS >= S.length - 0.5 then
			S.mode, S.speed = "Arrived", 0
		end
	end

	local status = S.mode
	if S.halted and S.mode == "Moving" then
		status = "Halted"
	elseif S.mode == "Moving" and factor < 1 then
		status = if factor <= 0 then "Waiting" else "Slowing"
	end
	setAttr(Workspace, "CaravanState", status)
	setAttr(Workspace, "CaravanTimer", math.max(0, math.ceil(S.timer)))
	setAttr(Workspace, "CaravanRestAt", S.restAt or "")
	setAttr(Workspace, "WaitingFor", waitingFor or "")
	setAttr(Workspace, "NoWait", S.clock < S.nowaitUntil)
	setAttr(Workspace, "JourneyKm", Journey.km(S.headS))
	Workspace:SetAttribute("CaravanSpeed", S.speed)
	Workspace:SetAttribute("CaravanHeadS", S.headS)

	S.attrT -= dt
	if S.attrT <= 0 then
		S.attrT = 0.1
		for _, st in S.katar do
			local pos, dir = JourneyService.slot(st)
			st.model:SetAttribute("KatarSlot", pos)
			st.model:SetAttribute("KatarDir", dir)
		end
	end
	S.streamT -= dt
	if S.streamT <= 0 then
		S.streamT = 0.5
		JourneyService.stream()
	end
end

-- start ----------------------------------------------------------------------------------------------

function JourneyService.layout(seed)
	local kit = ServerStorage:WaitForChild("JourneyKit"):WaitForChild("Region1")
	local list = readTemplates(kit)
	local ordered = Journey.order(list, seed)
	local chunks, total = Journey.layout(ordered, seed)
	return chunks, total, ordered
end

local function collectStops()
	local stops = {}
	for _, c in S.chunks do
		local t = templates[c.id]
		for _, d in t:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("Stop") then
				table.insert(stops, { name = d:GetAttribute("Stop"), s = c.s0 + (-d.Position.Z), kind = d:GetAttribute("Kind") })
			end
		end
	end
	table.sort(stops, function(a, b)
		return a.s < b.s
	end)
	return stops
end

local function makeSpawn()
	local first = loadChunk(1)
	local cf
	for _, d in first:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Spawn") then
			cf = d.CFrame
		end
	end
	local s = Workspace:FindFirstChild("JourneySpawn") or Instance.new("SpawnLocation")
	s.Name = "JourneySpawn"
	s.Anchored = true
	s.Size = Vector3.new(8, 0.2, 8)
	s.CFrame = cf or CFrame.new(Journey.ORIGIN.Position + Vector3.new(14, 0.5, -24))
	s.Transparency = 1
	s.CanCollide = false
	s.CanQuery = false
	s.Duration = 0
	s.Neutral = true
	s.Parent = Workspace
end

-- opts.seed, opts.manual (tests step by hand)
function JourneyService.begin(opts)
	opts = opts or {}
	local seed = opts.seed or Workspace:GetAttribute("JourneySeed") or math.random(1, 2 ^ 30)
	Workspace:SetAttribute("JourneySeed", seed)
	if folder then
		folder:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "Journey"
	chunkFolder = Instance.new("Folder")
	chunkFolder.Name = "Chunks"
	chunkFolder.Parent = folder
	groundFolder = Instance.new("Folder")
	groundFolder.Name = "Ground"
	groundFolder.Parent = folder
	folder.Parent = Workspace
	S.loaded, S.tiles = {}, {}
	local chunks, total, ordered = JourneyService.layout(seed)
	S.chunks, S.length = chunks, total
	S.order = ordered
	S.stops = collectStops()
	S.headS = 30 + Journey.GAP * 6
	S.speed, S.mode, S.timer, S.restAt, S.halted = 0, "Depart", Journey.DEPART_TIME, nil, false
	S.clock, S.nowaitUntil = 0, 0
	local ids = {}
	for _, c in chunks do
		table.insert(ids, c.id)
	end
	Workspace:SetAttribute("JourneyOrder", table.concat(ids, ","))
	Workspace:SetAttribute("JourneyLength", total)
	Workspace:SetAttribute("JourneyRegion", Journey.REGION_NAME)
	Workspace:SetAttribute("JourneyStops", #S.stops)
	makeSpawn()
	JourneyService.stream()
	if not opts.manual and not S.conn then
		S.conn = RunService.Heartbeat:Connect(function(dt)
			local ok, err = pcall(JourneyService.step, dt)
			if not ok then
				warn("[Kervan] journey step: " .. tostring(err))
			end
		end)
	end
	return S
end

function JourneyService.stop()
	if S.conn then
		S.conn:Disconnect()
		S.conn = nil
	end
end

function JourneyService.start()
	if not Config.isJourney() then
		return
	end
	JourneyService.begin()
	local remotes = Net.server()
	remotes.Katar.OnServerEvent:Connect(function(player, action)
		if type(action) ~= "string" then
			return
		end
		if action == "go" or action == "halt" or action == "nowait" then
			JourneyService.command(player, action)
		elseif JourneyService.onRider then
			JourneyService.onRider(player, action)
		end
	end)
end

return JourneyService
