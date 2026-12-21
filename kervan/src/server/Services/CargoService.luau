-- Step 7 cargo, v8 (99 Nights sack + Dusty Trip trunk): walk up to a thing and take it (E / tap).
-- Light things go into your 4-slot bag (the hotbar), heavy things into your arms (slow). Walk a heavy find up to
-- your camel and it loads itself. B / CAMEL opens your camel's 12 slots next to it: tap a thing to move it
-- across. 1-4 / tapping a bag slot holds it in your hand; hold the USE button to drink, eat or bandage.
-- G / DROP puts down what you hold. Every move is a log line everybody sees. The server owns every list:
--   camel model: Cargo ("id,id"), CargoKg, LoadSpeed     player: Bag, Carry, Held (bag slot or 0), DragSpeed
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Items = require(ReplicatedStorage.Shared.Items)
local Cargo = require(ReplicatedStorage.Shared.Cargo)
local Journey = require(ReplicatedStorage.Shared.Journey)
local Enemies = require(ReplicatedStorage.Shared.Enemies)
local Outfit = require(ReplicatedStorage.Shared.Outfit)
local HoldGrip = require(ReplicatedStorage.Shared.HoldGrip)

local CargoService = {}

local JourneyService, CamelService, DataService
local remotes
local looseFolder

local camelItems = {} -- camel model -> { kind = "Camel", items = {} }
local people = {} -- player -> { Bag = {}, Carry = {}, held = 0, fresh = bool, handModels = {}, rate = {} }
local taken = {} -- site index -> { [anchor index] = true }
local siteLoose = {} -- site index -> { models }
local promised = {} -- site index -> { item ids sure to be there (a camel ran low) }
local tappedSites = {} -- site index -> true (a cactus tapped for water this run)
local log = {} -- the newest lines last

CargoService.camelItems = camelItems
CargoService.people = people
CargoService.log = log
CargoService.tappedSites = tappedSites

-- what lies where: site kind -> weighted list (an anchor stays empty with EMPTY chance)
CargoService.LOOT = {
	House = { FeedSack = 3, DryGrass = 2, Waterskin = 4, DriedMeat = 5, Dates = 4, Cheese = 2, Kilim = 2, CopperPot = 2, Pottery = 2, Cover = 2, Needle = 2, Torch = 2, Bandage = 1, Carpet = 1, SilverPlate = 0.5, Firewood = 2, Map = 0.6, Shovel = 0.6, Painting = 0.5, Binoculars = 0.35, CactusTap = 0.5, Club = 0.8, Scimitar = 0.3 },
	Hamlet = { FeedSack = 3, DryGrass = 2, Waterskin = 3, DriedMeat = 4, Dates = 3, Kilim = 2, CopperPot = 2, Pottery = 2, Cheese = 3, Carpet = 1, SilverPlate = 1, Lapis = 0.4, Firewood = 2.5, Tent = 0.4, Shovel = 0.8, Painting = 0.6, Rope = 1, Club = 0.8, Scimitar = 0.35 },
	Tent = { FeedSack = 2, DryGrass = 2, Waterskin = 3, Cheese = 3, Dates = 4, DriedMeat = 2, Kilim = 2, Rope = 2, Cover = 2, Carpet = 1, Tent = 1.2, Firewood = 1.5, Map = 0.6, Shovel = 0.4, CactusTap = 1, Club = 0.8, Scimitar = 0.25 },
	Ruin = { Pottery = 3, Brushwood = 3, SilverPlate = 1, Lockpick = 1, Lapis = 0.6, OldSword = 0.3, CaravanSeal = 0.3, Scimitar = 1, Ammo = 0.8, Painting = 0.5, Shovel = 0.5 },
	Wreck = { FeedSack = 2, Dates = 1.5, Salt = 3, Firewood = 3, Rope = 2, Shovel = 1.5, WaterBarrel = 1, Spice = 1, Silk = 0.5, Map = 0.7, CactusTap = 0.6, Binoculars = 0.4, Club = 1, Scimitar = 0.4, Ammo = 0.5 },
	Fallen = { FeedSack = 2, Waterskin = 2, DriedMeat = 3, Dates = 1.5, Bandage = 1.5, Medicine = 1, Club = 1.4, Rope = 1, Torch = 1, Silk = 0.4, Ammo = 1, Map = 0.8, Binoculars = 0.6, CactusTap = 0.6, Scimitar = 0.7 },
	Shed = { FeedSack = 3, Dates = 1, Shovel = 2.5, Rope = 2, Firewood = 3, DryGrass = 2, Torch = 1, Club = 2.2, Ammo = 0.5, CactusTap = 1 },
	WellOasis = { FeedSack = 3, Waterskin = 7, WaterBarrel = 3, Dates = 4, DriedMeat = 1.5, Honey = 1, Pottery = 1, CactusTap = 0.8 },
	MarketOasis = { FeedSack = 3, Dates = 2, DriedMeat = 2, Cheese = 1, Spice = 3, Salt = 2, Silk = 2, Carpet = 2, Kilim = 2, Pottery = 2, CopperPot = 1, Rope = 1, Torch = 1, Bandage = 1, Medicine = 1, Lapis = 0.5, Waterskin = 3, Painting = 0.8, Binoculars = 0.6 },
	MillOasis = { WaterBarrel = 4, Waterskin = 5, FeedSack = 4, Dates = 3, Cheese = 2, Honey = 1.5, DryGrass = 2, Shovel = 0.6 },
	Watchtower = { Ammo = 2, Torch = 2, Rope = 2, Waterskin = 2, DriedMeat = 2.5, Firewood = 2, Club = 1.2, Flintlock = 0.45, Map = 1.5, Binoculars = 1.4, Scimitar = 0.8 },
	Tomb = { Pottery = 2, SilverPlate = 1.5, Lapis = 1, Kilim = 1.5, Carpet = 1, CaravanSeal = 0.5, Decree = 0.3, Medicine = 1, Painting = 0.9 },
	NomadCamp = { FeedSack = 3, DryGrass = 2, Waterskin = 3, Cheese = 3, Dates = 3, DriedMeat = 2, Kilim = 2, Rope = 1.5, Carpet = 1, Tent = 0.8, Firewood = 2, Darbuka = 0.3, Map = 1.0, Shovel = 0.6, CactusTap = 1, Binoculars = 0.5, Club = 0.8, Scimitar = 0.4 },
	Stones = { Lapis = 1.5, SilverPlate = 1.5, Pottery = 2, OldSword = 0.4, CaravanSeal = 0.4, Ammo = 1 },
	SandKing = { GoldCup = 3, Lapis = 2, Silk = 2, Decree = 1, Flintlock = 1 },
	Snowman = { Medicine = 2, GoldCup = 1, Silk = 1, Honey = 2 },
	City = { WaterBarrel = 2, Waterskin = 2, FeedSack = 2, FirePot = 1, Medicine = 1 },
	Forage = { DryGrass = 3, Brushwood = 3 },
}
-- what a chest holds: the site's table plus a better chance at relics and trade goods
CargoService.CHEST = { Lapis = 1, SilverPlate = 1.5, Spice = 2, Silk = 1.5, GoldCup = 0.35, Decree = 0.2, OldSword = 0.3, CaravanSeal = 0.3, Medicine = 1, Scimitar = 1, Flintlock = 0.5, Ammo = 1.6, Darbuka = 0.45, Painting = 0.7, Binoculars = 0.6 }
CargoService.EMPTY = { House = 0.2, Hamlet = 0.2, Tent = 0.22, Ruin = 0.4, Wreck = 0.3, Fallen = 0.3, Shed = 0.3, Watchtower = 0.3, Tomb = 0.35, NomadCamp = 0.3, Stones = 0.4, SandKing = 0, Snowman = 0, Forage = 0.65, WellOasis = 0.05, MillOasis = 0.05, MarketOasis = 0.1 }
-- v49 variety (Dead Rails: every run rolls its houses afresh, the rare things lie deeper down the track): a thing
-- found often this run is less likely next time, and a tool nobody has found yet is sure to turn up past its share
-- of the road (Shovel early). Rolls are kept per site, so a house that streams out and back in holds the same.
CargoService.VARIETY = { each = 0.35, survival = 0.12 }
CargoService.PITY = { Shovel = 0.1, Rope = 0.14, CactusTap = 0.18, Torch = 0.22, Bandage = 0.28, Binoculars = 0.34, Lockpick = 0.42, Painting = 0.5 }
-- v52 weapons keep their own list, so a caravan is armed early: a club by km 2-3, a blade by km 10, a gun by km 21
CargoService.WEAPON_PITY = { Club = 0.04, Scimitar = 0.16, Flintlock = 0.35, Ammo = 0.36 }
CargoService.PITY_KINDS = { House = true, Hamlet = true, Tent = true, Wreck = true, Shed = true, NomadCamp = true, Fallen = true, Watchtower = true, Ruin = true }
local rolled = {} -- site index -> { [anchor] = item id or false }
local seen = {} -- item id -> times rolled this run
local rolledSeed = nil
CargoService.rolled = rolled
CargoService.seen = seen

local function freshRun()
	local seed = Workspace:GetAttribute("JourneySeed")
	if seed ~= rolledSeed then
		rolledSeed = seed
		table.clear(rolled)
		table.clear(seen)
	end
end

-- v51 food: every house, hamlet, tent, nomad camp and fallen traveller holds at least one thing to eat
CargoService.FOOD = { DriedMeat = 3, Dates = 3, Cheese = 2 }
CargoService.FOOD_KINDS = { House = true, Hamlet = true, Tent = true, NomadCamp = true, Fallen = true }

function CargoService.hasFood(memo)
	for _, id in memo do
		local use = id and Cargo.USE[id]
		if use and use.verb == "Eat" then
			return true
		end
	end
	return false
end

-- the weights with the things already found this run made rarer
function CargoService.varied(weights)
	local out = {}
	local v = CargoService.VARIETY
	for id, w in weights do
		local it = Items.BY_ID[id]
		local k = if it and it.group == "Survival" then v.survival else v.each
		out[id] = w / (1 + k * (seen[id] or 0))
	end
	return out
end

-- the tool (or weapon, from its own list) overdue at this share of the road and not found yet, or nil
function CargoService.overdue(f, list)
	local best, bestAt = nil, math.huge
	for id, at in list or CargoService.PITY do
		if f >= at and (seen[id] or 0) == 0 and at < bestAt then
			best, bestAt = id, at
		end
	end
	return best
end

-- the first camp teaches the loop: these always lie there (v9: just three, the camel should not fill at the start)
CargoService.CAMP = { "Waterskin", "Dates", "Carpet" }
local FORAGE = { Bush = true }
-- every camel leaves with a little water and feed, and wood for one short fire
CargoService.START_PACK = { "Waterskin", "FeedSack", "Firewood" }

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
		p = { Bag = {}, Carry = {}, held = 0, fresh = false, handModels = {}, rate = {} }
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
	local h = Cargo.holder(rec.kind, model)
	local kg = Cargo.kg(rec.items)
	model:SetAttribute("Cargo", Cargo.encode(rec.items))
	model:SetAttribute("CargoKg", kg)
	model:SetAttribute("LoadSpeed", Cargo.speedFactor(kg, h.limit, model:GetAttribute("Cover") == true) * (model:GetAttribute("SpeedMul") or 1))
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
	local show = {}
	if p.Carry[1] then
		table.insert(show, p.Carry[1])
	elseif p.held > 0 and p.Bag[p.held] then
		table.insert(show, p.Bag[p.held])
	end
	for _, id in show do
		local wpn = Enemies.WEAPONS[id]
		local look = ReplicatedStorage:FindFirstChild("WeaponLook")
		local tool = wpn and look and look:FindFirstChild(tostring(wpn.gear))
		if tool and tool:IsA("Tool") then
			local held = Outfit.hold(ch, tool)
			if held then
				held.Name = "Held_" .. id
				table.insert(p.handModels, held)
				continue
			end
		end
		local m = Items.build(id, { hand = true })
		m.Name = "Held_" .. id
		local pp = m.PrimaryPart
		if not pp then
			m:Destroy()
			continue
		end
		local shape = Items.get(id) and Items.get(id).shape
		local grip = HoldGrip.of(shape)
		if not Cargo.isHeavy(id) then
			-- v40 held in the hand (or the darbuka on the hip): anchored and unwelded, every client places it at the
			-- real fist after physics (Controllers/HeldController)
			-- loose and anchored first. Items.build makes the item round the origin, bottom centre, upright; an
			-- invisible "Pivot" part there becomes the primary part, so the model's pivot is that upright frame (the
			-- main part is often a cylinder lying on its side) and clients place the item by this part's CFrame
			for _, d in m:GetDescendants() do
				if d:IsA("WeldConstraint") or d:IsA("Weld") then
					d:Destroy()
				elseif d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CanQuery = false
					d.CanTouch = false
					d.Massless = true
				end
			end
			local anchor = Instance.new("Part")
			anchor.Name = "Pivot"
			anchor.Size = Vector3.new(0.1, 0.1, 0.1)
			anchor.Transparency = 1
			anchor.Anchored = true
			anchor.CanCollide = false
			anchor.CanQuery = false
			anchor.CanTouch = false
			anchor.Massless = true
			anchor.CFrame = CFrame.new()
			anchor.Parent = m
			m.PrimaryPart = anchor
			if grip.scale then
				m:ScaleTo(grip.scale)
			end
			HoldGrip.tag(m, shape, m:GetExtentsSize().Y)
			local base = right or left or torso
			if grip.drum and torso then
				m:PivotTo((torso :: BasePart).CFrame * HoldGrip.drum())
			elseif base and torso then
				local rot = (torso :: BasePart).CFrame.Rotation
				m:PivotTo(CFrame.new((base :: BasePart).Position - rot * Vector3.new(0, m:GetAttribute("GripY") :: number, 0)) * rot)
			end
			m.Parent = ch
			table.insert(p.handModels, m)
			continue
		end
		local size = m:GetExtentsSize()
		local part, c0
		if torso then
			part = torso
			local turn = if size.Z > size.X then CFrame.Angles(0, math.rad(90), 0) else CFrame.new()
			if Cargo.dragging(p.Carry) then
				c0 = CFrame.new(0, -torso.Size.Y / 2 - 1.6, -1.6) * turn
			else
				c0 = CFrame.new(0, -torso.Size.Y / 2 + 0.1 - size.Y / 2, -1.5) * turn
			end
		else
			m:Destroy()
			continue
		end
		local w = Instance.new("Weld")
		w.Name = "HandGrip"
		w.Part0 = part
		w.Part1 = pp
		w.C0 = c0
		w.C1 = pp.CFrame:Inverse() * m:GetPivot()
		w.Parent = pp
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide = false
				d.CanQuery = false
				d.Massless = true
			end
		end
		m:PivotTo(part.CFrame * c0)
		m.Parent = ch
		table.insert(p.handModels, m)
	end
end

-- sand goggles anywhere on you are worn up on the forehead and keep the grit out of your eyes in a sandstorm
local function wearGoggles(player, p)
	local on = table.find(p.Bag, "Goggles") ~= nil or table.find(p.Carry, "Goggles") ~= nil
	player:SetAttribute("Goggled", on)
	local ch = player.Character
	local head = ch and ch:FindFirstChild("Head") :: BasePart?
	local worn = p.goggles
	if worn and (not on or not head or worn.Parent ~= ch) then
		worn:Destroy()
		p.goggles = nil
		worn = nil
	end
	if on and head and not worn then
		local m = Items.build("Goggles")
		m.Name = "WornGoggles"
		local pp = m.PrimaryPart
		if not pp then
			m:Destroy()
			return
		end
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide = false
				d.CanQuery = false
				d.Massless = true
			end
		end
		local c0 = CFrame.new(0, head.Size.Y * 0.32, -head.Size.Z * 0.42) * CFrame.Angles(math.rad(-62), 0, 0) * CFrame.new(0, 0, -0.1)
		local w = Instance.new("Weld")
		w.Part0 = head
		w.Part1 = pp
		w.C0 = c0
		w.C1 = pp.CFrame:Inverse() * m:GetPivot()
		w.Parent = pp
		m:PivotTo(head.CFrame * c0)
		m.Parent = ch
		p.goggles = m
	end
end

local function publishPerson(player)
	local p = person(player)
	if p.held > 0 and not p.Bag[p.held] then
		p.held = 0
	end
	player:SetAttribute("Bag", Cargo.encode(p.Bag))
	player:SetAttribute("Carry", Cargo.encode(p.Carry))
	player:SetAttribute("Held", p.held)
	player:SetAttribute("DragSpeed", Cargo.carrySpeed(p.Carry))
	weldHandModels(player, p)
	wearGoggles(player, p)
end

CargoService.publishCamel = publishCamel
CargoService.publishPerson = publishPerson

-- what a player has in hand: the heavy thing in their arms, else the bag slot they hold
function CargoService.heldId(player)
	local p = people[player]
	if not p then
		return nil
	end
	return p.Carry[1] or (p.held > 0 and p.Bag[p.held]) or nil
end

-- what the caravan's camels carry, in silver (raiders smell it)
function CargoService.camelValue()
	local total = 0
	for model, rec in camelItems do
		if model.Parent then
			for _, id in rec.items do
				total += Items.value(id)
			end
		end
	end
	return total
end

-- a raider's hand in a camel's bags: the dearest thing goes; returns its id
-- a padlock or a bell fixed on the camel itself, not carried in its bags
function CargoService.wear(model, id)
	local f = Cargo.CAMEL_FOOD[id]
	if not f or not Cargo.camelWants(nil, nil, f.stat, model) then
		return false
	end
	if f.stat == "Lock" then
		model:SetAttribute("Locked", true)
		model:SetAttribute("LockHits", f.amount)
	elseif f.stat == "Bell" then
		model:SetAttribute("Belled", true)
		model:SetAttribute("CallMul", (model:GetAttribute("CallMul") or 1) * f.amount)
	else
		return false
	end
	return true
end

-- a padlocked camel turns the thief away a few times before the lock gives
function CargoService.stealFromCamel(model)
	local rec = camelItems[model]
	if not rec or #rec.items == 0 then
		return nil
	end
	if model:GetAttribute("Locked") == true then
		local left = (model:GetAttribute("LockHits") or 1) - 1
		model:SetAttribute("LockHits", math.max(left, 0))
		if left <= 0 then
			model:SetAttribute("Locked", false)
			CargoService.say("A raider broke a padlock off a camel")
		else
			CargoService.say("The padlock held against a raider")
		end
		return nil
	end
	local best, bestV = nil, -1
	for i, id in rec.items do
		local v = Items.value(id)
		if v > bestV then
			best, bestV = i, v
		end
	end
	local id = table.remove(rec.items, best)
	publishCamel(model)
	CargoService.say(Cargo.logLine("A raider", "took", id, "from a camel"))
	return id
end

-- holders ---------------------------------------------------------------------------------------------------

function CargoService.registerCamel(model, kind)
	camelItems[model] = { kind = kind, items = {} }
	publishCamel(model)
end

-- the holder a player means: "Camel" = their own camel, "Bag", "Carry"
local function holderOf(player, kind)
	if kind == "Bag" or kind == "Carry" then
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
	local ok, why = Cargo.canAdd(kind, list, id, model)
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

-- trading (step 8b): take one thing out of a holder by index; returns its id
function CargoService.takeAt(player, kind, index)
	local list, model = holderOf(player, kind)
	local id = list and type(index) == "number" and list[index]
	if not id then
		return nil
	end
	table.remove(list, index)
	if model then
		publishCamel(model)
	else
		local p = person(player)
		if kind == "Bag" then
			if p.held == index then
				p.held = 0
			elseif p.held > index then
				p.held -= 1
			end
		end
		publishPerson(player)
	end
	return id
end

-- take one of `id` from a player's arms or bag (a revive uses a bandage); returns ok
function CargoService.takeItem(player, id)
	local p = person(player)
	if p.Carry[1] == id then
		return CargoService.takeAt(player, "Carry", 1) == id
	end
	local held = p.held > 0 and p.Bag[p.held] == id and p.held or nil
	local at = held or table.find(p.Bag, id)
	if at then
		return CargoService.takeAt(player, "Bag", at) == id
	end
	return false
end

-- trading: a bought thing goes where it fits - pockets or arms, then the camel if it stands near, else at your feet
-- rounds for the flintlock: a number on the player, not things in a bag
function CargoService.addRounds(player, n)
	local now = player:GetAttribute("Rounds") or 0
	player:SetAttribute("Rounds", math.clamp(now + n, 0, Enemies.MAX_ROUNDS))
	return player:GetAttribute("Rounds")
end

-- a pouch of powder and shot; the Marksman gets a few more out of it. Returns what it gave and the new total.
function CargoService.addPouch(player)
	local n = Enemies.AMMO_POUCH + (player:GetAttribute("PouchBonus") or 0)
	return n, CargoService.addRounds(player, n)
end

-- opts.anyCamel: the camel takes it wherever it stands (a trader's sale); otherwise only a camel within 40 studs
function CargoService.give(player, id, opts)
	if id == "Ammo" then
		CargoService.addPouch(player)
		return "Rounds"
	end
	local where = Cargo.onYou(id)
	if CargoService.add(player, where, id) then
		return where
	end
	local model = CamelService and CamelService.ownedBy(player)
	local root = hrp(player)
	local reach = model and root and model:FindFirstChild("Root") and (opts and opts.anyCamel or flatDist(root.Position, model.Root.Position) < 40)
	if reach and CargoService.addToCamel(model, id) then
		return "Camel"
	end
	if root then
		CargoService.spawnLoose(id, root.Position + root.CFrame.LookVector * 3, { glow = true })
		return "Ground"
	end
	return nil
end

-- give straight onto a camel model (start supplies): returns ok
function CargoService.addToCamel(model, id)
	local rec = camelItems[model]
	if not rec or not Cargo.canAdd(rec.kind, rec.items, id, model) then
		return false
	end
	table.insert(rec.items, id)
	publishCamel(model)
	return true
end

-- v9: what a thing sells for at the city (trade goods: somewhere in their range)
function CargoService.price(id, rng)
	local it = Items.BY_ID[id]
	local v = it and it.value or 0
	if type(v) == "table" then
		return if rng then rng:NextInteger(v[1], v[2]) else math.floor((v[1] + v[2]) / 2)
	end
	return v
end

-- sell everything a player brought (their camel, bag and arms): returns silver, how many things, the best one
function CargoService.sellAll(player, rng)
	local total, n, best, bestV = 0, 0, nil, -1
	local mul = player:GetAttribute("SellMul") or 1
	local p = person(player)
	local lists = { p.Bag, p.Carry }
	local model = CamelService and CamelService.ownedBy(player)
	local rec = model and camelItems[model]
	if rec then
		table.insert(lists, rec.items)
	end
	for _, list in lists do
		for _, id in list do
			local v = math.floor(CargoService.price(id, rng) * mul + 0.5)
			total += v
			n += 1
			if v > bestV then
				best, bestV = id, v
			end
		end
		table.clear(list)
	end
	p.held = 0
	publishPerson(player)
	if model then
		publishCamel(model)
	end
	return total, n, best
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
	if opts.glow and remotes then
		remotes.Cargo:FireAllClients("dropped", m, at)
	end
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
	if id == "Ammo" then
		local spot = m.PrimaryPart.Position
		m:Destroy()
		if remotes then
			remotes.Cargo:FireAllClients("taken", spot, id)
		end
		local got, n = CargoService.addPouch(player)
		tell(player, string.format("+%d rounds (%d)", got, n))
		if remotes and typeof(player) == "Instance" then
			remotes.Cargo:FireClient(player, "got", id, "Rounds")
		end
		return true
	end
	local where = Cargo.onYou(id)
	if not Cargo.canAdd(where, p[where], id) then
		tell(player, if where == "Bag" then "Your bag is full (4) - put things on your camel (B)" else "Your arms are full - take that to your camel first")
		return false
	end
	local site, anchor = m:GetAttribute("Site"), m:GetAttribute("Anchor")
	if site and anchor then
		taken[site] = taken[site] or {}
		taken[site][anchor] = true
	end
	local spot = m.PrimaryPart.Position
	m:Destroy()
	if remotes then
		remotes.Cargo:FireAllClients("taken", spot, id)
	end
	table.insert(p[where], id)
	if id == "Flintlock" and not p.gunRounds then
		p.gunRounds = true
		CargoService.addRounds(player, Enemies.GUN_ROUNDS)
	end
	local info = Items.get(id)
	if where == "Bag" and info and info.group == "Trade" then
		p.freshBag = p.freshBag or {}
		table.insert(p.freshBag, id)
	end
	if where == "Carry" then
		p.fresh = true
	elseif p.held == 0 and not p.Carry[1] then
		p.held = #p.Bag
	end
	publishPerson(player)
	CargoService.say(Cargo.logLine(player.DisplayName, "found", id, ""))
	if CargoService.onFound then
		CargoService.onFound(player, id)
	end
	if remotes and typeof(player) == "Instance" then
		remotes.Cargo:FireClient(player, "got", id, where)
	end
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

-- v9 pacing (Dusty Trip: the road pays more the further you go). f = how far down the road (0..1).
-- Near the camp most houses are empty and hold one cheap thing; further on they hold more, and more of it is
-- trade goods and relics. Chests: few early, most buildings later; landmarks always have theirs.
CargoService.PACE = { emptyEarly = 0.35, chestEarly = 0.1, chestLate = 0.7, richEarly = 0.25, richLate = 1.8 }
local LANDMARK = { WellOasis = true, MarketOasis = true, MillOasis = true, City = true, StartCamp = true }

function CargoService.roadShare(place)
	local len = JourneyService and JourneyService.state and JourneyService.state.length or 0
	if not place or not place.s or len <= 0 then
		return 0
	end
	return math.clamp(place.s / len, 0, 1)
end

-- how many camels travel on this road (2..4 travellers find more food and water in the houses)
function CargoService.party(): number
	local n = 0
	if CamelService then
		for _, st in CamelService.camels do
			if st.owner and st.kind == "Ride" and not st.ambient and not st.drive then
				n += 1
			end
		end
	end
	return math.max(n, 1)
end

-- the loot table for a site, reweighted by how far down the road it is (and by party size for survival goods)
function CargoService.paced(table_, f, party: number?)
	local out = {}
	local pc = CargoService.PACE
	for id, w in table_ do
		local it = Items.BY_ID[id]
		local g = it and it.group
		local k = 1
		if g == "Trade" or g == "Relic" then
			k = pc.richEarly + (pc.richLate - pc.richEarly) * f
		elseif g == "Survival" then
			k = (1.3 - 0.6 * f) * (1 + 0.15 * ((party or 1) - 1))
		end
		out[id] = w * k
	end
	return out
end

-- how many things a building may hold at most, and whether a chest stands in it (seeded roll r)
function CargoService.maxThings(f)
	return 1 + math.floor(f * 3.2)
end

function CargoService.hasChest(kind, f, r)
	if LANDMARK[kind] or kind == "SandKing" then
		return true
	end
	local pc = CargoService.PACE
	return r < pc.chestEarly + (pc.chestLate - pc.chestEarly) * f
end

-- a camel ran low: the next houses down the road are sure to hold feed or water (Dusty Trip keeps a way out)
local PROMISE_KINDS = { House = true, Hamlet = true, Tent = true, Wreck = true }
CargoService.PROMISE_ITEM = { Feed = "FeedSack", Water = "Waterskin" }

function CargoService.placePromised(i, model)
	local list = promised[i]
	if not list or not model or not model.Parent then
		return
	end
	local anchor
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Loot" then
			anchor = d.Position
			break
		end
	end
	anchor = anchor or (model:GetPivot() * CFrame.new(0, 0.5, 0)).Position
	local done = taken[i] or {}
	siteLoose[i] = siteLoose[i] or {}
	for k, id in list do
		local key = 100 + k
		local already = false
		for _, m in siteLoose[i] do
			if m.Parent and m:GetAttribute("Anchor") == key then
				already = true
			end
		end
		if not done[key] and not already then
			local a = k * 2.1
			local pos = anchor + Vector3.new(math.cos(a) * 2.2, 0, math.sin(a) * 2.2)
			local m = CargoService.spawnLoose(id, pos, { site = i, anchor = key, yaw = a })
			table.insert(siteLoose[i], m)
		end
	end
end

-- returns the site indices that now promise the item
function CargoService.promise(stat, pos, count)
	local id = CargoService.PROMISE_ITEM[stat]
	local S = JourneyService and JourneyService.state
	if not id or not S or not S.sp or not S.plan then
		return {}
	end
	local s = Journey.project(S.sp, pos)
	local ahead = {}
	for i, p in S.plan.places do
		if not p.backdrop and PROMISE_KINDS[lootKind(p.kind)] and p.s > s + 40 then
			table.insert(ahead, i)
		end
	end
	table.sort(ahead, function(a, b)
		return S.plan.places[a].s < S.plan.places[b].s
	end)
	local out = {}
	for n = 1, math.min(count or 2, #ahead) do
		local i = ahead[n]
		promised[i] = promised[i] or {}
		if not table.find(promised[i], id) then
			table.insert(promised[i], id)
		end
		table.insert(out, i)
		if S.sites[i] then
			CargoService.placePromised(i, S.sites[i])
		end
	end
	return out
end

function CargoService.fillSite(i, model, place)
	if tappedSites[i] then
		model:SetAttribute("Tapped", true)
	end
	if place.backdrop then
		return
	end
	local f = CargoService.roadShare(place)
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
	local party = CargoService.party()
	local paced = table_ and CargoService.paced(table_, f, party)
	local placed = 0
	local cap = if LANDMARK[kind] or kind == "Forage" then 99 else CargoService.maxThings(f) + math.floor((party - 1) / 2)
	freshRun()
	local memo = rolled[i]
	if not memo then
		memo = {}
		for k in spots do
			local id
			if kind == "StartCamp" then
				id = CargoService.CAMP[k]
			else
				local empty = (CargoService.EMPTY[kind] or 0.15) + (if LANDMARK[kind] or kind == "Forage" then 0 else CargoService.PACE.emptyEarly * (1 - f)) - 0.05 * (party - 1)
				local roll = rng:NextNumber()
				id = pick(rng, CargoService.varied(paced))
				if roll < empty or placed >= cap then
					id = nil
				end
			end
			if id then
				placed += 1
				seen[id] = (seen[id] or 0) + 1
			end
			memo[k] = id or false
		end
		-- what a building is sure to hold: food in a home first, then an overdue tool, then an overdue weapon; each
		-- takes an empty anchor if there is one, else an ordinary thing's, never another sure one's
		local sure = {}
		local function ensure(id)
			local slot = nil
			for k in spots do
				if memo[k] == false then
					slot = k
					break
				elseif not sure[k] then
					slot = slot or k
				end
			end
			if slot then
				memo[slot] = id
				sure[slot] = true
				seen[id] = (seen[id] or 0) + 1
			end
		end
		if CargoService.FOOD_KINDS[kind] then
			local has = nil
			for k, id in memo do
				if not has and id and CargoService.hasFood({ id }) then
					has = k
				end
			end
			if has then
				sure[has] = true
			else
				ensure(pick(rng, CargoService.FOOD))
			end
		end
		if CargoService.PITY_KINDS[kind] then
			for _, kit in { CargoService.PITY, CargoService.WEAPON_PITY } do
				local due = CargoService.overdue(f, kit)
				if due then
					ensure(due)
				end
			end
		end
		rolled[i] = memo
	end
	for k, pos in spots do
		local id = memo[k] or nil
		if id and not done[k] then
			local m = CargoService.spawnLoose(id, pos, { site = i, anchor = k, yaw = rng:NextNumber(0, math.pi * 2) })
			table.insert(list, m)
		end
	end
	CargoService.placePromised(i, model)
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
		local there = CargoService.hasChest(place.kind, f, crng:NextNumber())
		local n = 1 + (if f > 0.35 then 1 else 0) + (if f > 0.65 and crng:NextNumber() < 0.5 then 1 else 0)
		for c = 1, n do
			local src = if c == 1 or crng:NextNumber() < 0.5 then CargoService.CHEST else (paced or CargoService.CHEST)
			table.insert(contents, pick(crng, if src == CargoService.CHEST then CargoService.paced(CargoService.CHEST, f) else src))
		end
		if not there then
			continue
		end
		local key = "c" .. k
		local m = CargoService.spawnChest(a.CFrame, contents, { site = i, key = key, opened = done[key] == true })
		table.insert(list, m)
	end
end

-- a treasure chest (v8, LihFolk style): plank body on little feet, brass corners and bands, ring handles, a lock
-- plate, a round barrel lid with studs and a warm glow at the seam. Hold E / tap to open: the lid swings up with an
-- overshoot, sparkles and a flash burst out and what is inside arcs out onto the sand in front of it.
local WOODC = Color3.fromRGB(122, 76, 42)
local WOODD = Color3.fromRGB(92, 56, 30)
local BRASS = Color3.fromRGB(214, 162, 58)
local BRASSL = Color3.fromRGB(240, 196, 80)

function CargoService.spawnChest(cf, contents, opts)
	opts = opts or {}
	local m = Instance.new("Model")
	m.Name = "Chest"
	local function part(name, size, at, color, mat, shape)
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
		p.CastShadow = name == "Main"
		if shape then
			p.Shape = shape
		end
		p.Parent = m
		return p
	end
	local CYL = Enum.PartType.Cylinder
	local base = cf * CFrame.new(0, 0.95, 0)
	local body = part("Main", Vector3.new(3.0, 1.6, 2.0), base, WOODC)
	-- planks: dark gaps along the front and back
	for _, y in { -0.27, 0.27 } do
		part("Gap", Vector3.new(3.02, 0.06, 2.02), base * CFrame.new(0, y, 0), WOODD)
	end
	-- feet and brass corners
	for _, x in { -1.3, 1.3 } do
		for _, z in { -0.82, 0.82 } do
			part("Foot", Vector3.new(0.4, 0.22, 0.4), base * CFrame.new(x, -0.88, z), WOODD)
			part("Corner", Vector3.new(0.46, 1.64, 0.46), base * CFrame.new(x * 1.02, 0, z * 1.02), BRASS)
		end
	end
	for _, x in { -0.75, 0.75 } do
		part("Band", Vector3.new(0.26, 1.64, 2.06), base * CFrame.new(x, 0, 0), BRASS)
	end
	-- ring handles on the sides
	for _, x in { -1.56, 1.56 } do
		part("Handle", Vector3.new(0.12, 0.5, 0.5), base * CFrame.new(x, 0.25, 0), WOODD, nil, nil)
		part("Ring", Vector3.new(0.08, 0.46, 0.46), base * CFrame.new(x + (x > 0 and 0.06 or -0.06), 0.15, 0) * CFrame.Angles(0, 0, 0), BRASSL, nil, CYL)
	end
	-- the lock plate on the front (-Z)
	part("LockPlate", Vector3.new(0.6, 0.7, 0.1), base * CFrame.new(0, 0.42, -1.04), BRASSL)
	part("Keyhole", Vector3.new(0.12, 0.24, 0.12), base * CFrame.new(0, 0.38, -1.06), Color3.fromRGB(40, 24, 12))

	local hinge = base * CFrame.new(0, 0.8, 1.0)
	local lid = Instance.new("Model")
	lid.Name = "Lid"
	lid.Parent = m
	local lidParts = {}
	local function lp(name, size, off, color, mat, shape)
		local p = part(name, size, hinge * off, color, mat, shape)
		p.Parent = lid
		table.insert(lidParts, { p = p, off = off })
		return p
	end
	-- a round-topped lid built in three steps (LihFolk brick arch), brass bands following the same steps
	local STEPS = { { 0.36, 2.04, 0.18 }, { 0.26, 1.6, 0.49 }, { 0.2, 1.0, 0.71 } }
	local function arch(name, w, x, color, grow)
		for k, st in STEPS do
			lp(if k == 1 then name else name .. k, Vector3.new(w, st[1] + grow, st[2] + grow), CFrame.new(x, st[3], -1.0), color)
		end
	end
	arch("LidTop", 3.04, 0, WOODC, 0)
	for _, x in { -0.75, 0.75 } do
		arch("LidBand", 0.28, x, BRASS, 0.06)
	end
	for _, x in { -1.4, 1.4 } do
		arch("LidCap", 0.26, x, BRASS, 0.06)
	end
	for k = -2, 2 do
		lp("Stud", Vector3.new(0.16, 0.16, 0.16), CFrame.new(k * 0.32, 0.83, -1.0), BRASSL, nil, Enum.PartType.Ball)
	end
	lp("Lock", Vector3.new(0.5, 0.45, 0.14), CFrame.new(0, 0.12, -2.07), BRASSL)
	local seam = part("Glow", Vector3.new(2.8, 0.12, 1.8), base * CFrame.new(0, 0.78, 0), Color3.fromRGB(255, 214, 110), Enum.Material.Neon)
	seam.CanCollide = false
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 196, 110)
	light.Range = 12
	light.Brightness = 1.6
	light.Parent = seam
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "Sparks"
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 226, 140), Color3.fromRGB(255, 170, 60))
	sparks.LightEmission = 0.6
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
	sparks.Lifetime = NumberRange.new(0.6, 1.2)
	sparks.Speed = NumberRange.new(6, 12)
	sparks.SpreadAngle = Vector2.new(35, 35)
	sparks.EmissionDirection = Enum.NormalId.Top
	sparks.Acceleration = Vector3.new(0, -12, 0)
	sparks.Rate = 2
	sparks.Parent = seam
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
		sparks.Rate = 0
		m:SetAttribute("Opened", true)
	end
	if opts.opened then
		setOpen(105)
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

-- back-out easing: past the end, then settle (the lid swings up and bounces a little)
local function backOut(t)
	local c = 1.9
	t -= 1
	return 1 + (c + 1) * t * t * t + c * t * t
end

function CargoService.openChest(player, m, contents, setOpen, opened)
	local site, key = m:GetAttribute("Site"), m:GetAttribute("Key")
	if site and key then
		taken[site] = taken[site] or {}
		taken[site][key] = true
	end
	local plan = site and JourneyService and JourneyService.state.plan
	local place = plan and plan.places[site]
	if place and CargoService.onChest and typeof(player) == "Instance" then
		CargoService.onChest(player, place.kind)
	end
	local glow = m:FindFirstChild("Glow")
	local sparks = glow and glow:FindFirstChild("Sparks")
	local light = glow and glow:FindFirstChildOfClass("PointLight")
	if sparks then
		sparks:Emit(40)
	end
	if light then
		light.Brightness = 5
		light.Range = 18
	end
	opened()
	if light then
		-- the flash fades with the glow
		light.Enabled = true
		task.delay(0.5, function()
			light.Enabled = false
		end)
	end
	task.spawn(function()
		local n = 14
		for k = 1, n do
			setOpen(105 * backOut(k / n))
			task.wait(1 / 30)
		end
	end)
	local base = m.PrimaryPart.CFrame
	for n, id in contents do
		local off = (n - (#contents + 1) / 2) * 2.6
		local at = (base * CFrame.new(off, 0, -3.4)).Position
		local loose = CargoService.spawnLoose(id, at, { glow = Items.BY_ID[id].group == "Relic", yaw = math.random() * math.pi * 2 })
		loose:SetAttribute("FromChest", site or 0)
		-- arc out of the chest onto the sand
		local final = loose:GetPivot()
		local from = base * CFrame.new(0, 1.2, 0)
		task.spawn(function()
			local steps = 12
			for k = 0, steps do
				if not loose.Parent then
					return
				end
				local t = k / steps
				local p = from.Position:Lerp(final.Position, t) + Vector3.new(0, math.sin(t * math.pi) * 3, 0)
				loose:PivotTo(CFrame.new(p) * final.Rotation * CFrame.Angles(0, (1 - t) * 4, 0))
				task.wait(1 / 30)
			end
			if loose.Parent then
				loose:PivotTo(final)
			end
		end)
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
	local ok, why = Cargo.canAdd(to, dst, id, dstModel)
	if not ok then
		local label = Cargo.HOLDERS[to].label
		tell(player, string.format("%s: %s", Cargo.REASON[why] or "Can't", string.lower(label)))
		return false
	end
	table.remove(src, index)
	table.insert(dst, id)
	local p = person(player)
	if from == "Carry" or to == "Carry" then
		p.fresh = false -- moved by hand: never loaded again by itself
	end
	if p.freshBag and (from == "Bag" or to == "Bag") then
		table.clear(p.freshBag)
	end
	if from == "Bag" and p.held >= index then
		p.held = if p.held == index then 0 else p.held - 1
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
	if remotes and typeof(player) == "Instance" then
		remotes.Cargo:FireClient(player, "moved", id, from, to)
	end
	return true
end

-- 1-4 / tap a bag slot: hold that thing in your hand (again = put it away). Not while carrying something heavy.
function CargoService.equip(player, index)
	local p = person(player)
	if type(index) ~= "number" then
		return false
	end
	index = math.floor(index)
	if index == 0 or p.held == index then
		p.held = 0
		publishPerson(player)
		return true
	end
	if not p.Bag[index] then
		return false
	end
	if p.Carry[1] then
		tell(player, "Your arms are full - put the heavy thing down (G) or on your camel")
		return false
	end
	p.held = index
	publishPerson(player)
	return true
end

-- put away what you hold (it stays in the bag)
function CargoService.stow(player)
	local p = person(player)
	if p.held == 0 then
		return false
	end
	p.held = 0
	publishPerson(player)
	return true
end

local function usable(p)
	local id = p.Carry[1] or (p.held > 0 and p.Bag[p.held]) or nil
	return id and Cargo.USE[id]
end

-- while the use button is held everyone sees it: "Using" = Drink / Eat / Bandage (drives the arm pose)
function CargoService.setUsing(player, on)
	local u = on and usable(person(player))
	player:SetAttribute("Using", if u then u.verb else "")
end

-- hold to use: the thing you hold (or carry) does its job: water, food, health; wood and the tent go to
-- CargoService.onCamp (CampService), which says whether it was used
function CargoService.use(player)
	player:SetAttribute("Using", "")
	local p = person(player)
	local from, index
	if p.Carry[1] then
		from, index = "Carry", 1
	elseif p.held > 0 and p.Bag[p.held] then
		from, index = "Bag", p.held
	else
		return false
	end
	local id = p[from][index]
	local u = Cargo.USE[id]
	if not u then
		return false
	end
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return false
	end
	p.cool = p.cool or {}
	local wait = (p.cool[id] or 0) - os.clock()
	if u.cooldown and wait > 0 then
		tell(player, string.format("The %s fills again in %ds", string.lower(Items.BY_ID[id].name), math.ceil(wait)))
		return false
	end
	if u.stat == "Fire" or u.stat == "Tent" then
		local camp = CargoService.onCamp
		if not camp or not camp(player, id, u) then
			return false
		end
	elseif u.stat == "Health" then
		if hum.Health >= hum.MaxHealth then
			tell(player, "You are not hurt")
			return false
		end
		hum.Health = math.min(hum.MaxHealth, hum.Health + u.amount * (if id == "Bandage" then player:GetAttribute("BandageMul") or 1 else 1))
	else
		local v = player:GetAttribute(u.stat) or 100
		if v >= 98 then
			tell(player, "You are not thirsty")
			return false
		end
		player:SetAttribute(u.stat, math.min(100, v + u.amount))
	end
	if u.cooldown then
		p.cool[id] = os.clock() + u.cooldown
		player:SetAttribute("Cool_" .. id, Workspace:GetServerTimeNow() + u.cooldown)
	end
	if not u.keep then
		table.remove(p[from], index)
		if from == "Bag" then
			p.held = 0
		end
	end
	publishPerson(player)
	if remotes and typeof(player) == "Instance" then
		remotes.Cargo:FireClient(player, "used", id, u.text)
	end
	return true
end

-- tap to play what you hold: a darbuka beat or a whip crack. Everyone else hears and sees it; the whip stings what is in
-- front and spurs the camel you ride.
-- v43 the lash catches a friend: no damage, they yelp and leap (every client plays it, Controllers/YelpController)
local yelped = setmetatable({}, { __mode = "k" })
function CargoService.yelps(player, root: BasePart)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude < 1e-3 then
		return 0
	end
	local now = os.clock()
	local n = 0
	for _, other in Players:GetPlayers() do
		local ch = other.Character
		local r = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if other ~= player and r and hum and hum.Health > 0 and now - (yelped[other] or 0) > Cargo.YELP.rest
			and Enemies.inSwing(root.Position, look.Unit, r.Position, Cargo.WHIP.reach) then
			yelped[other] = now
			n += 1
			task.delay(Cargo.YELP.delay, function()
				if other.Parent and player.Parent then
					remotes.Cargo:FireAllClients("yelp", other, player)
				end
			end)
		end
	end
	return n
end

-- v49 the cactus tap: a cactus near you gives water once (you drink, your camel near you drinks, a waterskin fills)

local function siteFolder(): Instance?
	local j = Workspace:FindFirstChild("Journey")
	return j and j:FindFirstChild("Sites")
end

function CargoService.tapCactus(player, root)
	local cactus = Cargo.cactusNear(siteFolder(), root.Position)
	if not cactus then
		tell(player, "Stand by a cactus to tap it")
		return false
	end
	cactus:SetAttribute("Tapped", true)
	local index = cactus:GetAttribute("Index")
	if type(index) == "number" then
		tappedSites[index] = true
	end
	local t = Cargo.TAP
	player:SetAttribute("Thirst", math.min(100, (player:GetAttribute("Thirst") or 100) + t.thirst))
	local model = CamelService and CamelService.ownedBy(player)
	local watered = false
	if model and model:FindFirstChild("Root") and flatDist(root.Position, model.Root.Position) < t.camelNear then
		CamelService.setNeeds(model, (model:GetAttribute("Feed") or 100) + t.camel)
		watered = true
	end
	local where = CargoService.give(player, "Waterskin")
	local skin = if where == "Ground" then "a waterskin lies at your feet" else "a waterskin is full"
	tell(player, if watered then "Cactus water: you and your camel drank, " .. skin else "Cactus water: you drank, " .. skin)
	CargoService.say(player.DisplayName .. " tapped a cactus for water")
	if remotes and watered then
		remotes.Cargo:FireClient(player, "fed", "Waterskin", "Water", t.camel)
	end
	return true
end

function CargoService.play(player, beat)
	local p = person(player)
	local id = CargoService.heldId(player)
	local rule = id and Cargo.PLAY[id]
	if not rule or rule.client then
		return false
	end
	local now = os.clock()
	if now - (p.played or 0) < rule.gap * 0.8 then
		return false
	end
	p.played = now
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not root or hum.Health <= 0 then
		return false
	end
	if id == "Darbuka" then
		beat = if beat == "tek" then "tek" else "doum"
	elseif id == "Shovel" then
		beat = "dig"
		if CargoService.onDig then
			CargoService.onDig(player, root)
		end
	elseif id == "CactusTap" then
		beat = "tap"
		if not CargoService.tapCactus(player, root) then
			return false
		end
	else
		beat = "crack"
		local EnemyService = CargoService.enemies
		if EnemyService then
			EnemyService.lash(player, root)
		end
		CargoService.yelps(player, root)
		local camel = CamelService and CamelService.ownedBy(player)
		if camel and hum.SeatPart and hum.SeatPart:IsDescendantOf(camel) then
			camel:SetAttribute("SpurMul", Cargo.WHIP.spur)
			camel:SetAttribute("SpurUntil", Workspace:GetServerTimeNow() + Cargo.WHIP.spurFor)
		end
	end
	if CargoService.onPlay then
		CargoService.onPlay(player, id)
	end
	for _, other in Players:GetPlayers() do
		if other ~= player then
			remotes.Cargo:FireClient(other, "play", player, id, beat)
		end
	end
	return true
end

-- feed or water your camel with what you hold, standing by it (or from its own bags: from = "Camel", index).
-- What you hold may also go to a friend's camel (target), standing by it.
function CargoService.feedCamel(player, from, index, target)
	local p = person(player)
	local model = CamelService and CamelService.ownedBy(player)
	local friend
	if target ~= nil and target ~= model then
		local st = typeof(target) == "Instance" and CamelService and CamelService.camels[target]
		if not st or not st.owner or st.kind ~= "Ride" or from == "Camel" then
			return false
		end
		model, friend = target, st.owner
	end
	if not model or not reaches(player, model) then
		return false
	end
	local list = if from == "Camel" then (camelItems[model] and camelItems[model].items) else p[from]
	if not list or type(index) ~= "number" then
		return false
	end
	local id = list[index]
	local f = id and Cargo.CAMEL_FOOD[id]
	if not f then
		return false
	end
	local v = model:GetAttribute("Feed") or 100
	local wound = model:GetAttribute("Wound") or 0
	if not Cargo.camelWants(v, wound, f.stat, model) then
		local whose = if friend then "That camel" else "Your camel"
		local why = if f.stat == "Wound" then " has no wounds" elseif f.stat == "Lock" then " is already locked" elseif f.stat == "Bell" then " already wears a bell" else " is full"
		tell(player, whose .. why)
		return false
	end
	if f.stat == "Lock" or f.stat == "Bell" then
		CargoService.wear(model, id)
	elseif f.stat == "Wound" then
		CamelService.setWound(model, wound - f.amount)
	else
		CamelService.setNeeds(model, v + f.amount)
	end
	table.remove(list, index)
	if from == "Bag" and p.held == index then
		p.held = 0
	elseif from == "Bag" and p.held > index then
		p.held -= 1
	end
	if from == "Camel" then
		publishCamel(model)
	end
	publishPerson(player)
	local how = if f.stat == "Wound" or f.stat == "Lock" or f.stat == "Bell" then f.stat elseif f.word == "WATER" then "Water" else "Feed"
	local verb = if how == "Wound" then "treated" elseif how == "Water" then "watered" elseif how == "Lock" then "padlocked" elseif how == "Bell" then "hung a bell on" else "fed"
	if friend then
		local name = if typeof(friend) == "Instance" then friend.DisplayName else "a friend"
		CargoService.say(string.format("%s %s %s's camel", player.DisplayName, verb, name))
		if typeof(friend) == "Instance" and remotes then
			remotes.Notify:FireClient(friend, "good", player.DisplayName .. " " .. verb .. " your camel", nil, "camel")
		end
	else
		CargoService.say(string.format("%s %s their camel", player.DisplayName, verb))
	end
	if remotes and typeof(player) == "Instance" then
		remotes.Cargo:FireClient(player, "fed", id, how, f.amount)
	end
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
	local p = person(player)
	if from == "Carry" then
		p.fresh = false
	elseif from == "Bag" and p.held >= index then
		p.held = if p.held == index then 0 else p.held - 1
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

-- auto-load: a fresh heavy find in your arms goes onto your camel when you walk up to it
local function loadFreshBag(player, p, list, model)
	local moved = 0
	for i = #p.freshBag, 1, -1 do
		local id = p.freshBag[i]
		local at = table.find(p.Bag, id)
		if at and Cargo.canAdd("Camel", list, id, model) then
			table.remove(p.Bag, at)
			table.insert(list, id)
			if p.held >= at then
				p.held = if p.held == at then 0 else p.held - 1
			end
			moved += 1
			CargoService.say(Cargo.logLine(player.DisplayName, "put", id, Cargo.WHERE.Camel.to))
			if remotes and typeof(player) == "Instance" then
				remotes.Cargo:FireClient(player, "moved", id, "Bag", "Camel")
			end
		end
		table.remove(p.freshBag, i)
	end
	if moved > 0 then
		if p.held == 0 and #p.Bag > 0 and not p.Carry[1] then
			p.held = 1
		end
		publishCamel(model)
		publishPerson(player)
	end
end

function CargoService.autoLoad(player)
	local p = people[player]
	local root = hrp(player)
	local bagFresh = p and p.freshBag and #p.freshBag > 0
	if not p or not root or not (p.fresh or bagFresh) then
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
	if bagFresh then
		loadFreshBag(player, p, list, model)
	end
	if not p.fresh then
		return
	end
	local id = p.Carry[1]
	p.fresh = false
	if not id then
		return
	end
	local ok, why = Cargo.canAdd("Camel", list, id, model)
	if not ok then
		tell(player, string.format("%s on your camel - open it (B) to make room", if why == "room" then "No room" else "Too heavy"))
		return
	end
	table.remove(p.Carry, 1)
	table.insert(list, id)
	CargoService.say(Cargo.logLine(player.DisplayName, "put", id, Cargo.WHERE.Camel.to))
	publishCamel(model)
	publishPerson(player)
	if remotes and typeof(player) == "Instance" then
		remotes.Cargo:FireClient(player, "moved", id, "Carry", "Camel")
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
			if id and (CargoService.wear(model, id) or CargoService.addToCamel(model, id)) then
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

local VALID = { Camel = true, Bag = true, Carry = true }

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
	CamelService.onLow = function(_owner, stat, pos)
		CargoService.promise(stat, pos, math.max(2, CargoService.party()))
	end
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
		if type(action) ~= "string" or not allow(player, if action == "play" then "play" else "act", 0.12) then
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
		elseif action == "use" then
			CargoService.use(player)
		elseif action == "play" then
			CargoService.play(player, a)
		elseif action == "feed" and VALID[a] then
			CargoService.feedCamel(player, a, b, if typeof(c) == "Instance" then c else nil)
		elseif action == "using" then
			CargoService.setUsing(player, a == true)
		elseif action == "log" then
			remotes.Cargo:FireClient(player, "history", log)
		end
	end)

	local function added(player)
		person(player)
		publishPerson(player)
		player.CharacterAdded:Connect(function()
			-- what was in your arms falls where you were; the bag stays with you
			local p = person(player)
			p.held = 0
			task.defer(publishPerson, player)
			if p.lastPos and #p.Carry > 0 then
				for _, id in p.Carry do
					CargoService.spawnLoose(id, p.lastPos, { glow = true })
				end
				table.clear(p.Carry)
				p.fresh = false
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
			for k, id in p.Carry do
				CargoService.spawnLoose(id, p.lastPos, { glow = true })
			end
			for k, id in p.Bag do
				local a = math.rad(k * 80)
				CargoService.spawnLoose(id, p.lastPos + Vector3.new(math.cos(a) * 2.5, 0, math.sin(a) * 2.5), { glow = true })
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
