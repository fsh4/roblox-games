-- E4 item list: every thing a caravan can carry. slots = room on a camel (1 or 2), kg = weight, small = also fits
-- the backpack and two fit in the hands, value = average sale price in silver (min, max for trade goods).
-- Items.build(id) makes the item's look: a few stud-style parts around a centre part "Main" (PrimaryPart),
-- about 1-2 studs across, bottom at y = 0 of the pivot. It runs in the game and in Lune (preview renders).
local R = if script
	then { Instance = Instance, Vector3 = Vector3, CFrame = CFrame, Color3 = Color3, Enum = Enum }
	else require("@lune/roblox")

local V3, CF, rgb = R.Vector3.new, R.CFrame, R.Color3.fromRGB

local Items = {}

Items.LIST = {
	-- survival
	{ id = "Waterskin", name = "Waterskin", group = "Survival", slots = 1, kg = 10, value = 5, shape = "skin", color = { 122, 78, 46 } },
	{ id = "WaterBarrel", name = "Water Barrel", group = "Survival", slots = 2, kg = 40, value = 18, shape = "barrel", color = { 140, 96, 56 } },
	{ id = "FeedSack", name = "Feed Sack", group = "Survival", slots = 1, kg = 10, value = 6, shape = "sack", color = { 196, 168, 112 } },
	{ id = "DryGrass", name = "Dry Grass", group = "Survival", slots = 1, kg = 3, value = 1, small = true, shape = "bundle", color = { 214, 186, 104 } },
	{ id = "Dates", name = "Dates", group = "Survival", slots = 1, kg = 2, value = 2, small = true, shape = "basket", color = { 110, 52, 30 } },
	{ id = "DriedMeat", name = "Dried Meat", group = "Survival", slots = 1, kg = 2, value = 4, small = true, shape = "wrap", color = { 150, 62, 48 } },
	{ id = "Cheese", name = "Cheese Skin", group = "Survival", slots = 1, kg = 3, value = 5, small = true, shape = "pouch", color = { 236, 214, 150 } },
	{ id = "Brushwood", name = "Brushwood", group = "Survival", slots = 1, kg = 2, value = 1, small = true, shape = "sticks", color = { 120, 92, 60 } },
	{ id = "Firewood", name = "Firewood", group = "Survival", slots = 1, kg = 8, value = 3, shape = "logs", color = { 116, 78, 46 } },
	-- tools
	{ id = "Shovel", name = "Shovel", group = "Tool", slots = 1, kg = 4, value = 8, shape = "shovel", color = { 150, 150, 156 } },
	{ id = "Rope", name = "Rope", group = "Tool", slots = 1, kg = 2, value = 4, small = true, shape = "coil", color = { 206, 176, 120 } },
	{ id = "Torch", name = "Torch", group = "Tool", slots = 1, kg = 1, value = 2, small = true, shape = "torch", color = { 112, 74, 44 } },
	{ id = "Bandage", name = "Bandage", group = "Tool", slots = 1, kg = 1, value = 6, small = true, shape = "roll", color = { 240, 234, 220 } },
	{ id = "Medicine", name = "Camel Medicine", group = "Tool", slots = 1, kg = 1, value = 12, small = true, shape = "flask", color = { 62, 140, 120 } },
	{ id = "Needle", name = "Needle and Thread", group = "Tool", slots = 1, kg = 1, value = 3, small = true, shape = "spool", color = { 168, 50, 42 } },
	{ id = "Lockpick", name = "Lockpick", group = "Tool", slots = 1, kg = 1, value = 5, small = true, shape = "pouch", color = { 70, 64, 60 } },
	{ id = "Padlock", name = "Padlock", group = "Tool", slots = 1, kg = 2, value = 15, small = true, shape = "lock", color = { 196, 150, 60 } },
	{ id = "Bell", name = "Camel Bell", group = "Tool", slots = 1, kg = 1, value = 10, small = true, shape = "bell", color = { 214, 162, 58 } },
	{ id = "Cover", name = "Saddle Cover", group = "Tool", slots = 1, kg = 3, value = 6, shape = "folded", color = { 44, 79, 138 } },
	{ id = "Tent", name = "Tent", group = "Tool", slots = 2, kg = 12, value = 25, shape = "bigroll", color = { 226, 210, 176 } },
	{ id = "FirePot", name = "Fire Pot", group = "Tool", slots = 1, kg = 2, value = 10, small = true, shape = "firepot", color = { 150, 84, 50 } },
	-- trade goods
	{ id = "Salt", name = "Salt Block", group = "Trade", slots = 1, kg = 15, value = { 12, 40 }, shape = "block", color = { 240, 236, 226 } },
	{ id = "Spice", name = "Spice Pouch", group = "Trade", slots = 1, kg = 3, value = { 20, 50 }, small = true, shape = "pouch", color = { 214, 120, 36 } },
	{ id = "Silk", name = "Silk Bolt", group = "Trade", slots = 1, kg = 6, value = { 40, 90 }, shape = "bolt", color = { 176, 52, 120 } },
	{ id = "Carpet", name = "Carpet", group = "Trade", slots = 1, kg = 15, value = { 30, 80 }, shape = "carpet", color = { 150, 40, 38 } },
	{ id = "Kilim", name = "Kilim", group = "Trade", slots = 1, kg = 10, value = { 15, 35 }, shape = "carpet", color = { 44, 92, 150 } },
	{ id = "Pottery", name = "Pottery", group = "Trade", slots = 1, kg = 8, value = { 15, 40 }, shape = "jar", color = { 196, 112, 70 } },
	{ id = "CopperPot", name = "Copper Pot", group = "Trade", slots = 1, kg = 12, value = { 20, 45 }, shape = "kettle", color = { 190, 102, 58 } },
	{ id = "SilverPlate", name = "Silver Plate", group = "Trade", slots = 1, kg = 2, value = { 40, 70 }, small = true, shape = "plate", color = { 210, 214, 222 } },
	{ id = "Fur", name = "Fur", group = "Trade", slots = 1, kg = 8, value = { 15, 60 }, shape = "folded", color = { 128, 96, 70 } },
	{ id = "Honey", name = "Honey Jar", group = "Trade", slots = 1, kg = 6, value = { 15, 35 }, shape = "jar", color = { 232, 170, 48 } },
	{ id = "Lapis", name = "Lapis Stone", group = "Trade", slots = 1, kg = 2, value = { 50, 140 }, small = true, shape = "gem", color = { 38, 70, 170 } },
	-- relics
	{ id = "GoldCup", name = "Golden Cup", group = "Relic", slots = 1, kg = 8, value = 250, shape = "cup", color = { 240, 190, 60 } },
	{ id = "OldSword", name = "Old Sword", group = "Relic", slots = 1, kg = 10, value = 200, shape = "sword", color = { 180, 184, 190 } },
	{ id = "Decree", name = "Sealed Decree", group = "Relic", slots = 1, kg = 1, value = 300, small = true, shape = "scroll", color = { 240, 226, 186 } },
	{ id = "CaravanSeal", name = "Lost Caravan Seal", group = "Relic", slots = 1, kg = 5, value = 150, shape = "seal", color = { 190, 140, 60 } },
}

Items.BY_ID = {}
for i, it in Items.LIST do
	it.index = i
	Items.BY_ID[it.id] = it
end

-- the lobby shop's supplies, as journey items
Items.FROM_SHOP = {
	water = "Waterskin",
	feed = "FeedSack",
	rope = "Rope",
	torch = "Torch",
	bandage = "Bandage",
	shovel = "Shovel",
	padlock = "Padlock",
	bell = "Bell",
}

function Items.get(id: string?)
	return id and Items.BY_ID[id] or nil
end

-- average value in silver (a trade good's price changes with the place: show the middle)
function Items.value(id: string): number
	local it = Items.BY_ID[id]
	if not it then
		return 0
	end
	local v = it.value
	if type(v) == "table" then
		return math.floor((v[1] + v[2]) / 2)
	end
	return v
end

function Items.valueText(id: string): string
	local it = Items.BY_ID[id]
	if not it then
		return ""
	end
	local v = it.value
	if type(v) == "table" then
		return string.format("%d-%d silver", v[1], v[2])
	end
	return string.format("%d silver", v)
end

-- looks -----------------------------------------------------------------------------------------------------

local function c3(t, k)
	k = k or 1
	return rgb(math.clamp(t[1] * k, 0, 255), math.clamp(t[2] * k, 0, 255), math.clamp(t[3] * k, 0, 255))
end

local INK = { 60, 38, 24 }
local ROPE = { 206, 176, 120 }
local WOOD = { 118, 80, 48 }

local function shapes(add, it)
	local col = it.color
	local s = it.shape
	if s == "skin" then
		add("Main", "Block", V3(1.3, 1.5, 0.8), CF.new(0, 0.85, 0), col)
		add("Belly", "Block", V3(1.1, 0.5, 0.9), CF.new(0, 0.35, 0), col, 0.9)
		add("Neck", "Cylinder", V3(0.45, 0.4, 0.4), CF.new(0, 1.8, 0) * CF.Angles(0, 0, math.rad(90)), col, 0.8)
		add("Cord", "Block", V3(1.34, 0.14, 0.84), CF.new(0, 1.35, 0), ROPE)
	elseif s == "barrel" then
		add("Main", "Cylinder", V3(2.2, 1.9, 1.9), CF.new(0, 1.1, 0) * CF.Angles(0, 0, math.rad(90)), col)
		add("Hoop1", "Cylinder", V3(0.18, 1.98, 1.98), CF.new(0, 0.45, 0) * CF.Angles(0, 0, math.rad(90)), INK)
		add("Hoop2", "Cylinder", V3(0.18, 1.98, 1.98), CF.new(0, 1.75, 0) * CF.Angles(0, 0, math.rad(90)), INK)
		add("Plug", "Cylinder", V3(0.2, 0.4, 0.4), CF.new(0, 2.25, 0) * CF.Angles(0, 0, math.rad(90)), WOOD)
	elseif s == "sack" then
		add("Main", "Block", V3(1.3, 1.4, 1.0), CF.new(0, 0.7, 0), col)
		add("Top", "Block", V3(0.9, 0.3, 0.7), CF.new(0, 1.55, 0), col, 0.9)
		add("Tie", "Block", V3(0.5, 0.2, 0.5), CF.new(0, 1.78, 0), ROPE, 0.8)
		add("Mark", "Block", V3(0.6, 0.6, 0.06), CF.new(0, 0.75, -0.52), { 168, 50, 42 })
	elseif s == "bundle" then
		add("Main", "Cylinder", V3(1.6, 0.9, 0.9), CF.new(0, 0.45, 0), col)
		add("Band", "Cylinder", V3(0.2, 0.96, 0.96), CF.new(0, 0.45, 0), ROPE, 0.8)
	elseif s == "sticks" then
		add("Main", "Block", V3(1.6, 0.3, 0.3), CF.new(0, 0.15, 0), col)
		add("S2", "Block", V3(1.5, 0.28, 0.28), CF.new(0.05, 0.42, 0.12) * CF.Angles(0, math.rad(8), 0), col, 0.85)
		add("S3", "Block", V3(1.5, 0.28, 0.28), CF.new(-0.05, 0.3, -0.25) * CF.Angles(0, math.rad(-10), 0), col, 1.1)
		add("Band", "Block", V3(0.18, 0.7, 0.8), CF.new(0, 0.3, 0), ROPE)
	elseif s == "logs" then
		add("Main", "Cylinder", V3(1.8, 0.6, 0.6), CF.new(0, 0.3, -0.32), col)
		add("L2", "Cylinder", V3(1.8, 0.6, 0.6), CF.new(0, 0.3, 0.32), col, 0.9)
		add("L3", "Cylinder", V3(1.8, 0.6, 0.6), CF.new(0, 0.82, 0), col, 1.1)
		add("Band", "Cylinder", V3(0.2, 1.3, 1.3), CF.new(0, 0.5, 0), ROPE)
	elseif s == "basket" then
		add("Main", "Cylinder", V3(0.7, 1.2, 1.2), CF.new(0, 0.35, 0) * CF.Angles(0, 0, math.rad(90)), { 196, 150, 86 })
		add("Fruit", "Cylinder", V3(0.3, 1.0, 1.0), CF.new(0, 0.75, 0) * CF.Angles(0, 0, math.rad(90)), col)
	elseif s == "wrap" then
		add("Main", "Block", V3(1.1, 0.6, 0.8), CF.new(0, 0.3, 0), col)
		add("Paper", "Block", V3(0.5, 0.64, 0.84), CF.new(0, 0.3, 0), { 214, 190, 140 })
	elseif s == "pouch" then
		add("Main", "Block", V3(0.9, 0.9, 0.9), CF.new(0, 0.45, 0), col)
		add("Neck", "Block", V3(0.5, 0.3, 0.5), CF.new(0, 1.0, 0), col, 0.85)
		add("Tie", "Block", V3(0.56, 0.12, 0.56), CF.new(0, 0.92, 0), ROPE)
	elseif s == "shovel" then
		add("Main", "Block", V3(0.22, 2.2, 0.22), CF.new(0, 1.3, 0), WOOD)
		add("Blade", "Block", V3(0.9, 0.9, 0.12), CF.new(0, 0.45, 0), col)
		add("Grip", "Block", V3(0.6, 0.18, 0.18), CF.new(0, 2.4, 0), WOOD, 0.8)
	elseif s == "coil" then
		add("Main", "Cylinder", V3(0.4, 1.3, 1.3), CF.new(0, 0.2, 0) * CF.Angles(0, 0, math.rad(90)), col)
		add("C2", "Cylinder", V3(0.36, 1.1, 1.1), CF.new(0, 0.5, 0) * CF.Angles(0, 0, math.rad(90)), col, 0.9)
		add("Hole", "Cylinder", V3(0.42, 0.5, 0.5), CF.new(0, 0.5, 0) * CF.Angles(0, 0, math.rad(90)), col, 0.6)
	elseif s == "torch" then
		add("Main", "Cylinder", V3(1.5, 0.28, 0.28), CF.new(0, 0.75, 0) * CF.Angles(0, 0, math.rad(90)), col)
		add("Wrap", "Cylinder", V3(0.4, 0.42, 0.42), CF.new(0, 1.5, 0) * CF.Angles(0, 0, math.rad(90)), { 70, 48, 32 })
		add("Flame", "Block", V3(0.3, 0.4, 0.3), CF.new(0, 1.85, 0), { 255, 170, 60 }, 1, "Neon")
	elseif s == "roll" then
		add("Main", "Cylinder", V3(0.7, 0.8, 0.8), CF.new(0, 0.4, 0), col)
		add("End", "Block", V3(0.5, 0.1, 0.06), CF.new(0.2, 0.06, -0.38), col, 0.9)
	elseif s == "flask" then
		add("Main", "Block", V3(0.7, 0.8, 0.5), CF.new(0, 0.4, 0), col)
		add("Neck", "Cylinder", V3(0.3, 0.22, 0.22), CF.new(0, 0.95, 0) * CF.Angles(0, 0, math.rad(90)), col, 0.8)
		add("Cork", "Cylinder", V3(0.14, 0.26, 0.26), CF.new(0, 1.15, 0) * CF.Angles(0, 0, math.rad(90)), WOOD)
	elseif s == "spool" then
		add("Main", "Cylinder", V3(0.7, 0.6, 0.6), CF.new(0, 0.35, 0) * CF.Angles(0, 0, math.rad(90)), col)
		add("Top", "Cylinder", V3(0.1, 0.8, 0.8), CF.new(0, 0.72, 0) * CF.Angles(0, 0, math.rad(90)), WOOD)
		add("Bottom", "Cylinder", V3(0.1, 0.8, 0.8), CF.new(0, 0.05, 0) * CF.Angles(0, 0, math.rad(90)), WOOD)
	elseif s == "lock" then
		add("Main", "Block", V3(0.8, 0.7, 0.35), CF.new(0, 0.35, 0), col)
		add("Shackle", "Block", V3(0.5, 0.45, 0.14), CF.new(0, 0.9, 0), { 160, 160, 166 })
		add("Hole", "Block", V3(0.14, 0.24, 0.06), CF.new(0, 0.32, -0.19), INK)
	elseif s == "bell" then
		add("Main", "Cylinder", V3(0.8, 0.8, 0.8), CF.new(0, 0.4, 0) * CF.Angles(0, 0, math.rad(90)), col)
		add("Lip", "Cylinder", V3(0.14, 1.0, 1.0), CF.new(0, 0.07, 0) * CF.Angles(0, 0, math.rad(90)), col, 0.85)
		add("Loop", "Block", V3(0.3, 0.3, 0.12), CF.new(0, 0.95, 0), INK)
	elseif s == "folded" then
		add("Main", "Block", V3(1.5, 0.6, 1.1), CF.new(0, 0.3, 0), col)
		add("Stripe", "Block", V3(1.54, 0.16, 1.14), CF.new(0, 0.3, 0), { 224, 166, 58 })
	elseif s == "bigroll" then
		add("Main", "Cylinder", V3(2.6, 1.1, 1.1), CF.new(0, 0.55, 0), col)
		add("Band1", "Cylinder", V3(0.2, 1.16, 1.16), CF.new(-0.8, 0.55, 0), ROPE, 0.8)
		add("Band2", "Cylinder", V3(0.2, 1.16, 1.16), CF.new(0.8, 0.55, 0), ROPE, 0.8)
		add("Pole", "Cylinder", V3(3.0, 0.2, 0.2), CF.new(0, 1.2, 0), WOOD)
	elseif s == "firepot" then
		add("Main", "Cylinder", V3(0.7, 0.9, 0.9), CF.new(0, 0.35, 0) * CF.Angles(0, 0, math.rad(90)), col)
		add("Ember", "Cylinder", V3(0.1, 0.7, 0.7), CF.new(0, 0.72, 0) * CF.Angles(0, 0, math.rad(90)), { 255, 120, 40 }, 1, "Neon")
		add("Handle", "Block", V3(1.0, 0.12, 0.12), CF.new(0, 0.95, 0), INK)
	elseif s == "block" then
		add("Main", "Block", V3(1.4, 0.9, 1.0), CF.new(0, 0.45, 0), col)
		add("Rope", "Block", V3(1.44, 0.94, 0.16), CF.new(0, 0.45, 0), ROPE)
	elseif s == "bolt" then
		add("Main", "Cylinder", V3(1.6, 0.8, 0.8), CF.new(0, 0.4, 0), col)
		add("Core", "Cylinder", V3(1.8, 0.3, 0.3), CF.new(0, 0.4, 0), WOOD)
		add("Shine", "Block", V3(1.2, 0.1, 0.3), CF.new(0, 0.79, 0), col, 1.3)
	elseif s == "carpet" then
		add("Main", "Cylinder", V3(2.0, 0.85, 0.85), CF.new(0, 0.43, 0), col)
		add("Edge1", "Cylinder", V3(0.16, 0.88, 0.88), CF.new(-0.85, 0.43, 0), { 224, 166, 58 })
		add("Edge2", "Cylinder", V3(0.16, 0.88, 0.88), CF.new(0.85, 0.43, 0), { 224, 166, 58 })
		add("Fringe", "Block", V3(0.14, 0.5, 0.5), CF.new(1.06, 0.43, 0), { 240, 230, 200 })
	elseif s == "jar" then
		add("Main", "Cylinder", V3(1.1, 1.0, 1.0), CF.new(0, 0.55, 0) * CF.Angles(0, 0, math.rad(90)), col)
		add("Neck", "Cylinder", V3(0.3, 0.6, 0.6), CF.new(0, 1.2, 0) * CF.Angles(0, 0, math.rad(90)), col, 0.85)
		add("Lid", "Cylinder", V3(0.12, 0.7, 0.7), CF.new(0, 1.38, 0) * CF.Angles(0, 0, math.rad(90)), WOOD)
		add("Band", "Cylinder", V3(0.14, 1.04, 1.04), CF.new(0, 0.8, 0) * CF.Angles(0, 0, math.rad(90)), { 44, 79, 138 })
	elseif s == "kettle" then
		add("Main", "Cylinder", V3(0.9, 1.2, 1.2), CF.new(0, 0.45, 0) * CF.Angles(0, 0, math.rad(90)), col)
		add("Lid", "Cylinder", V3(0.16, 0.9, 0.9), CF.new(0, 0.98, 0) * CF.Angles(0, 0, math.rad(90)), col, 0.8)
		add("Spout", "Block", V3(0.2, 0.2, 0.6), CF.new(0, 0.7, -0.75) * CF.Angles(math.rad(30), 0, 0), col, 0.9)
		add("Handle", "Block", V3(0.14, 0.5, 0.14), CF.new(0, 1.3, 0), INK)
	elseif s == "plate" then
		add("Main", "Cylinder", V3(0.14, 1.2, 1.2), CF.new(0, 0.07, 0) * CF.Angles(0, 0, math.rad(90)), col)
		add("Rim", "Cylinder", V3(0.08, 1.3, 1.3), CF.new(0, 0.16, 0) * CF.Angles(0, 0, math.rad(90)), col, 0.85)
	elseif s == "gem" then
		add("Main", "Block", V3(0.7, 0.6, 0.6), CF.new(0, 0.32, 0) * CF.Angles(0, math.rad(30), math.rad(12)), col)
		add("Fleck", "Block", V3(0.2, 0.2, 0.2), CF.new(0.12, 0.58, 0), { 240, 200, 80 }, 1, "Neon")
	elseif s == "cup" then
		add("Main", "Cylinder", V3(0.8, 0.9, 0.9), CF.new(0, 1.0, 0) * CF.Angles(0, 0, math.rad(90)), col)
		add("Stem", "Cylinder", V3(0.6, 0.3, 0.3), CF.new(0, 0.4, 0) * CF.Angles(0, 0, math.rad(90)), col, 0.9)
		add("Foot", "Cylinder", V3(0.14, 0.8, 0.8), CF.new(0, 0.07, 0) * CF.Angles(0, 0, math.rad(90)), col, 0.85)
		add("Gem", "Block", V3(0.2, 0.2, 0.1), CF.new(0, 1.0, -0.46), { 200, 40, 50 }, 1, "Neon")
	elseif s == "sword" then
		add("Main", "Block", V3(0.24, 2.2, 0.1), CF.new(0, 1.5, 0), col)
		add("Guard", "Block", V3(0.9, 0.16, 0.2), CF.new(0, 0.38, 0), { 214, 162, 58 })
		add("Grip", "Block", V3(0.18, 0.4, 0.18), CF.new(0, 0.18, 0), INK)
	elseif s == "scroll" then
		add("Main", "Cylinder", V3(1.2, 0.36, 0.36), CF.new(0, 0.18, 0), col)
		add("Seal", "Cylinder", V3(0.08, 0.3, 0.3), CF.new(0, 0.18, -0.2) * CF.Angles(0, math.rad(90), 0), { 168, 40, 36 })
		add("Ribbon", "Cylinder", V3(0.12, 0.4, 0.4), CF.new(0, 0.18, 0), { 168, 40, 36 })
	elseif s == "seal" then
		add("Main", "Cylinder", V3(0.5, 1.0, 1.0), CF.new(0, 0.25, 0) * CF.Angles(0, 0, math.rad(90)), col)
		add("Knob", "Cylinder", V3(0.5, 0.4, 0.4), CF.new(0, 0.7, 0) * CF.Angles(0, 0, math.rad(90)), col, 0.85)
		add("Face", "Cylinder", V3(0.06, 0.7, 0.7), CF.new(0, 0.01, 0) * CF.Angles(0, 0, math.rad(90)), INK)
	else
		add("Main", "Block", V3(1, 1, 1), CF.new(0, 0.5, 0), col)
	end
end

-- the item's look as a Model (PrimaryPart "Main", pivot at the bottom centre). opts.anchored, opts.collide
function Items.build(id: string, opts)
	opts = opts or {}
	local it = Items.BY_ID[id]
	local model = R.Instance.new("Model")
	model.Name = id
	local main
	local function add(name, shape, size, cf, col, k, material)
		local p = R.Instance.new("Part")
		p.Name = name
		p.Shape = if shape == "Cylinder" then R.Enum.PartType.Cylinder else R.Enum.PartType.Block
		p.Size = size
		p.CFrame = cf
		p.Color = c3(col, k)
		p.Material = if material == "Neon" then R.Enum.Material.Neon else R.Enum.Material.SmoothPlastic
		p.TopSurface = R.Enum.SurfaceType.Smooth
		p.BottomSurface = R.Enum.SurfaceType.Smooth
		p.Anchored = opts.anchored == true
		p.CanCollide = opts.collide == true and name == "Main"
		p.CanTouch = false
		p.CanQuery = name == "Main"
		p.Massless = true
		p.Parent = model
		if name == "Main" then
			main = p
		end
		return p
	end
	shapes(add, it or { shape = "", color = { 200, 0, 200 } })
	model.PrimaryPart = main
	model.WorldPivot = CF.new()
	if not opts.anchored then
		for _, p in model:GetChildren() do
			if p ~= main and p:IsA("BasePart") then
				local w = R.Instance.new("WeldConstraint")
				w.Part0 = main
				w.Part1 = p
				w.Parent = p
			end
		end
	end
	return model
end

return Items
