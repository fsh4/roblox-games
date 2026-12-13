-- Step 6, the journey (D1-D5, E1, J2): builds this run's world from a seed (a smooth road spine, terrain dunes, sites
-- placed by Journey.plan), streams terrain tiles and site models in and out around the caravan, walks the caravan head
-- along the road at camel pace, keeps the katar slots, applies "the caravan waits" (120 / 200 studs), rests at the
-- stops, counts the km and puts every player beside their own camel. Camels (CamelService) read their slot here.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Journey = require(ReplicatedStorage.Shared.Journey)
local Net = require(ReplicatedStorage.Shared.Net)

local CW = Config.CAMEL.WALK
local LOAD_BEHIND, LOAD_AHEAD = 450, 900
local UNLOAD_SLACK = 250
local TERRAIN_LAT = 560
local TILES_PER_TICK = 3
local VOX, TILE, Y0, Y1 = Journey.VOX, Journey.TILE, Journey.Y0, Journey.Y1

local MATERIAL = {
	Sand = Enum.Material.Sand,
	Road = Enum.Material.Ground,
	Trail = Enum.Material.Ground,
	Grass = Enum.Material.Grass,
}

local JourneyService = {}

local S = {
	sp = nil,
	plan = nil,
	length = 0,
	headS = 0,
	speed = 0,
	mode = "Depart",
	timer = 0,
	restAt = nil,
	stops = {},
	katar = {}, -- ordered camel states
	sites = {}, -- plan place index -> model
	tiles = {}, -- "ix,iz" -> true (written)
	nowaitUntil = 0,
	halted = false,
	trackers = {}, -- extra positions (tests): name -> fn() -> Vector3?
	clock = 0,
	streamT = 0,
	attrT = 0,
}
JourneyService.state = S

local folder, siteFolder
local kit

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

-- terrain --------------------------------------------------------------------------------------------

-- one TILE x TILE column block of voxels from Journey.column (same height field the map previews draw)
function JourneyService.writeTile(ix, iz)
	local n, ny = TILE // VOX, (Y1 - Y0) // VOX
	local x0, z0 = ix * TILE, iz * TILE
	local mats, occ = table.create(n), table.create(n)
	for i = 1, n do
		local mi, oi = table.create(ny), table.create(ny)
		for j = 1, ny do
			mi[j] = table.create(n)
			oi[j] = table.create(n)
		end
		mats[i], occ[i] = mi, oi
		local x = x0 + (i - 0.5) * VOX
		for k = 1, n do
			local z = z0 + (k - 0.5) * VOX
			local h, m = Journey.column(S.sp, S.plan, x, z)
			local top = MATERIAL[m] or Enum.Material.Sand
			-- the engine draws the surface half a voxel above the last full cell: shift by VOX / 2 so it lands on h
			local hs = h - VOX / 2
			for j = 1, ny do
				local y = Y0 + (j - 1) * VOX
				local o = math.clamp((hs - y) / VOX, 0, 1)
				oi[j][k] = o
				if o <= 0 then
					mi[j][k] = Enum.Material.Air
				elseif hs - y < VOX * 1.5 then
					mi[j][k] = top
				else
					mi[j][k] = Enum.Material.Sand
				end
			end
		end
	end
	local region = Region3.new(Vector3.new(x0, Y0, z0), Vector3.new(x0 + TILE, Y1, z0 + TILE))
	Workspace.Terrain:WriteVoxels(region, VOX, mats, occ)
end

local function clearTile(ix, iz)
	local region = Region3.new(Vector3.new(ix * TILE, Y0, iz * TILE), Vector3.new((ix + 1) * TILE, Y1, (iz + 1) * TILE))
	Workspace.Terrain:FillRegion(region, VOX, Enum.Material.Air)
end

local function markTiles(set, center, x, z, r)
	for tx = math.floor((x - r) / TILE), math.floor((x + r) / TILE) do
		for tz = math.floor((z - r) / TILE), math.floor((z + r) / TILE) do
			local key = tx .. "," .. tz
			if not set[key] then
				local cx, cz = (tx + 0.5) * TILE, (tz + 0.5) * TILE
				set[key] = { tx, tz, (cx - center.X) ^ 2 + (cz - center.Z) ^ 2 }
			end
		end
	end
end

local function wantedTiles(sMin, sMax, points, center)
	local set = {}
	local s = sMin
	while s <= sMax do
		local lat = -TERRAIN_LAT
		while lat <= TERRAIN_LAT do
			local p = Journey.at(S.sp, s, lat)
			markTiles(set, center, p.X, p.Z, 0)
			lat += TILE / 2
		end
		s += TILE / 2
	end
	for _, pos in points do
		markTiles(set, center, pos.X, pos.Z, 320)
	end
	return set
end

local function updateTerrain(sMin, sMax, points, budget)
	local center = Journey.pointAt(S.sp, S.headS)
	local want = wantedTiles(sMin - LOAD_BEHIND, sMax + LOAD_AHEAD, points, center)
	local keep = wantedTiles(sMin - LOAD_BEHIND - UNLOAD_SLACK, sMax + LOAD_AHEAD + UNLOAD_SLACK, points, center)
	for key in S.tiles do
		if not keep[key] then
			local tx, tz = string.match(key, "(-?%d+),(-?%d+)")
			clearTile(tonumber(tx), tonumber(tz))
			S.tiles[key] = nil
		end
	end
	local todo = {}
	for key, t in want do
		if not S.tiles[key] then
			table.insert(todo, { key = key, t = t })
		end
	end
	table.sort(todo, function(a, b)
		return a.t[3] < b.t[3]
	end)
	local done = 0
	for i, e in todo do
		if budget and i > budget then
			break
		end
		JourneyService.writeTile(e.t[1], e.t[2])
		S.tiles[e.key] = true
		done += 1
	end
	return #todo - done
end

-- sites ----------------------------------------------------------------------------------------------

local function kmSign(model, km)
	local face
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and math.abs(d.Size.Y - 3.2) < 0.01 then
			face = d
		end
	end
	if not face then
		return
	end
	face.Name = "Milestone"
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
	t.TextSize = 30
	t.TextColor3 = Color3.fromRGB(92, 58, 38)
	t.Parent = gui
	gui.Parent = face
end

local function loadSite(i)
	if S.sites[i] then
		return S.sites[i]
	end
	local p = S.plan.places[i]
	local template = kit:FindFirstChild(Journey.modelName(p))
	if not template then
		return nil
	end
	local model = template:Clone()
	model.Name = string.format("%03d_%s", i, p.kind)
	model:SetAttribute("Index", i)
	model:SetAttribute("S", p.s)
	model:SetAttribute("Lat", p.lat)
	model:SetAttribute("Tier", p.tier)
	if p.title then
		model:SetAttribute("Title", p.title)
	end
	model:PivotTo(Journey.placeCF(S.sp, S.plan, p))
	if p.kind == "Milestone" then
		kmSign(model, p.km)
	end
	model.Parent = siteFolder
	S.sites[i] = model
	return model
end

local function unloadSite(i)
	local m = S.sites[i]
	if m then
		S.sites[i] = nil
		m:Destroy()
	end
end

function JourneyService.stream(full)
	local sMin, sMax = S.headS, S.headS
	local points = {}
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
		local s, _, d = Journey.project(S.sp, pos)
		if d < 600 then
			sMin, sMax = math.min(sMin, s), math.max(sMax, s)
		end
	end
	for i, p in S.plan.places do
		local reach = p.r
		if p.s + reach > sMin - LOAD_BEHIND and p.s - reach < sMax + LOAD_AHEAD then
			loadSite(i)
		elseif p.s + reach < sMin - LOAD_BEHIND - UNLOAD_SLACK or p.s - reach > sMax + LOAD_AHEAD + UNLOAD_SLACK then
			unloadSite(i)
		end
	end
	S.tilesLeft = updateTerrain(sMin, sMax, points, if full then nil else TILES_PER_TICK)
	local n = 0
	for _ in S.tiles do
		n += 1
	end
	setAttr(Workspace, "TerrainTiles", n)
end

-- katar ----------------------------------------------------------------------------------------------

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

function JourneyService.slot(st)
	local s = Journey.slotS(S.headS, st.katarIndex or 1)
	return Journey.pointAt(S.sp, s)
end

function JourneyService.slotCF(index)
	local pos, dir = Journey.pointAt(S.sp, Journey.slotS(S.headS, index))
	return CFrame.lookAt(pos, pos + dir)
end

function JourneyService.headSpeed()
	return S.speed
end

function JourneyService.setTracker(name, fn)
	S.trackers[name] = fn
end

-- ground height of the generated world at (x, z)
function JourneyService.groundY(x, z)
	return (Journey.column(S.sp, S.plan, x, z))
end

-- players stand beside their own camel (left of it, facing the road ahead); no camel yet: beside the katar
function JourneyService.placeCharacter(player)
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	local camel = JourneyService.camelOf and JourneyService.camelOf(player)
	local base
	if camel and camel:FindFirstChild("Root") then
		local r = camel.Root.CFrame
		local look = flat(r.LookVector).Unit
		local pos = flat(r.Position) - look:Cross(Vector3.yAxis) * 4.5 + look * 1.5
		base = CFrame.lookAt(pos, pos + look)
	else
		local mid = Journey.slotS(S.headS, math.max(1, #S.katar // 2 + 1))
		local pos, dir = Journey.at(S.sp, mid, -7)
		base = CFrame.lookAt(pos, pos + dir)
	end
	local y = JourneyService.groundY(base.X, base.Z)
	ch:PivotTo(base + Vector3.new(0, y + 3.2, 0))
	player:SetAttribute("PlacedAt", S.clock)
	return true
end

local function onCharacter(player)
	task.spawn(function()
		local t = 0
		while t < 6 and not (JourneyService.camelOf and JourneyService.camelOf(player)) do
			t += task.wait(0.25)
		end
		local ch = player.Character
		if ch then
			ch:WaitForChild("HumanoidRootPart", 5)
			JourneyService.placeCharacter(player)
		end
	end)
end

-- D4 -------------------------------------------------------------------------------------------------

local function lagOf(pos)
	local s = Journey.project(S.sp, pos)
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
		best = flat((Journey.pointAt(S.sp, S.headS)) - pos).Magnitude
	end
	return best
end

function JourneyService.waitState()
	local worst, who = 0, nil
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
	local factor = Journey.waitFactor(worst)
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

-- D8: at the caravanserai each player can go back to the Han (a public lobby server)
local lastHome = {}
function JourneyService.goHome(player)
	if S.mode ~= "Arrived" then
		return false
	end
	if lastHome[player] and os.clock() - lastHome[player] < 5 then
		return false
	end
	lastHome[player] = os.clock()
	local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, { player })
	if not ok then
		warn("[Kervan] back to the Han failed: " .. tostring(err))
	end
	return ok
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
	if S.mode == "Depart" or S.mode == "Resting" then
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

local function makeSpawn()
	local mid = Journey.slotS(S.headS, 3)
	local pos, dir = Journey.at(S.sp, mid, -7)
	local p = pos + Vector3.new(0, 0.2, 0)
	local s = Workspace:FindFirstChild("JourneySpawn") or Instance.new("SpawnLocation")
	s.Name = "JourneySpawn"
	s.Anchored = true
	s.Size = Vector3.new(8, 0.2, 8)
	s.CFrame = CFrame.lookAt(p, p + dir)
	s.Transparency = 1
	s.CanCollide = false
	s.CanQuery = false
	s.Duration = 0
	s.Neutral = true
	s.Parent = Workspace
end

local function setupTerrain()
	local t = Workspace.Terrain
	t:Clear()
	t:SetMaterialColor(Enum.Material.Sand, Color3.fromRGB(226, 172, 110))
	t:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(184, 128, 84))
	t:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(122, 142, 62))
	t.WaterColor = Color3.fromRGB(70, 170, 180)
end

-- opts.seed, opts.manual (tests step by hand)
function JourneyService.begin(opts)
	opts = opts or {}
	local seed = opts.seed or Workspace:GetAttribute("JourneySeed") or math.random(1, 2 ^ 30)
	Workspace:SetAttribute("JourneySeed", seed)
	if folder then
		folder:Destroy()
	end
	kit = ServerStorage:WaitForChild("JourneyKit"):WaitForChild("Region1")
	folder = Instance.new("Folder")
	folder.Name = "Journey"
	siteFolder = Instance.new("Folder")
	siteFolder.Name = "Sites"
	siteFolder.Parent = folder
	folder.Parent = Workspace
	setupTerrain()
	S.sites, S.tiles = {}, {}
	S.sp = Journey.spine(seed)
	S.plan = Journey.plan(S.sp, seed)
	S.length = S.sp.length
	S.stops = {}
	for _, st in S.plan.stops do
		table.insert(S.stops, { name = st.name, kind = st.kind, s = st.s })
	end
	S.headS = 40 + Journey.GAP * 6
	S.speed, S.mode, S.timer, S.restAt, S.halted = 0, "Depart", Journey.DEPART_TIME, nil, false
	S.clock, S.nowaitUntil = 0, 0
	Workspace:SetAttribute("JourneyLength", S.length)
	Workspace:SetAttribute("JourneyRegion", Journey.REGION_NAME)
	Workspace:SetAttribute("JourneyStops", #S.stops)
	Workspace:SetAttribute("JourneySites", #S.plan.places)
	makeSpawn()
	JourneyService.stream(true)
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
		elseif action == "home" then
			JourneyService.goHome(player)
		elseif JourneyService.onRider then
			JourneyService.onRider(player, action)
		end
	end)
	local function added(player)
		player.CharacterAdded:Connect(function()
			onCharacter(player)
		end)
		if player.Character then
			onCharacter(player)
		end
	end
	Players.PlayerAdded:Connect(added)
	for _, p in Players:GetPlayers() do
		added(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		lastHome[p] = nil
	end)
end

return JourneyService
