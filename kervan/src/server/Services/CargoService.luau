-- Step 7 cargo, v5 (one camel each, Dead Rails / Dusty Trip style): walk up to a thing and take it (E / tap).
-- Small things go into your 4 pockets (the hotbar), anything else into your hands. Walk your find up to your
-- camel and it goes into the camel bags by itself. B / BAGS opens the bags next to your camel: tap a thing to
-- move it across. 1-4 / tapping a pocket takes it in hand, G / DROP puts the hand thing down.
-- Every move is a log line everybody sees. The server owns every list; clients read them from attributes:
--   camel model: Cargo ("id,id"), CargoKg, LoadSpeed     player: Hand, Pocket, DragSpeed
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

local camelItems = {} -- camel model -> { kind = "Camel", items = {} }
local people = {} -- player -> { Hand = {}, Pocket = {}, fresh = { [index] = true }, handModels = {}, rate = {} }
local taken = {} -- site index -> { [anchor index] = true }
local siteLoose = {} -- site index -> { models }
local log = {} -- the newest lines last

CargoService.camelItems = camelItems
CargoService.people = people
CargoService.log = log

-- what lies where: site kind -> weighted list (an anchor stays empty with EMPTY chance)
CargoService.LOOT = {
	House = { Waterskin = 4, DriedMeat = 3, Dates = 2, Kilim = 2, CopperPot = 2, Pottery = 2, Cover = 2, Needle = 2, Torch = 2, Bandage = 1, Carpet = 1, SilverPlate = 0.5 },
	Hamlet = { Waterskin = 3, DriedMeat = 2, Kilim = 2, CopperPot = 2, Pottery = 2, Cheese = 2, Carpet = 1, SilverPlate = 1, Lapis = 0.4 },
	Tent = { Waterskin = 3, Cheese = 2, Dates = 2, Kilim = 2, Rope = 2, Cover = 2, Carpet = 1, Tent = 0.5 },
	Ruin = { Pottery = 3, Brushwood = 2, SilverPlate = 1, Lockpick = 1, Lapis = 0.6, OldSword = 0.3, CaravanSeal = 0.3 },
	Wreck = { Salt = 3, Firewood = 2, Rope = 2, Shovel = 1, WaterBarrel = 1, Spice = 1, Silk = 0.5 },
	Shed = { FeedSack = 3, Shovel = 2, Rope = 2, Firewood = 2, DryGrass = 2, Torch = 1 },
	WellOasis = { Waterskin = 4, WaterBarrel = 1, Dates = 3, Honey = 1, Pottery = 1 },
	MarketOasis = { Spice = 3, Salt = 2, Silk = 2, Carpet = 2, Kilim = 2, Pottery = 2, CopperPot = 1, Rope = 1, Torch = 1, Bandage = 1, Medicine = 1, Lapis = 0.5 },
	MillOasis = { WaterBarrel = 3, Waterskin = 3, FeedSack = 2, Honey = 1, DryGrass = 2 },
	City = { WaterBarrel = 2, Waterskin = 2, FeedSack = 2, FirePot = 1, Medicine = 1 },
	Forage = { DryGrass = 3, Brushwood = 3 },
}
-- what a chest holds: the site's table plus a better chance at relics and trade goods
CargoService.CHEST = { Lapis = 1, SilverPlate = 1.5, Spice = 2, Silk = 1.5, GoldCup = 0.35, Decree = 0.2, OldSword = 0.3, CaravanSeal = 0.3, Medicine = 1 }
CargoService.EMPTY = { House = 0.3, Hamlet = 0.3, Tent = 0.3, Ruin = 0.4, Wreck = 0.3, Shed = 0.3, Forage = 0.65 }
-- the first camp teaches the loop: these always lie there
CargoService.CAMP = { "Waterskin", "Dates", "FeedSack", "Rope", "Waterskin", "Torch" }
local FORAGE = { Bush = true }
-- every camel leaves with a little water and feed
CargoService.START_PACK = { "Waterskin", "FeedSack" }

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
		p = { Hand = {}, Pocket = {}, fresh = {}, handModels = {}, rate = {} }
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
			part = right or left or torso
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
	player:SetAttribute("Pocket", Cargo.encode(p.Pocket))
	player:SetAttribute("DragSpeed", Cargo.carrySpeed(p.Hand))
	weldHandModels(player, p)
end

-- holders ---------------------------------------------------------------------------------------------------

function CargoService.registerCamel(model, kind)
	camelItems[model] = { kind = kind, items = {} }
	publishCamel(model)
end

-- the holder a player means: "Camel" = their own camel's bags, "Hand", "Pocket"
local function holderOf(player, kind)
	if kind == "Hand" or kind == "Pocket" then
		return person(player)[kind], nil
	end
	local model = kind == "Camel" and CamelService and CamelService.ownedBy(player) or nil
	local rec = model and camelItems[model]
	if not rec then
		return nil, nil
	end
	return rec.items, model
end
CargoService.holderOf = holderOf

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
	pr.ActionText = "Take"
	pr.ObjectText = it.name
	pr:SetAttribute("Short", "Take " .. it.name)
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr.GamepadKeyCode = Enum.KeyCode.ButtonX
	pr.HoldDuration = 0
	pr.MaxActivationDistance = 9
	pr.RequiresLineOfSight = false
	pr.Style = Enum.ProximityPromptStyle.Custom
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
	local it = Items.BY_ID[id]
	local where
	if it.small and Cargo.canAdd("Pocket", p.Pocket, id) then
		where = "Pocket"
	elseif Cargo.canAdd("Hand", p.Hand, id) then
		where = "Hand"
	end
	if not where then
		tell(player, if it.small then "Pockets and hands are full - load your camel (B)" else "Your hands are full - put it on your camel first")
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
	CargoService.say(Cargo.logLine(player.DisplayName, "found", id, ""))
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
	-- chests: always full until opened; what is inside is fixed by the seed
	local chests = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Chest" then
			table.insert(chests, d)
		end
	end
	table.sort(chests, function(a, b)
		local pa, pb = a.Position, b.Position
		if math.abs(pa.X - pb.X) > 0.01 then
			return pa.X < pb.X
		end
		return pa.Z < pb.Z
	end)
	local crng = Random.new(seed + 17)
	for k, a in chests do
		local contents = {}
		local n = if crng:NextNumber() < 0.35 then 3 else 2
		for c = 1, n do
			local src = if c == 1 or crng:NextNumber() < 0.5 then CargoService.CHEST else (table_ or CargoService.CHEST)
			table.insert(contents, pick(crng, src))
		end
		local key = "c" .. k
		local m = CargoService.spawnChest(a.CFrame, contents, { site = i, key = key, opened = done[key] == true })
		table.insert(list, m)
	end
end

-- a wooden chest with brass bands and a warm glow at the seam (Dead Rails style). Hold E / tap to open: the lid
-- swings up, the glow goes out and what is inside pops out in front of it as loose things.
function CargoService.spawnChest(cf, contents, opts)
	opts = opts or {}
	local m = Instance.new("Model")
	m.Name = "Chest"
	local function part(name, size, at, color, mat)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = size
		p.CFrame = at
		p.Color = color
		p.Material = mat or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CollisionGroup = "CamelPass"
		p.Parent = m
		return p
	end
	local base = cf * CFrame.new(0, 0.9, 0)
	local body = part("Main", Vector3.new(3.2, 1.8, 2.1), base, Color3.fromRGB(122, 76, 42))
	for _, x in { -1.1, 1.1 } do
		part("Band", Vector3.new(0.3, 1.85, 2.15), base * CFrame.new(x, 0, 0), Color3.fromRGB(214, 162, 58))
	end
	local hinge = base * CFrame.new(0, 0.9, 1.05)
	local lid = Instance.new("Model")
	lid.Name = "Lid"
	lid.Parent = m
	local lidParts = {}
	local function lp(name, size, off, color, mat)
		local p = part(name, size, hinge * off, color, mat)
		p.Parent = lid
		table.insert(lidParts, { p = p, off = off })
		return p
	end
	lp("LidTop", Vector3.new(3.3, 0.7, 2.2), CFrame.new(0, 0.35, -1.1), Color3.fromRGB(140, 88, 50))
	for _, x in { -1.1, 1.1 } do
		lp("LidBand", Vector3.new(0.32, 0.75, 2.25), CFrame.new(x, 0.35, -1.1), Color3.fromRGB(214, 162, 58))
	end
	lp("Lock", Vector3.new(0.6, 0.7, 0.2), CFrame.new(0, -0.1, -2.25), Color3.fromRGB(240, 196, 80))
	local seam = part("Glow", Vector3.new(3.0, 0.14, 1.9), base * CFrame.new(0, 0.86, 0), Color3.fromRGB(255, 214, 110), Enum.Material.Neon)
	seam.CanCollide = false
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 196, 110)
	light.Range = 12
	light.Brightness = 1.6
	light.Parent = seam
	m.PrimaryPart = body
	if opts.site then
		m:SetAttribute("Site", opts.site)
		m:SetAttribute("Key", opts.key)
	end
	local function setOpen(angle)
		for _, e in lidParts do
			e.p.CFrame = hinge * CFrame.Angles(math.rad(angle), 0, 0) * e.off
		end
	end
	local function opened()
		seam.Transparency = 1
		light.Enabled = false
		m:SetAttribute("Opened", true)
	end
	if opts.opened then
		setOpen(70)
		opened()
	else
		local pr = Instance.new("ProximityPrompt")
		pr.Name = "Open"
		pr.ActionText = "Open"
		pr.ObjectText = "Chest"
		pr:SetAttribute("Short", "Open")
		pr.KeyboardKeyCode = Enum.KeyCode.E
		pr.GamepadKeyCode = Enum.KeyCode.ButtonX
		pr.HoldDuration = 0.5
		pr.MaxActivationDistance = 9
		pr.RequiresLineOfSight = false
		pr.Style = Enum.ProximityPromptStyle.Custom
		pr.Parent = body
		pr.Triggered:Connect(function(player)
			if m:GetAttribute("Opened") then
				return
			end
			CargoService.openChest(player, m, contents, setOpen, opened)
			pr:Destroy()
		end)
	end
	m.Parent = opts.parent or looseFolder
	return m
end

function CargoService.openChest(player, m, contents, setOpen, opened)
	local site, key = m:GetAttribute("Site"), m:GetAttribute("Key")
	if site and key then
		taken[site] = taken[site] or {}
		taken[site][key] = true
	end
	opened()
	task.spawn(function()
		for a = 10, 70, 10 do
			setOpen(a)
			task.wait(0.03)
		end
	end)
	local base = m.PrimaryPart.CFrame
	for n, id in contents do
		local off = (n - (#contents + 1) / 2) * 2.6
		local at = (base * CFrame.new(off, 0, -3.2)).Position
		local loose = CargoService.spawnLoose(id, at, { glow = Items.BY_ID[id].group == "Relic", yaw = math.random() * math.pi * 2 })
		loose:SetAttribute("FromChest", site or 0)
	end
	local who = if typeof(player) == "Instance" then player.DisplayName else "Someone"
	CargoService.say(who .. " opened a chest")
	if remotes and typeof(player) == "Instance" then
		remotes.Cargo:FireAllClients("chest", m.PrimaryPart.Position)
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
	return if to == "Camel" then "put" else "took"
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
		tell(player, string.format("%s: %s", Cargo.REASON[why] or "Can't", string.lower(label)))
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
	local where = if to == "Camel" then Cargo.WHERE.Camel.to else Cargo.WHERE[from].from
	CargoService.say(Cargo.logLine(player.DisplayName, verb(to), id, where))
	return true
end

-- 1-4 / tap a pocket: that thing into the hand; a small thing already there swaps back into its place
function CargoService.equip(player, index)
	local p = person(player)
	if type(index) ~= "number" then
		return false
	end
	index = math.floor(index)
	local id = p.Pocket[index]
	if not id then
		return false
	end
	local held = p.Hand[1]
	if held then
		local it = Items.BY_ID[held]
		if not it or not it.small then
			tell(player, "Your hands are full")
			return false
		end
		p.Pocket[index] = held
		p.Hand[1] = id
	else
		table.remove(p.Pocket, index)
		table.insert(p.Hand, id)
	end
	table.clear(p.fresh)
	publishPerson(player)
	return true
end

-- the hand thing back into the pockets
function CargoService.stow(player)
	local p = person(player)
	local id = p.Hand[1]
	if not id then
		return false
	end
	local ok, why = Cargo.canAdd("Pocket", p.Pocket, id)
	if not ok then
		tell(player, Cargo.REASON[why] or "No room")
		return false
	end
	table.remove(p.Hand, 1)
	table.insert(p.Pocket, id)
	table.clear(p.fresh)
	publishPerson(player)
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

-- auto-load: a fresh find in the hands goes into your camel bags when you walk up to your camel
function CargoService.autoLoad(player)
	local p = people[player]
	local root = hrp(player)
	if not p or not root or not next(p.fresh) then
		return
	end
	local list, model = holderOf(player, "Camel")
	local cr = model and model:FindFirstChild("Root")
	if not cr then
		return
	end
	local hum = player.Character:FindFirstChildOfClass("Humanoid")
	local seat = model:FindFirstChild("Saddle")
	local d = if hum and seat and hum.SeatPart == seat then 0 else flatDist(root.Position, cr.Position)
	if d > Cargo.AUTO_LOAD then
		return
	end
	local i = #p.Hand
	local changed = false
	while i >= 1 do
		if p.fresh[i] then
			local id = p.Hand[i]
			local ok, why = Cargo.canAdd("Camel", list, id)
			if ok then
				table.remove(p.Hand, i)
				table.insert(list, id)
				changed = true
				CargoService.say(Cargo.logLine(player.DisplayName, "put", id, Cargo.WHERE.Camel.to))
			else
				tell(player, string.format("%s in the camel bags - open them (B) to make room", Cargo.REASON[why]))
			end
		end
		i -= 1
	end
	table.clear(p.fresh)
	if changed then
		publishCamel(model)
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

-- lobby supplies travel with you: loaded into your camel bags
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
			if id and CargoService.addToCamel(model, id) then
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

local VALID = { Camel = true, Hand = true, Pocket = true }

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
		CargoService.registerCamel(model, "Camel")
		for _, id in CargoService.START_PACK do
			CargoService.addToCamel(model, id)
		end
		loadSupplies(player, model)
	end
	for _, player in Players:GetPlayers() do
		local m = CamelService.ownedBy(player)
		if m and not camelItems[m] then
			task.spawn(CamelService.onCamelGiven, player, m)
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
		elseif action == "equip" then
			CargoService.equip(player, a)
		elseif action == "stow" then
			CargoService.stow(player)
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
