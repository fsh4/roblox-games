-- Step 6, the journey (D1-D3, J2), Dusty Trip style: builds this run's world from a seed (an almost straight road on
-- a flat stud desert, fixed landmarks, random roadside buildings, part dunes, far mesas) and streams floor tiles,
-- road blocks and sites in and out around the players. Nobody drives the caravan for you: every player rides their
-- own camel. Progress is how far down the road the players are; reaching the city ends the region.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Journey = require(ReplicatedStorage.Shared.Journey)
local Road = require(ReplicatedStorage.Shared.Road)
local Net = require(ReplicatedStorage.Shared.Net)

local LOAD_BEHIND, LOAD_AHEAD = 400, 900
local UNLOAD_SLACK = 250
local FLOOR_LAT = 640
local TILE = Road.TILE

local JourneyService = {}

local S = {
	sp = nil,
	plan = nil,
	length = 0,
	progress = 0, -- furthest road distance any player has reached
	arrived = false,
	atGate = false, -- v36: the caravan reached the shut city gate (the siege); arrived once it opens
	sites = {}, -- plan place index -> model
	tiles = {}, -- "tx,tz" -> model
	roads = {}, -- block -> model
	trackers = {}, -- extra positions (tests): name -> fn() -> Vector3?
	clock = 0,
	streamT = 0,
}
JourneyService.state = S

local folder, siteFolder, floorFolder, roadFolder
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

function JourneyService.positions()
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

function JourneyService.setTracker(name, fn)
	S.trackers[name] = fn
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
	model:PivotTo(Journey.placeCF(p))
	if p.kind == "Milestone" then
		kmSign(model, p.km)
	end
	model.Parent = siteFolder
	S.sites[i] = model
	if JourneyService.onSiteLoaded then
		task.spawn(JourneyService.onSiteLoaded, i, model, p)
	end
	return model
end

local function unloadSite(i)
	local m = S.sites[i]
	if m then
		S.sites[i] = nil
		if JourneyService.onSiteUnloaded then
			JourneyService.onSiteUnloaded(i, m)
		end
		m:Destroy()
	end
end

-- floor and road -------------------------------------------------------------------------------------

local function wantTiles(set, sA, sB, points)
	local s = sA
	while s <= sB do
		local lat = -FLOOR_LAT
		while lat <= FLOOR_LAT do
			local p = Journey.at(S.sp, s, lat)
			set[math.floor(p.X / TILE) .. "," .. math.floor(p.Z / TILE)] = true
			lat += TILE / 2
		end
		s += TILE / 2
	end
	for _, pos in points do
		for tx = math.floor((pos.X - 300) / TILE), math.floor((pos.X + 300) / TILE) do
			for tz = math.floor((pos.Z - 300) / TILE), math.floor((pos.Z + 300) / TILE) do
				set[tx .. "," .. tz] = true
			end
		end
	end
end

local function updateFloor(sMin, sMax, points)
	local want, keep = {}, {}
	wantTiles(want, sMin - LOAD_BEHIND, sMax + LOAD_AHEAD, points)
	wantTiles(keep, sMin - LOAD_BEHIND - UNLOAD_SLACK, sMax + LOAD_AHEAD + UNLOAD_SLACK, points)
	for key, m in S.tiles do
		if not keep[key] then
			m:Destroy()
			S.tiles[key] = nil
		end
	end
	for key in want do
		if not S.tiles[key] then
			local tx, tz = string.match(key, "(-?%d+),(-?%d+)")
			S.tiles[key] = Road.tile(tonumber(tx), tonumber(tz), S.sp.seed, floorFolder)
		end
	end
	local b0, b1 = math.floor((sMin - LOAD_BEHIND) / Road.BLOCK), math.floor((sMax + LOAD_AHEAD) / Road.BLOCK)
	for b, m in S.roads do
		if b < b0 - 2 or b > b1 + 2 then
			if m ~= true then
				m:Destroy()
			end
			S.roads[b] = nil
		end
	end
	for b = b0, b1 do
		if not S.roads[b] then
			local _, m = Road.build(S.sp, b, roadFolder)
			S.roads[b] = m or true
		end
	end
end

function JourneyService.stream()
	local points = {}
	local sMin, sMax = S.progress, S.progress
	for _, t in JourneyService.positions() do
		table.insert(points, t.pos)
		local s, _, d = Journey.project(S.sp, t.pos)
		if d < 700 then
			sMin, sMax = math.min(sMin, s), math.max(sMax, s)
		end
	end
	if JourneyService.camelPositions then
		for _, pos in JourneyService.camelPositions() do
			table.insert(points, pos)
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
	updateFloor(sMin, sMax, points)
	local n = 0
	for _ in S.tiles do
		n += 1
	end
	setAttr(Workspace, "FloorTiles", n)
end

-- start positions ------------------------------------------------------------------------------------

-- the camels wait in a row on the left side of the road in front of the Han: slot i (1 = front)
function JourneyService.startCF(i)
	local s = Journey.START_S + 20 - (i - 1) * 9
	local pos, dir = Journey.at(S.sp, s, -12)
	return CFrame.lookAt(pos, pos + dir)
end

-- players stand beside their own camel (on its left, looking down the road); no camel yet: at the start
function JourneyService.placeCharacter(player)
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	local camel = JourneyService.camelOf and JourneyService.camelOf(player)
	local base
	local at = JourneyService.spawnAt and JourneyService.spawnAt[player]
	if at then
		JourneyService.spawnAt[player] = nil
		ch:PivotTo(at)
		player:SetAttribute("PlacedAt", S.clock)
		return true
	elseif camel and camel:FindFirstChild("Root") then
		local r = camel.Root.CFrame
		local look = flat(r.LookVector).Unit
		local pos = flat(r.Position) + look:Cross(Vector3.yAxis) * 4.5
		base = CFrame.lookAt(pos, pos + look)
	else
		local pos, dir = Journey.at(S.sp, Journey.START_S, -5)
		base = CFrame.lookAt(pos, pos + dir)
	end
	ch:PivotTo(base + Vector3.new(0, 3.2, 0))
	player:SetAttribute("PlacedAt", S.clock)
	return true
end

local function onCharacter(player)
	if JourneyService.spawnAt and JourneyService.spawnAt[player] then
		task.spawn(function()
			local ch = player.Character
			if ch and ch:WaitForChild("HumanoidRootPart", 5) then
				JourneyService.placeCharacter(player)
			end
		end)
		return
	end
	task.spawn(function()
		local t = 0
		while t < 6 and not (JourneyService.camelOf and JourneyService.camelOf(player)) do
			t += task.wait(0.25)
		end
		local ch = player.Character
		if ch and ch:WaitForChild("HumanoidRootPart", 5) then
			JourneyService.placeCharacter(player)
		end
	end)
end

-- D8: at the city each player can go back to the Han (a public lobby server)
local lastHome = {}
function JourneyService.goHome(player)
	if not S.arrived and not (JourneyService.canLeave and JourneyService.canLeave(player)) then
		return false
	end
	if JourneyService.beforeHome then
		pcall(JourneyService.beforeHome, player)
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

-- v36: GateService runs the siege at the shut gate and calls this when it opens
JourneyService.siege = false
function JourneyService.open()
	S.arrived = true
end

-- the city model of this run (nil while it is not streamed in)
function JourneyService.city()
	if not siteFolder then
		return nil
	end
	for _, m in siteFolder:GetChildren() do
		if m:GetAttribute("Kind") == "City" then
			return m
		end
	end
	return nil
end

-- step -----------------------------------------------------------------------------------------------

function JourneyService.step(dt)
	S.clock += dt
	local best = S.progress
	for _, t in JourneyService.positions() do
		local s, _, d = Journey.project(S.sp, t.pos)
		if d < 400 then
			best = math.max(best, math.min(s, S.length))
		end
	end
	S.progress = best
	if not S.atGate and S.progress >= S.length - 2 then
		S.atGate = true
		if not JourneyService.siege then
			S.arrived = true
		end
	end
	local name, togo = Journey.nextLandmark(S.plan, S.progress)
	setAttr(Workspace, "JourneyKm", Journey.km(S.progress))
	setAttr(Workspace, "NextPlace", name)
	setAttr(Workspace, "NextPlaceKm", Journey.km(togo))
	setAttr(Workspace, "CaravanState", if S.arrived then "Arrived" elseif S.atGate then "Siege" else "OnRoad")
	S.streamT -= dt
	if S.streamT <= 0 then
		S.streamT = 0.5
		JourneyService.stream()
	end
end

-- start ----------------------------------------------------------------------------------------------

local function makeSpawn()
	local pos, dir = Journey.at(S.sp, Journey.START_S, -5)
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
	floorFolder = Instance.new("Folder")
	floorFolder.Name = "Floor"
	floorFolder.Parent = folder
	roadFolder = Instance.new("Folder")
	roadFolder.Name = "Road"
	roadFolder.Parent = folder
	siteFolder = Instance.new("Folder")
	siteFolder.Name = "Sites"
	siteFolder.Parent = folder
	folder.Parent = Workspace
	Workspace.Terrain:Clear()
	S.sites, S.tiles, S.roads = {}, {}, {}
	S.sp = Journey.spine(seed)
	S.plan = Journey.plan(S.sp, seed)
	S.length = S.sp.length
	S.progress, S.arrived, S.atGate, S.clock = 0, false, false, 0
	Workspace:SetAttribute("JourneyLength", S.length)
	Workspace:SetAttribute("JourneyRegion", Journey.REGION_NAME)
	Workspace:SetAttribute("JourneyLandmarks", #S.plan.landmarks)
	Workspace:SetAttribute("JourneySites", #S.plan.places)
	makeSpawn()
	JourneyService.stream()
	JourneyService.step(0)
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
		if action == "home" then
			JourneyService.goHome(player)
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
