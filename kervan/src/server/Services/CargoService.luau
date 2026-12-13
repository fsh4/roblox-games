-- Step 7, cargo (E3/E4): things lie in the houses, tents, stalls and along the road; walk up and pick them up
-- (E / tap). What you carry shows in your hands. Bring it close to your camel or the pack camel and it goes onto
-- its back by itself, in the nearest free slot, and shows there. The bag panel (Tab / Pack) moves things between
-- camels, hands and backpack, or drops them. Every move is a log line everybody sees: "Ali put Waterskin on the
-- pack camel". The server owns every list; clients read them from attributes:
--   camel model: Cargo ("id,id"), CargoKg, LoadSpeed     player: Hand, Back, DragSpeed
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Items = require(ReplicatedStorage.Shared.Items)
local Cargo = require(ReplicatedStorage.Shared.Cargo)

local CargoService = {}

local JourneyService, CamelService, DataService
local remotes
local looseFolder

local camelItems = {} -- camel model -> { kind = "Ride" | "Pack", items = {} }
local people = {} -- player -> { Hand = {}, Back = {}, fresh = { [index] = true }, handModels = {}, rate = {} }
local taken = {} -- site index -> { [anchor index] = true }
local siteLoose = {} -- site index -> { models }
local log = {} -- the newest lines last

CargoService.camelItems = camelItems
CargoService.people = people
CargoService.log = log

-- what lies where: site kind -> weighted list (an anchor stays empty with EMPTY chance)
CargoService.LOOT = {
	House = { Waterskin = 4, DriedMeat = 3, Dates = 2, Kilim = 2, CopperPot = 2, Pottery = 2, Cover = 2, Needle = 2, Torch = 2, Bandage = 1, Carpet = 1, SilverPlate = 0.5 },
	Tent = { Waterskin = 3, Cheese = 2, Dates = 2, Kilim = 2, Rope = 2, Cover = 2, Carpet = 1, Tent = 0.5 },
	Ruin = { Pottery = 3, Brushwood = 2, SilverPlate = 1, Lockpick = 1, Lapis = 0.6, OldSword = 0.3, CaravanSeal = 0.3 },
	Wreck = { Salt = 3, Firewood = 2, Rope = 2, Shovel = 1, WaterBarrel = 1, Spice = 1, Silk = 0.5 },
	ShepherdHut = { Cheese = 3, FeedSack = 3, Waterskin = 2, DryGrass = 2, Fur = 1 },
	Shed = { FeedSack = 3, Shovel = 2, Rope = 2, Firewood = 2, DryGrass = 2, Torch = 1 },
	DateGarden = { Dates = 5, Waterskin = 2, Honey = 1 },
	Market = { Spice = 3, Salt = 2, Silk = 2, Carpet = 2, Kilim = 2, Pottery = 2, CopperPot = 1, Rope = 1, Torch = 1, Bandage = 1, Medicine = 1, Lapis = 0.5 },
	OasisVillage = { Waterskin = 3, DriedMeat = 2, Kilim = 2, CopperPot = 2, Pottery = 2, Carpet = 1, SilverPlate = 1, Lapis = 0.4, GoldCup = 0.2, Decree = 0.1 },
	WaterMill = { WaterBarrel = 3, Waterskin = 3, FeedSack = 2, Honey = 1 },
	Well = { Waterskin = 4, WaterBarrel = 1 },
	Caravanserai = { WaterBarrel = 2, Waterskin = 2, FeedSack = 2, FirePot = 1, Medicine = 1 },
	Forage = { DryGrass = 3, Brushwood = 3 },
}
CargoService.EMPTY = { House = 0.3, Tent = 0.3, Ruin = 0.4, Wreck = 0.3, ShepherdHut = 0.3, Shed = 0.3, Forage = 0.65 }
-- the first camp teaches the loop: these always lie there
CargoService.CAMP = { "Waterskin", "Dates", "FeedSack", "Rope", "Waterskin", "Torch" }
local FORAGE = { Bush = true, Shrub = true }
-- every caravan leaves with a little water and feed on the pack camel
CargoService.START_PACK = { "Waterskin", "Waterskin", "FeedSack" }

local function hrp(player)
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		return ch:FindFirstChild("HumanoidRootPart")
	end
	return nil
end

local function flatDist(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function person(player)
	local p = people[player]
	if not p then
		p = { Hand = {}, Back = {}, fresh = {}, handModels = {}, rate = {} }
		people[player] = p
	end
	return p
end

local function pick(rng, weights)
	local total = 0
	local keys = {}
	for id, w in weights do
		table.insert(keys, id)
	end
	table.sort(keys)
	for _, id in keys do
		total += weights[id]
	end
	local x = rng:NextNumber() * total
	for _, id in keys do
		x -= weights[id]
		if x <= 0 then
			return id
		end
	end
	return keys[#keys]
end

-- log ------------------------------------------------------------------------------------------------------

function CargoService.say(line)
	table.insert(log, line)
	while #log > 30 do
		table.remove(log, 1)
	end
	if remotes then
		remotes.Cargo:FireAllClients("log", line)
	end
end

local function tell(player, text)
	if remotes and typeof(player) == "Instance" and player.Parent then
		remotes.Cargo:FireClient(player, "msg", text)
	end
end

-- publishing ------------------------------------------------------------------------------------------------

local function publishCamel(model)
	local rec = camelItems[model]
	if not rec or not model.Parent then
		return
	end
	local h = Cargo.HOLDERS[rec.kind]
	local kg = Cargo.kg(rec.items)
	model:SetAttribute("Cargo", Cargo.encode(rec.items))
	model:SetAttribute("CargoKg", kg)
	model:SetAttribute("LoadSpeed", Cargo.speedFactor(kg, h.limit))
end

local function weldHandModels(player, p)
	for _, m in p.handModels do
		m:Destroy()
	end
	table.clear(p.handModels)
	local ch = player.Character
	if not ch then
		return
	end
	local torso = ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")
	local right = ch:FindFirstChild("RightHand") or ch:FindFirstChild("Right Arm")
	local left = ch:FindFirstChild("LeftHand") or ch:FindFirstChild("Left Arm")
	local smallN = 0
	for _, id in p.Hand do
		local it = Items.BY_ID[id]
		local m = Items.build(id)
		m.Name = "Held_" .. id
		local h = m:GetExtentsSize().Y
		local cf, part
		if not it.small and torso then
			-- big things in both arms, in front of the chest (dragged things lower)
			part = torso
			local low = if Cargo.dragging(p.Hand) then -2.6 else -1.4
			cf = torso.CFrame * CFrame.new(0, low, -1.3) * CFrame.Angles(0, math.rad(90), 0)
		else
			smallN += 1
			part = if smallN == 1 then right else left
			part = part or torso
			if not part then
				m:Destroy()
				continue
			end
			cf = part.CFrame * CFrame.new(0, -0.35 - h * 0.5, -0.2)
		end
		m:PivotTo(cf)
		local w = Instance.new("WeldConstraint")
		w.Part0 = part
		w.Part1 = m.PrimaryPart
		w.Parent = m.PrimaryPart
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide = false
				d.CanQuery = false
				d.Massless = true
			end
		end
		m.Parent = ch
		table.insert(p.handModels, m)
	end
end

local function publishPerson(player)
	local p = person(player)
	player:SetAttribute("Hand", Cargo.encode(p.Hand))
	player:SetAttribute("Back", Cargo.encode(p.Back))
	player:SetAttribute("DragSpeed", if Cargo.dragging(p.Hand) then Cargo.DRAG_SPEED else nil)
	weldHandModels(player, p)
end

-- holders ---------------------------------------------------------------------------------------------------

function CargoService.registerCamel(model, kind)
	camelItems[model] = { kind = kind, items = {} }
	publishCamel(model)
end

-- the holder a player means: "Ride" = their own camel, "Pack" = the pack camel, "Hand", "Back"
local function holderOf(player, kind)
	if kind == "Hand" or kind == "Back" then
		return person(player)[kind], nil
	end
	local model
	if kind == "Ride" then
		model = CamelService and CamelService.ownedBy(player)
	elseif kind == "Pack" then
		model = CamelService and CamelService.packCamel()
	end
	local rec = model and camelItems[model]
	if not rec then
		return nil, nil
	end
	return rec.items, model
end

local function reaches(player, model)
	local root = hrp(player)
	local cr = model and model:FindFirstChild("Root")
	if not root or not cr then
		return false
	end
	local hum = player.Character:FindFirstChildOfClass("Humanoid")
	local seat = model:FindFirstChild("Saddle")
	if hum and seat and hum.SeatPart == seat then
		return true
	end
	return flatDist(root.Position, cr.Position) <= Cargo.REACH
end

-- put one item into a holder by rule; returns ok, reason
function CargoService.add(player, kind, id)
	local list, model = holderOf(player, kind)
	if not list then
		return false, "item"
	end
	local ok, why = Cargo.canAdd(kind, list, id)
	if not ok then
		return false, why
	end
	table.insert(list, id)
	if model then
		publishCamel(model)
	else
		publishPerson(player)
	end
	return true
end

-- give straight onto a camel model (start supplies): returns ok
function CargoService.addToCamel(model, id)
	local rec = camelItems[model]
	if not rec or not Cargo.canAdd(rec.kind, rec.items, id) then
		return false
	end
	table.insert(rec.items, id)
	publishCamel(model)
	return true
end

-- loose things in the world ---------------------------------------------------------------------------------

local function groundAt(pos, ignore)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -14, 0), params)
	return if hit then hit.Position else Vector3.new(pos.X, pos.Y - 1, pos.Z)
end

function CargoService.spawnLoose(id, pos, opts)
	opts = opts or {}
	local m = Items.build(id, { anchored = true })
	m.Name = "Loose_" .. id
	m:SetAttribute("Item", id)
	local ignore = { looseFolder }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	local camelsFolder = Workspace:FindFirstChild("Camels")
	if camelsFolder then
		table.insert(ignore, camelsFolder)
	end
	local at = groundAt(pos, ignore)
	m:PivotTo(CFrame.new(at) * CFrame.Angles(0, opts.yaw or 0, 0))
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = true
			d.CollisionGroup = "CamelPass"
		end
	end
	local it = Items.BY_ID[id]
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "Take"
	pr.ActionText = "Pick up"
	pr.ObjectText = it.name
	pr:SetAttribute("Short", "Take " .. it.name)
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr.GamepadKeyCode = Enum.KeyCode.ButtonX
	pr.HoldDuration = 0
	pr.MaxActivationDistance = 10
	pr.RequiresLineOfSight = false
	pr.Style = Enum.ProximityPromptStyle.Default
	pr.Parent = m.PrimaryPart
	if opts.glow then
		local hl = Instance.new("Highlight")
		hl.FillTransparency = 0.6
		hl.FillColor = Color3.fromRGB(255, 214, 110)
		hl.OutlineColor = Color3.fromRGB(255, 230, 150)
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = m
	end
	if opts.site then
		m:SetAttribute("Site", opts.site)
		m:SetAttribute("Anchor", opts.anchor)
	end
	m.Parent = opts.parent or looseFolder
	pr.Triggered:Connect(function(player)
		CargoService.pickUp(player, m)
	end)
	return m
end

function CargoService.pickUp(player, m)
	local id = m and m.Parent and m:GetAttribute("Item")
	local root = hrp(player)
	if not id or not root or not m.PrimaryPart then
		return false
	end
	if flatDist(root.Position, m.PrimaryPart.Position) > 14 then
		return false
	end
	local p = person(player)
	local where
	if Cargo.canAdd("Hand", p.Hand, id) then
		where = "Hand"
	elseif Cargo.canAdd("Back", p.Back, id) then
		where = "Back"
	end
	if not where then
		local _, why = Cargo.canAdd("Hand", p.Hand, id)
		tell(player, if why == "heavy" then "Too heavy to carry with full hands" else "Your hands are full - load your camel first")
		return false
	end
	local site, anchor = m:GetAttribute("Site"), m:GetAttribute("Anchor")
	if site and anchor then
		taken[site] = taken[site] or {}
		taken[site][anchor] = true
	end
	m:Destroy()
	table.insert(p[where], id)
	if where == "Hand" then
		p.fresh[#p.Hand] = true
	end
	publishPerson(player)
	CargoService.say(Cargo.logLine(player.DisplayName, "picked up", id, if where == "Back" then "into the backpack" else ""))
	return true
end

-- sites: fill their Loot anchors when they stream in ---------------------------------------------------------

local function lootKind(kind)
	if kind == "StartCamp" then
		return "StartCamp"
	end
	if FORAGE[kind] then
		return "Forage"
	end
	return kind
end

function CargoService.fillSite(i, model, place)
	if place.backdrop then
		return
	end
	local kind = lootKind(place.kind)
	local table_ = CargoService.LOOT[kind]
	if not table_ and kind ~= "StartCamp" then
		return
	end
	local anchors = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Loot" then
			table.insert(anchors, d)
		end
	end
	table.sort(anchors, function(a, b)
		local pa, pb = a.Position, b.Position
		if math.abs(pa.X - pb.X) > 0.01 then
			return pa.X < pb.X
		end
		return pa.Z < pb.Z
	end)
	local seed = (Workspace:GetAttribute("JourneySeed") or 1) * 7919 + i * 104729
	local rng = Random.new(seed)
	local spots = {}
	if #anchors == 0 and kind == "Forage" then
		local cf = model:GetPivot()
		table.insert(spots, (cf * CFrame.new(rng:NextNumber(-3, 3), 0, 3.5)).Position)
	else
		for _, a in anchors do
			table.insert(spots, a.Position)
		end
	end
	if kind == "StartCamp" then
		-- the camp's chests and crates: always the same first finds, around the fire
		local cf = model:GetPivot()
		spots = {}
		for k = 1, #CargoService.CAMP do
			local ang = math.rad(-60 + (k - 1) * 24)
			table.insert(spots, (cf * CFrame.new(math.sin(ang) * 11, 0.5, -math.cos(ang) * 11 + 4)).Position)
		end
	end
	local list = {}
	siteLoose[i] = list
	local done = taken[i] or {}
	for k, pos in spots do
		local id
		if kind == "StartCamp" then
			id = CargoService.CAMP[k]
		else
			local empty = CargoService.EMPTY[kind] or 0.15
			local roll = rng:NextNumber()
			id = pick(rng, table_)
			if roll < empty then
				id = nil
			end
		end
		if id and not done[k] then
			local m = CargoService.spawnLoose(id, pos, { site = i, anchor = k, yaw = rng:NextNumber(0, math.pi * 2) })
			table.insert(list, m)
		end
	end
end

function CargoService.clearSite(i)
	local list = siteLoose[i]
	siteLoose[i] = nil
	if list then
		for _, m in list do
			if m.Parent then
				m:Destroy()
			end
		end
	end
end

-- moving things between holders (the bag panel) -----------------------------------------------------------

local function verb(to)
	return if to == "Hand" then "took" else "put"
end

function CargoService.move(player, from, index, to)
	if from == to then
		return false
	end
	local src, srcModel = holderOf(player, from)
	local dst, dstModel = holderOf(player, to)
	if not src or not dst or type(index) ~= "number" then
		return false
	end
	index = math.floor(index)
	local id = src[index]
	if not id then
		return false
	end
	if (srcModel and not reaches(player, srcModel)) or (dstModel and not reaches(player, dstModel)) then
		tell(player, "Too far from the camel")
		return false
	end
	local ok, why = Cargo.canAdd(to, dst, id)
	if not ok then
		local label = Cargo.HOLDERS[to].label
		tell(player, string.format("%s: %s", Cargo.REASON[why] or "Can't", if to == "Hand" or to == "Back" then string.lower(label) else label))
		return false
	end
	table.remove(src, index)
	table.insert(dst, id)
	local p = person(player)
	if from == "Hand" or to == "Hand" then
		table.clear(p.fresh) -- moved by hand: never loaded again by itself
	end
	if srcModel then
		publishCamel(srcModel)
	end
	if dstModel then
		publishCamel(dstModel)
	end
	if not srcModel or not dstModel then
		publishPerson(player)
	end
	local where = if to == "Hand" or to == "Back" then (Cargo.WHERE[from].from) else Cargo.WHERE[to].to
	CargoService.say(Cargo.logLine(player.DisplayName, verb(to), id, where))
	return true
end

function CargoService.drop(player, from, index)
	local src, srcModel = holderOf(player, from)
	local root = hrp(player)
	if not src or not root or type(index) ~= "number" then
		return false
	end
	index = math.floor(index)
	local id = src[index]
	if not id then
		return false
	end
	if srcModel and not reaches(player, srcModel) then
		tell(player, "Too far from the camel")
		return false
	end
	table.remove(src, index)
	if from == "Hand" then
		table.clear(person(player).fresh)
	end
	if srcModel then
		publishCamel(srcModel)
	else
		publishPerson(player)
	end
	local at = if srcModel then srcModel.Root.CFrame * CFrame.new(3.5, 0, 0) else root.CFrame * CFrame.new(0, 0, -3)
	CargoService.spawnLoose(id, at.Position, { glow = true })
	CargoService.say(Cargo.logLine(player.DisplayName, "dropped", id, ""))
	return true
end

-- auto-load: fresh finds in the hands go onto the nearest of your camel / the pack camel when you walk up to it
function CargoService.autoLoad(player)
	local p = people[player]
	local root = hrp(player)
	if not p or not root or not next(p.fresh) then
		return
	end
	local hum = player.Character:FindFirstChildOfClass("Humanoid")
	local best, bestKind, bestD = nil, nil, Cargo.AUTO_LOAD
	for _, kind in { "Ride", "Pack" } do
		local _, model = holderOf(player, kind)
		local cr = model and model:FindFirstChild("Root")
		if cr then
			local seat = model:FindFirstChild("Saddle")
			local d = if hum and seat and hum.SeatPart == seat then 0 else flatDist(root.Position, cr.Position)
			if d < bestD then
				best, bestKind, bestD = model, kind, d
			end
		end
	end
	if not best then
		return
	end
	local list = camelItems[best].items
	local i = #p.Hand
	local changed = false
	while i >= 1 do
		if p.fresh[i] then
			local id = p.Hand[i]
			local ok, why = Cargo.canAdd(bestKind, list, id)
			if ok then
				table.remove(p.Hand, i)
				table.insert(list, id)
				changed = true
				CargoService.say(Cargo.logLine(player.DisplayName, "put", id, Cargo.WHERE[bestKind].to))
			else
				local other = if bestKind == "Ride" then "the pack camel" else "your camel"
				tell(player, string.format("%s on %s - try %s or open the Pack (Tab)", Cargo.REASON[why], Cargo.HOLDERS[bestKind].label, other))
			end
		end
		i -= 1
	end
	table.clear(p.fresh)
	if changed then
		publishCamel(best)
		publishPerson(player)
	end
end

-- a camel that leaves (its rider left the game) drops what it carried on the road
local function dropAll(model)
	local rec = camelItems[model]
	camelItems[model] = nil
	local root = model:FindFirstChild("Root")
	if not rec or not root then
		return
	end
	for k, id in rec.items do
		local a = math.rad(k * 47)
		CargoService.spawnLoose(id, root.Position + Vector3.new(math.cos(a) * 3.5, 0, math.sin(a) * 3.5), { glow = true })
	end
end

-- lobby supplies travel with you: loaded onto your camel (what does not fit goes on the pack camel)
local function loadSupplies(player, model)
	local data = DataService and DataService.get(player)
	local t = 0
	while not data and t < 10 and player.Parent do
		task.wait(0.5)
		t += 0.5
		data = DataService.get(player)
	end
	if not data or type(data.Supplies) ~= "table" then
		return
	end
	local ShopItems = require(ReplicatedStorage.Shared.Shop).ITEMS
	local loaded = {}
	for _, s in ShopItems do
		local n = data.Supplies[s.id] or 0
		local id = Items.FROM_SHOP[s.id]
		for _ = 1, n do
			if id and (CargoService.addToCamel(model, id) or CargoService.addToCamel(CamelService.packCamel(), id)) then
				loaded[s.id] = (loaded[s.id] or 0) + 1
			end
		end
	end
	if next(loaded) then
		DataService.change(player, function(d)
			for sid, n in loaded do
				d.Supplies[sid] = math.max((d.Supplies[sid] or 0) - n, 0)
				if d.Supplies[sid] == 0 then
					d.Supplies[sid] = nil
				end
			end
		end)
		CargoService.say(player.DisplayName .. " loaded the supplies from the Han")
	end
end

local function allow(player, key, gap)
	local p = person(player)
	local now = os.clock()
	if p.rate[key] and now - p.rate[key] < gap then
		return false
	end
	p.rate[key] = now
	return true
end

local VALID = { Ride = true, Pack = true, Hand = true, Back = true }

function CargoService.start()
	if not Config.isJourney() then
		return
	end
	JourneyService = require(script.Parent.JourneyService)
	CamelService = require(script.Parent.CamelService)
	DataService = require(script.Parent.DataService)
	remotes = Net.server()
	looseFolder = Workspace:FindFirstChild("Loose") or Instance.new("Folder")
	looseFolder.Name = "Loose"
	looseFolder.Parent = Workspace

	JourneyService.onSiteLoaded = CargoService.fillSite
	JourneyService.onSiteUnloaded = CargoService.clearSite
	for i, m in JourneyService.state.sites do
		task.spawn(CargoService.fillSite, i, m, JourneyService.state.plan.places[i])
	end

	CamelService.beforeDespawn = dropAll
	CamelService.onCamelGiven = function(player, model)
		CargoService.registerCamel(model, "Ride")
		loadSupplies(player, model)
	end
	local pack = CamelService.packCamel()
	if pack then
		CargoService.registerCamel(pack, "Pack")
		for _, id in CargoService.START_PACK do
			CargoService.addToCamel(pack, id)
		end
	end
	for _, player in Players:GetPlayers() do
		local m = CamelService.ownedBy(player)
		if m and not camelItems[m] then
			CargoService.registerCamel(m, "Ride")
			task.spawn(loadSupplies, player, m)
		end
	end

	remotes.Cargo.OnServerEvent:Connect(function(player, action, a, b, c)
		if type(action) ~= "string" or not allow(player, "act", 0.12) then
			return
		end
		if action == "move" and VALID[a] and VALID[c] then
			CargoService.move(player, a, b, c)
		elseif action == "drop" and VALID[a] then
			CargoService.drop(player, a, b)
		elseif action == "log" then
			remotes.Cargo:FireClient(player, "history", log)
		end
	end)

	local function added(player)
		person(player)
		publishPerson(player)
		player.CharacterAdded:Connect(function()
			-- what was in the hands falls where you were; a new body starts empty-handed
			local p = person(player)
			task.defer(publishPerson, player)
			if p.lastPos and #p.Hand > 0 then
				for _, id in p.Hand do
					CargoService.spawnLoose(id, p.lastPos, { glow = true })
				end
				table.clear(p.Hand)
				table.clear(p.fresh)
				task.defer(publishPerson, player)
			end
		end)
	end
	Players.PlayerAdded:Connect(added)
	for _, p in Players:GetPlayers() do
		added(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		local p = people[player]
		people[player] = nil
		if p and p.lastPos then
			for _, id in p.Hand do
				CargoService.spawnLoose(id, p.lastPos, { glow = true })
			end
		end
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.2 then
			return
		end
		acc = 0
		for player, p in people do
			local root = hrp(player)
			if root then
				p.lastPos = root.Position
				local ok, err = pcall(CargoService.autoLoad, player)
				if not ok then
					warn("[Kervan] cargo: " .. tostring(err))
				end
			end
		end
	end)
end

return CargoService
