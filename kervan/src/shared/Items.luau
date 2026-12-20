-- E4 item list: every thing a caravan can carry. slots = room on a camel (1 or 2), kg = weight, small = also fits
-- a pocket, value = average sale price in silver (min, max for trade goods).
-- Items.build(id) makes the item's look: a few stud-style parts around a centre part "Main" (PrimaryPart),
-- about 1-2 studs across, bottom at y = 0 of the pivot. It runs in the game and in Lune (preview renders).
local R = if script
	then { Instance = Instance, Vector3 = Vector3, CFrame = CFrame, Color3 = Color3, Enum = Enum, Vector2 = Vector2, ColorSequence = ColorSequence, NumberSequence = NumberSequence, NumberSequenceKeypoint = NumberSequenceKeypoint, NumberRange = NumberRange }
	else require("@lune/roblox")

local V3, CF, rgb = R.Vector3.new, R.CFrame, R.Color3.fromRGB

local Items = {}

-- v40 a flame's light is tagged so every client flickers it (Controllers/FlameController); the base values are kept
-- on the light. Only in the game: the preview tool has no tags.
local function flicker(light)
	if not script then
		return
	end
	light:SetAttribute("BaseB", light.Brightness)
	light:SetAttribute("BaseR", light.Range)
	game:GetService("CollectionService"):AddTag(light, "FlameLight")
end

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
	{ id = "Map", name = "Map", group = "Tool", slots = 1, kg = 1, value = 10, small = true, shape = "map", color = { 222, 204, 160 } },
	{ id = "Cover", name = "Saddle Cover", group = "Tool", slots = 1, kg = 3, value = 6, shape = "folded", color = { 44, 79, 138 } },
	{ id = "Tent", name = "Tent", group = "Tool", slots = 2, kg = 12, value = 25, shape = "bigroll", color = { 226, 210, 176 } },
	{ id = "FirePot", name = "Fire Pot", group = "Tool", slots = 1, kg = 2, value = 10, small = true, shape = "firepot", color = { 150, 84, 50 } },
	-- v49 a brass tap: pushed into a cactus it gives water for you, your camel and a small waterskin (once a cactus)
	{ id = "CactusTap", name = "Cactus Tap", group = "Tool", slots = 1, kg = 2, value = 12, small = true, shape = "tap", color = { 204, 154, 62 } },
	-- weapons (step 8e): held in the hand they show the real Roblox gear (Enemies.WEAPONS); these are the looks on the ground
	{ id = "Club", name = "Wooden Club", group = "Weapon", slots = 1, kg = 3, value = 6, small = true, shape = "club", color = { 120, 84, 52 } },
	{ id = "Scimitar", name = "Scimitar", group = "Weapon", slots = 1, kg = 3, value = 30, small = true, shape = "scimitar", color = { 196, 200, 206 } },
	{ id = "Flintlock", name = "Flintlock Pistol", group = "Weapon", slots = 1, kg = 2, value = 60, small = true, shape = "pistol", color = { 92, 62, 40 } },
	-- v27 ammo: a pouch of powder and shot goes straight into your rounds (no slot), like Dead Rails bullets
	{ id = "Ammo", name = "Powder and Shot", group = "Weapon", slots = 1, kg = 1, value = 4, small = true, shape = "pouch", color = { 58, 52, 48 } },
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
	-- v49 goods worth carrying: binoculars (hold and tap LOOK to see far) and a painting of the desert
	{ id = "Binoculars", name = "Binoculars", group = "Trade", slots = 1, kg = 2, value = { 35, 80 }, small = true, shape = "binoculars", color = { 92, 62, 40 } },
	{ id = "Painting", name = "Painting", group = "Trade", slots = 1, kg = 6, value = { 60, 150 }, shape = "painting", color = { 200, 152, 60 } },
	{ id = "Lapis", name = "Lapis Stone", group = "Trade", slots = 1, kg = 2, value = { 50, 140 }, small = true, shape = "gem", color = { 38, 70, 170 } },
	-- v39 rare things: the wandering merchant's wares (dear, never in chests) and a drum to play by the fire
	{ id = "OilLamp", name = "Oil Lamp", group = "Rare", slots = 1, kg = 2, value = 60, small = true, shape = "lamp", color = { 214, 160, 62 } },
	{ id = "Hourglass", name = "Hourglass", group = "Rare", slots = 1, kg = 1, value = 70, small = true, shape = "hourglass", color = { 150, 98, 52 } },
	{ id = "GoldSkin", name = "Golden Waterskin", group = "Rare", slots = 1, kg = 6, value = 110, shape = "goldskin", color = { 232, 178, 58 } },
	{ id = "Goggles", name = "Sand Goggles", group = "Rare", slots = 1, kg = 1, value = 80, small = true, shape = "goggles", color = { 112, 72, 40 } },
	{ id = "Whip", name = "Camel Whip", group = "Rare", slots = 1, kg = 2, value = 90, small = true, shape = "whip", color = { 96, 58, 32 } },
	{ id = "Darbuka", name = "Darbuka", group = "Rare", slots = 1, kg = 3, value = 45, small = true, shape = "darbuka", color = { 168, 58, 44 } },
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

-- v8 looks (LihFolk style): chunky round forms built from many small parts: a body, rims and bands in a darker
-- or lighter tone, stitches, ties and a highlight. Every look stays under 3.2 studs and its bottom at y = 0.
local GOLD = { 224, 166, 58 }
local LEATHER = { 92, 58, 34 }
local CLOTH = { 214, 196, 150 }
local RED = { 168, 50, 42 }
local BLUE = { 44, 79, 138 }
local IRON = { 70, 66, 64 }

local function shapes(add, it)
	local col = it.color
	local s = it.shape
	local R90 = math.rad(90)
	-- vertical cylinder (axis Y), centre y
	local function cy(name, h, d, x, y, z, c, k, m)
		return add(name, "Cylinder", V3(h, d, d), CF.new(x, y, z) * CF.Angles(0, 0, R90), c, k, m)
	end
	-- cylinder along X
	local function cx(name, len, d, x, y, z, c, k, m)
		return add(name, "Cylinder", V3(len, d, d), CF.new(x, y, z), c, k, m)
	end
	-- cylinder along Z
	local function cz(name, len, d, x, y, z, c, k, m)
		return add(name, "Cylinder", V3(len, d, d), CF.new(x, y, z) * CF.Angles(0, R90, 0), c, k, m)
	end
	local function bx(name, sx, sy, sz, x, y, z, c, k, m, rot)
		return add(name, "Block", V3(sx, sy, sz), CF.new(x, y, z) * (rot or CF.new()), c, k, m)
	end
	local function ball(name, d, x, y, z, c, k, m)
		return add(name, "Ball", V3(d, d, d), CF.new(x, y, z), c, k, m)
	end
	if s == "skin" then
		-- a fat leather waterskin: round belly, shoulder, stitched seam, neck with a wooden stopper, a strap
		bx("Main", 1.15, 1.0, 0.8, 0, 0.85, 0, col)
		cz("Belly", 0.8, 1.2, 0, 0.6, 0, col, 0.95)
		cz("Shoulder", 0.78, 0.9, 0, 1.3, 0, col, 1.05)
		bx("Seam", 1.2, 0.07, 0.84, 0, 0.95, 0, col, 0.7)
		cy("Neck", 0.4, 0.42, 0, 1.85, 0, col, 0.85)
		cy("Tie", 0.1, 0.52, 0, 1.72, 0, ROPE)
		cy("Stopper", 0.2, 0.34, 0, 2.12, 0, WOOD)
		cy("Knob", 0.1, 0.2, 0, 2.26, 0, WOOD, 0.8)
		bx("Strap", 0.14, 1.75, 0.12, 0.1, 1.05, -0.42, ROPE, 0.9, nil, CF.Angles(0, 0, math.rad(32)))
		bx("Shine", 0.5, 0.1, 0.05, -0.25, 1.15, -0.42, col, 1.45)
	elseif s == "barrel" then
		-- staves (a 12-sided body), two iron hoops, a bung and a tap
		cy("Main", 2.1, 1.75, 0, 1.05, 0, col)
		cy("Belly", 1.1, 1.9, 0, 1.05, 0, col, 1.05)
		for k, y in { 0.28, 1.82 } do
			cy("Hoop" .. k, 0.16, 1.86, 0, y, 0, IRON)
		end
		cy("Hoop3", 0.12, 1.96, 0, 1.05, 0, IRON, 1.1)
		cy("Lid", 0.06, 1.55, 0, 2.02, 0, col, 0.8)
		cy("Bung", 0.16, 0.36, 0.4, 2.1, 0, WOOD, 0.8)
		cz("Tap", 0.4, 0.18, 0, 0.45, -1.02, WOOD, 0.7)
		bx("Stave", 0.08, 1.7, 0.05, -0.5, 1.05, -0.86, col, 0.75)
		bx("Stave2", 0.08, 1.7, 0.05, 0.5, 1.05, -0.86, col, 0.75)
	elseif s == "sack" then
		-- a burlap sack: soft body, gathered neck, rope tie with tails, a red stamp
		bx("Main", 1.2, 1.1, 0.95, 0, 0.62, 0, col)
		cz("Round", 0.95, 1.2, 0, 0.6, 0, col, 0.95)
		bx("Fold", 1.0, 0.35, 0.8, 0, 1.3, 0, col, 1.05)
		bx("Neck", 0.5, 0.35, 0.45, 0, 1.62, 0, col, 0.9)
		cy("Tie", 0.12, 0.58, 0, 1.55, 0, ROPE, 0.85)
		bx("Tail", 0.1, 0.4, 0.06, 0.22, 1.35, -0.3, ROPE, 0.85, nil, CF.Angles(0, 0, math.rad(-20)))
		cy("Puff", 0.2, 0.62, 0, 1.88, 0, col, 1.1)
		bx("Stamp", 0.55, 0.45, 0.05, 0, 0.72, -0.5, RED)
		bx("StampIn", 0.3, 0.22, 0.06, 0, 0.72, -0.5, CLOTH)
		bx("Patch", 0.3, 0.3, 0.05, 0.38, 0.3, 0.49, col, 0.8)
	elseif s == "bundle" then
		cx("Main", 1.7, 0.85, 0, 0.43, 0, col)
		for k, x in { -0.5, 0.5 } do
			cx("Band" .. k, 0.14, 0.9, x, 0.43, 0, ROPE, 0.8)
		end
		for k = 1, 4 do
			bx("Straw" .. k, 0.5, 0.08, 0.08, (k % 2 == 0) and 0.98 or -0.98, 0.3 + k * 0.08, -0.2 + k * 0.1, col, 1.1, nil, CF.Angles(0, 0, math.rad(k * 9 - 20)))
		end
	elseif s == "sticks" then
		for k = 1, 5 do
			local a = (k - 3) * 8
			cx(if k == 1 then "Main" else "S" .. k, 1.6 - (k % 2) * 0.15, 0.22, (k % 3 - 1) * 0.06, 0.12 + (k > 3 and 0.2 or 0), -0.32 + (k - 1) * 0.16, col, 0.85 + k * 0.05).CFrame *= CF.Angles(0, math.rad(a), 0)
		end
		cx("Band", 0.14, 0.62, 0, 0.25, 0, ROPE)
		bx("Twig", 0.4, 0.06, 0.06, 0.6, 0.38, 0.1, col, 1.2, nil, CF.Angles(0, 0, math.rad(35)))
	elseif s == "logs" then
		local spots = { { 0, 0.3, -0.33 }, { 0, 0.3, 0.33 }, { 0, 0.82, 0 } }
		for k, p in spots do
			cx(if k == 1 then "Main" else "L" .. k, 1.7, 0.6, p[1], p[2], p[3], col, 0.9 + k * 0.06)
			cx("Ring" .. k, 0.04, 0.44, 0.86, p[2], p[3], { 214, 176, 120 })
			cx("RingB" .. k, 0.04, 0.44, -0.86, p[2], p[3], { 214, 176, 120 })
		end
		cx("Band", 0.16, 1.3, 0.3, 0.6, 0, ROPE)
	elseif s == "basket" then
		-- a woven date basket heaped with fruit
		cy("Main", 0.55, 1.2, 0, 0.28, 0, { 196, 150, 86 })
		cy("Weave", 0.1, 1.26, 0, 0.18, 0, { 170, 124, 64 })
		cy("Rim", 0.12, 1.3, 0, 0.56, 0, { 170, 124, 64 })
		local fruit = { { 0, 0.7, 0 }, { 0.3, 0.66, 0.2 }, { -0.3, 0.66, 0.15 }, { 0.15, 0.68, -0.3 }, { -0.2, 0.68, -0.25 }, { 0.05, 0.9, 0.05 } }
		for k, p in fruit do
			ball("Date" .. k, 0.36, p[1], p[2], p[3], col, 0.9 + (k % 3) * 0.1)
		end
	elseif s == "wrap" then
		bx("Main", 1.1, 0.55, 0.75, 0, 0.28, 0, col)
		bx("Fat", 0.9, 0.12, 0.6, 0, 0.58, 0, { 236, 200, 170 })
		bx("Paper", 0.45, 0.6, 0.8, 0.1, 0.3, 0, { 214, 190, 140 })
		bx("String", 0.08, 0.62, 0.82, -0.2, 0.31, 0, ROPE, 0.9)
		bx("String2", 1.14, 0.08, 0.08, 0, 0.58, -0.3, ROPE, 0.9)
	elseif s == "pouch" then
		-- a drawstring pouch: round bottom, gathered neck with a ruffle, a contrasting band
		cy("Main", 0.6, 0.95, 0, 0.42, 0, col)
		ball("Bottom", 0.95, 0, 0.42, 0, col, 0.95)
		cy("Band", 0.12, 0.98, 0, 0.6, 0, col, 0.75)
		cy("Neck", 0.22, 0.5, 0, 0.88, 0, col, 0.9)
		cy("Tie", 0.08, 0.56, 0, 0.86, 0, ROPE)
		cy("Ruffle", 0.14, 0.66, 0, 1.03, 0, col, 1.08)
		bx("Cord", 0.06, 0.35, 0.06, 0.24, 0.72, -0.22, ROPE, 1, nil, CF.Angles(0, 0, math.rad(-25)))
		ball("Bead", 0.12, 0.31, 0.55, -0.24, GOLD)
	elseif s == "shovel" then
		cy("Main", 1.9, 0.18, 0, 1.45, 0, WOOD)
		bx("Blade", 0.85, 0.75, 0.1, 0, 0.42, 0, col)
		bx("Tip", 0.55, 0.18, 0.1, 0, 0.0 + 0.09, 0, col, 0.9)
		bx("Socket", 0.26, 0.4, 0.16, 0, 0.88, 0, col, 0.75)
		bx("Rivet", 0.08, 0.08, 0.2, 0, 0.9, 0, IRON)
		bx("Grip", 0.55, 0.14, 0.16, 0, 2.42, 0, WOOD, 0.8)
		bx("GripL", 0.1, 0.3, 0.14, -0.24, 2.3, 0, WOOD, 0.8)
		bx("GripR", 0.1, 0.3, 0.14, 0.24, 2.3, 0, WOOD, 0.8)
		bx("Edge", 0.85, 0.06, 0.12, 0, 0.78, 0, col, 1.25)
	elseif s == "coil" then
		for k = 1, 4 do
			cy(if k == 1 then "Main" else "C" .. k, 0.18, 1.3 - k * 0.08, 0, 0.1 + (k - 1) * 0.17, 0, col, 0.9 + (k % 2) * 0.12)
		end
		cy("Hole", 0.72, 0.42, 0, 0.36, 0, col, 0.55)
		bx("End", 0.14, 0.14, 0.5, 0.55, 0.62, -0.3, col, 1.05, nil, CF.Angles(math.rad(-30), 0, 0))
		bx("Whip", 0.6, 0.1, 0.1, 0, 0.72, 0, ROPE, 0.8)
	elseif s == "torch" then
		-- a wooden shaft, a leather grip with a pommel, an iron cup with prongs, an oiled cloth head and a flame
		cy("Main", 1.7, 0.26, 0, 0.85, 0, WOOD)
		cy("Pommel", 0.14, 0.34, 0, 0.07, 0, IRON)
		for k = 0, 3 do
			cy("Grip" .. k, 0.1, 0.32, 0, 0.3 + k * 0.14, 0, LEATHER, 0.9 + (k % 2) * 0.12)
		end
		cy("Cup", 0.22, 0.46, 0, 1.68, 0, IRON)
		cy("CupRim", 0.06, 0.54, 0, 1.8, 0, IRON, 1.25)
		for k = 0, 3 do
			local a = math.rad(45 + k * 90)
			bx("Prong" .. k, 0.07, 0.42, 0.07, math.sin(a) * 0.23, 1.98, math.cos(a) * 0.23, IRON, 1, nil, CF.Angles(math.cos(a) * 0.25, 0, -math.sin(a) * 0.25))
		end
		cy("Head", 0.42, 0.4, 0, 2.0, 0, { 72, 50, 34 })
		cy("Wrap", 0.07, 0.44, 0, 1.92, 0, CLOTH, 0.8)
		cy("Wrap2", 0.07, 0.44, 0, 2.1, 0, CLOTH, 0.7)
		ball("Flame", 0.55, 0, 2.38, 0, { 255, 140, 36 }, 1, "Neon")
		ball("FlameB", 0.42, 0.06, 2.62, 0.03, { 255, 186, 70 }, 1, "Neon")
		ball("Core", 0.28, 0, 2.48, 0, { 255, 226, 140 }, 1, "Neon")
		ball("Tip", 0.16, -0.03, 2.84, 0, { 255, 240, 190 }, 1, "Neon")
	elseif s == "roll" then
		cx("Main", 0.7, 0.75, 0, 0.38, 0, col)
		cx("Core", 0.72, 0.25, 0, 0.38, 0, { 200, 190, 170 })
		cx("Edge", 0.06, 0.77, 0.32, 0.38, 0, col, 0.9)
		bx("Tail", 0.5, 0.06, 0.5, 0.1, 0.03, -0.45, col, 0.97)
		bx("Cross", 0.12, 0.3, 0.06, -0.15, 0.4, -0.39, RED)
		bx("Cross2", 0.3, 0.12, 0.06, -0.15, 0.4, -0.39, RED)
	elseif s == "flask" then
		ball("Main", 0.85, 0, 0.45, 0, col)
		cy("Base", 0.1, 0.6, 0, 0.05, 0, col, 0.8)
		cy("Neck", 0.35, 0.24, 0, 0.98, 0, col, 0.85)
		cy("Lip", 0.08, 0.3, 0, 1.17, 0, col, 0.7)
		cy("Cork", 0.18, 0.22, 0, 1.28, 0, WOOD)
		bx("Label", 0.45, 0.3, 0.05, 0, 0.45, -0.42, CLOTH)
		bx("LabelMark", 0.18, 0.1, 0.06, 0, 0.45, -0.42, RED)
		ball("Shine", 0.2, -0.18, 0.62, -0.3, col, 1.5)
	elseif s == "spool" then
		cy("Main", 0.55, 0.6, 0, 0.35, 0, col)
		cy("Wind", 0.04, 0.62, 0, 0.45, 0, col, 1.15)
		cy("Top", 0.1, 0.8, 0, 0.67, 0, WOOD)
		cy("Bottom", 0.1, 0.8, 0, 0.05, 0, WOOD)
		bx("Needle", 0.04, 0.9, 0.04, 0.3, 0.95, -0.2, { 200, 200, 210 }, 1, nil, CF.Angles(0, 0, math.rad(-25)))
		bx("Thread", 0.4, 0.03, 0.03, 0.25, 0.5, -0.3, col, 1.1, nil, CF.Angles(0, 0, math.rad(-40)))
	elseif s == "lock" then
		bx("Main", 0.75, 0.65, 0.35, 0, 0.33, 0, col)
		cz("Round", 0.35, 0.75, 0, 0.38, 0, col, 0.95)
		for k, x in { -0.2, 0.2 } do
			cy("Leg" .. k, 0.35, 0.12, x, 0.82, 0, { 160, 160, 166 })
		end
		cx("Arc", 0.52, 0.12, 0, 1.02, 0, { 160, 160, 166 })
		bx("Plate", 0.3, 0.35, 0.06, 0, 0.35, -0.19, col, 1.2)
		bx("Hole", 0.08, 0.18, 0.07, 0, 0.33, -0.2, INK)
		bx("Rivet", 0.6, 0.06, 0.37, 0, 0.62, 0, col, 0.75)
	elseif s == "bell" then
		cy("Main", 0.6, 0.7, 0, 0.55, 0, col)
		cy("Flare", 0.2, 0.95, 0, 0.2, 0, col, 0.95)
		cy("Lip", 0.08, 1.02, 0, 0.05, 0, col, 0.8)
		ball("Crown", 0.7, 0, 0.82, 0, col, 1.05)
		cy("Band", 0.08, 0.74, 0, 0.62, 0, col, 1.3)
		bx("Loop", 0.12, 0.3, 0.3, 0, 1.22, 0, INK)
		ball("Clapper", 0.22, 0, 0.02 + 0.11, 0, INK)
		bx("Cord", 0.1, 0.25, 0.1, 0, 1.45, 0, RED)
	elseif s == "folded" then
		-- a folded cloth stack: three layers, a woven border and tassels
		bx("Main", 1.5, 0.22, 1.05, 0, 0.11, 0, col)
		bx("Layer2", 1.46, 0.2, 1.0, 0.02, 0.32, 0.01, col, 0.9)
		bx("Layer3", 1.42, 0.2, 0.98, -0.02, 0.52, 0, col, 1.05)
		bx("Border", 1.52, 0.06, 1.07, 0, 0.42, 0, GOLD)
		bx("Border2", 1.48, 0.06, 1.02, 0, 0.62, 0, GOLD)
		bx("Motif", 0.4, 0.03, 0.4, 0, 0.63, 0, RED, nil, nil, CF.Angles(0, math.rad(45), 0))
		for k, x in { -0.6, 0, 0.6 } do
			bx("Tassel" .. k, 0.08, 0.28, 0.08, x, 0.25, -0.56, GOLD, 0.9)
		end
	elseif s == "bigroll" then
		cx("Main", 2.4, 1.0, 0, 0.5, 0, col)
		cx("Fold", 0.06, 1.02, 0.6, 0.5, 0, col, 0.85)
		cx("Fold2", 0.06, 1.02, -0.2, 0.5, 0, col, 0.85)
		for k, x in { -0.85, 0.85 } do
			cx("Band" .. k, 0.16, 1.06, x, 0.5, 0, ROPE, 0.8)
		end
		cx("Pole", 2.9, 0.16, 0, 1.1, 0.15, WOOD)
		cx("Pole2", 2.9, 0.16, 0, 1.08, -0.15, WOOD, 0.9)
		cx("Stripe", 2.42, 1.02, 0, 0.5, 0, BLUE).Size = V3(0.12, 1.02, 1.02)
	elseif s == "firepot" then
		cy("Main", 0.6, 0.9, 0, 0.35, 0, col)
		cy("Belly", 0.3, 1.0, 0, 0.35, 0, col, 1.05)
		cy("Rim", 0.1, 0.8, 0, 0.68, 0, col, 0.8)
		cy("Foot", 0.08, 0.6, 0, 0.04, 0, col, 0.7)
		ball("Ember", 0.55, 0, 0.7, 0, { 255, 110, 40 }, 1, "Neon")
		ball("Ember2", 0.3, 0.12, 0.82, 0.05, { 255, 200, 90 }, 1, "Neon")
		cx("Handle", 1.05, 0.08, 0, 1.0, 0, INK)
		bx("HL", 0.06, 0.4, 0.06, -0.5, 0.82, 0, INK)
		bx("HR", 0.06, 0.4, 0.06, 0.5, 0.82, 0, INK)
	elseif s == "block" then
		-- a salt slab, chipped corners, tied with rope
		bx("Main", 1.4, 0.8, 1.0, 0, 0.4, 0, col)
		bx("Chip", 0.3, 0.2, 0.3, 0.62, 0.78, -0.42, col, 0.92, nil, CF.Angles(0, math.rad(30), math.rad(20)))
		bx("Top", 1.2, 0.08, 0.84, 0, 0.82, 0, col, 1.04)
		bx("Rope", 0.12, 0.84, 1.04, -0.35, 0.42, 0, ROPE)
		bx("Rope2", 0.12, 0.84, 1.04, 0.35, 0.42, 0, ROPE)
		bx("Knot", 0.22, 0.14, 0.2, 0, 0.88, 0, ROPE, 0.85)
		bx("Vein", 0.8, 0.04, 0.05, 0, 0.5, -0.5, { 210, 196, 180 })
	elseif s == "bolt" then
		cx("Main", 1.5, 0.75, 0, 0.38, 0, col)
		cx("Core", 1.7, 0.3, 0, 0.38, 0, WOOD)
		cx("Edge1", 0.06, 0.78, -0.72, 0.38, 0, GOLD)
		cx("Edge2", 0.06, 0.78, 0.72, 0.38, 0, GOLD)
		bx("Shine", 1.1, 0.06, 0.25, 0, 0.74, -0.08, col, 1.35)
		bx("Flap", 0.9, 0.04, 0.5, 0.1, 0.02, -0.4, col, 0.95)
		cx("Tie", 0.1, 0.8, 0.3, 0.38, 0, GOLD, 0.85)
	elseif s == "carpet" then
		-- a rolled rug: rolled body, a spiral end, patterned bands and fringe
		cx("Main", 2.0, 0.8, 0, 0.4, 0, col)
		cx("Spiral", 0.04, 0.55, 1.0, 0.4, 0, col, 0.7)
		cx("SpiralB", 0.04, 0.55, -1.0, 0.4, 0, col, 0.7)
		for k, x in { -0.55, 0, 0.55 } do
			cx("Band" .. k, 0.12, 0.83, x, 0.4, 0, if k == 2 then BLUE else GOLD)
		end
		bx("Fringe", 0.16, 0.5, 0.5, 1.08, 0.4, 0, CLOTH)
		bx("FringeB", 0.16, 0.5, 0.5, -1.08, 0.4, 0, CLOTH)
		cx("Tie", 0.08, 0.86, 0.8, 0.4, 0, ROPE)
		cx("Tie2", 0.08, 0.86, -0.8, 0.4, 0, ROPE)
	elseif s == "jar" then
		cy("Main", 0.9, 1.0, 0, 0.55, 0, col)
		ball("Belly", 1.1, 0, 0.6, 0, col, 0.97)
		cy("Foot", 0.12, 0.7, 0, 0.06, 0, col, 0.85)
		cy("Neck", 0.3, 0.5, 0, 1.2, 0, col, 0.88)
		cy("Lip", 0.1, 0.66, 0, 1.38, 0, col, 0.78)
		cy("Lid", 0.1, 0.56, 0, 1.47, 0, WOOD)
		cy("Band", 0.1, 1.1, 0, 0.82, 0, BLUE)
		cy("Band2", 0.06, 1.0, 0, 0.42, 0, BLUE, 1.2)
		for k, a in { 0, 180 } do
			local r = math.rad(a)
			bx("Ear" .. k, 0.12, 0.3, 0.12, math.cos(r) * 0.42, 1.18, math.sin(r) * 0.42, col, 0.85)
		end
	elseif s == "kettle" then
		-- a hammered copper pot: round body, lid with knob, curved spout, bail handle
		cy("Main", 0.7, 1.05, 0, 0.45, 0, col)
		ball("Belly", 1.15, 0, 0.5, 0, col, 1.05)
		cy("Base", 0.1, 0.8, 0, 0.05, 0, col, 0.8)
		cy("Shoulder", 0.12, 0.85, 0, 0.98, 0, col, 0.85)
		cy("Lid", 0.12, 0.62, 0, 1.07, 0, col, 0.95)
		ball("Knob", 0.2, 0, 1.18, 0, INK)
		bx("Spout", 0.16, 0.16, 0.5, 0, 0.75, -0.65, col, 0.9, nil, CF.Angles(math.rad(35), 0, 0))
		bx("SpoutTip", 0.14, 0.14, 0.18, 0, 0.94, -0.86, col, 0.8)
		cx("Bail", 1.2, 0.07, 0, 1.45, 0, INK)
		bx("BailL", 0.07, 0.5, 0.07, -0.58, 1.2, 0, INK)
		bx("BailR", 0.07, 0.5, 0.07, 0.58, 1.2, 0, INK)
		ball("Shine", 0.25, -0.3, 0.75, -0.4, col, 1.45)
	elseif s == "plate" then
		cy("Main", 0.1, 1.2, 0, 0.1, 0, col)
		cy("Rim", 0.08, 1.32, 0, 0.18, 0, col, 0.85)
		cy("Well", 0.04, 0.8, 0, 0.17, 0, col, 1.12)
		cy("Foot", 0.06, 0.7, 0, 0.03, 0, col, 0.8)
		cy("Motif", 0.02, 0.35, 0, 0.2, 0, GOLD)
		for k = 1, 6 do
			local r = math.rad(k * 60)
			ball("Bead" .. k, 0.1, math.cos(r) * 0.58, 0.22, math.sin(r) * 0.58, GOLD)
		end
	elseif s == "gem" then
		bx("Main", 0.6, 0.55, 0.55, 0, 0.32, 0, col, 1, nil, CF.Angles(0, math.rad(30), math.rad(12)))
		bx("Facet", 0.45, 0.4, 0.45, 0.15, 0.55, 0.05, col, 1.2, nil, CF.Angles(math.rad(20), math.rad(45), 0))
		bx("Facet2", 0.35, 0.3, 0.35, -0.2, 0.2, -0.15, col, 0.85, nil, CF.Angles(0, math.rad(15), math.rad(30)))
		ball("Fleck", 0.12, 0.12, 0.62, -0.15, { 240, 200, 80 }, 1, "Neon")
		ball("Fleck2", 0.08, -0.15, 0.4, -0.25, { 240, 200, 80 }, 1, "Neon")
	elseif s == "cup" then
		cy("Main", 0.6, 0.85, 0, 1.05, 0, col)
		ball("Bowl", 0.9, 0, 0.85, 0, col, 0.97)
		cy("Lip", 0.08, 0.92, 0, 1.36, 0, col, 1.12)
		cy("Stem", 0.4, 0.22, 0, 0.35, 0, col, 0.9)
		ball("Knot", 0.32, 0, 0.5, 0, col, 1.05)
		cy("Foot", 0.12, 0.75, 0, 0.06, 0, col, 0.85)
		for k, a in { 0, 120, 240 } do
			local r = math.rad(a + 90)
			bx("Gem" .. k, 0.16, 0.16, 0.08, math.cos(r) * 0.44, 1.05, -math.sin(r) * 0.44, if k == 2 then BLUE else RED, 1, "Neon", CF.Angles(0, r - math.rad(90), 0))
		end
	elseif s == "sword" then
		bx("Main", 0.22, 1.9, 0.08, 0, 1.55, 0, col)
		bx("Fuller", 0.06, 1.6, 0.09, 0, 1.45, 0, col, 0.8)
		bx("Point", 0.15, 0.25, 0.08, 0, 2.6, 0, col, 1.05, nil, CF.Angles(0, 0, math.rad(45)))
		bx("Guard", 0.85, 0.14, 0.2, 0, 0.58, 0, GOLD)
		ball("GuardL", 0.18, -0.45, 0.58, 0, GOLD, 0.9)
		ball("GuardR", 0.18, 0.45, 0.58, 0, GOLD, 0.9)
		cy("Grip", 0.4, 0.16, 0, 0.32, 0, LEATHER)
		cy("Wrap", 0.06, 0.18, 0, 0.32, 0, GOLD, 0.8)
		ball("Pommel", 0.24, 0, 0.1, 0, GOLD)
	elseif s == "club" then
		cy("Main", 1.1, 0.42, 0, 1.55, 0, col)
		ball("Head", 0.62, 0, 2.05, 0, col, 1.05)
		cy("Shaft", 1.1, 0.24, 0, 0.6, 0, col, 0.9)
		cy("Band", 0.1, 0.46, 0, 1.2, 0, LEATHER)
		cy("Grip", 0.45, 0.28, 0, 0.3, 0, LEATHER)
		for k = 1, 4 do
			local a = math.rad(k * 90)
			ball("Knot" .. k, 0.16, math.cos(a) * 0.26, 1.7, math.sin(a) * 0.26, col, 0.8)
		end
	elseif s == "scimitar" then
		bx("Main", 0.28, 1.0, 0.07, 0, 1.15, 0, col)
		bx("Curve", 0.26, 0.72, 0.07, 0.06, 1.99, 0, col, 1, nil, CF.Angles(0, 0, math.rad(-10)))
		bx("Bend", 0.22, 0.52, 0.07, 0.216, 2.57, 0, col, 1.04, nil, CF.Angles(0, 0, math.rad(-22)))
		bx("Tip", 0.15, 0.32, 0.07, 0.406, 2.91, 0, col, 1.08, nil, CF.Angles(0, 0, math.rad(-40)))
		bx("Fuller", 0.06, 0.9, 0.08, -0.04, 1.2, 0, col, 0.8)
		bx("Guard", 0.7, 0.12, 0.18, 0, 0.6, 0, GOLD)
		ball("GuardL", 0.16, -0.36, 0.6, 0, GOLD, 0.9)
		ball("GuardR", 0.16, 0.36, 0.6, 0, GOLD, 0.9)
		cy("Grip", 0.42, 0.16, 0, 0.34, 0, LEATHER)
		ball("Pommel", 0.22, 0, 0.1, 0, GOLD)
	elseif s == "pistol" then
		cz("Main", 1.2, 0.2, 0, 0.75, -0.25, IRON)
		cz("Muzzle", 0.12, 0.26, 0, 0.75, -0.84, IRON, 0.8)
		bx("Stock", 0.24, 0.24, 0.9, 0, 0.62, 0.2, col)
		bx("Butt", 0.26, 0.62, 0.3, 0, 0.3, 0.6, col, 1, nil, CF.Angles(math.rad(-18), 0, 0))
		ball("Cap", 0.3, 0, 0.06, 0.66, GOLD)
		bx("Lock", 0.08, 0.2, 0.3, 0.13, 0.78, 0.25, GOLD, 0.9)
		bx("Hammer", 0.06, 0.24, 0.08, 0.13, 0.95, 0.38, IRON, 1.2, nil, CF.Angles(math.rad(-25), 0, 0))
		bx("Trigger", 0.05, 0.16, 0.08, 0, 0.46, 0.25, IRON)
		bx("Band", 0.26, 0.26, 0.08, 0, 0.75, -0.45, GOLD)
	elseif s == "map" then
		-- an open sheet of map paper: a brown frame, the road across it and a red X
		bx("Main", 1.3, 0.06, 1.0, 0, 0.05, 0, col)
		bx("EdgeN", 1.3, 0.08, 0.08, 0, 0.06, -0.48, col, 0.72)
		bx("EdgeS", 1.3, 0.08, 0.08, 0, 0.06, 0.48, col, 0.72)
		bx("EdgeW", 0.08, 0.08, 1.0, -0.63, 0.06, 0, col, 0.72)
		bx("EdgeE", 0.08, 0.08, 1.0, 0.63, 0.06, 0, col, 0.72)
		bx("Road", 0.14, 0.07, 0.86, -0.1, 0.07, 0, { 151, 109, 77 })
		bx("Oasis", 0.22, 0.07, 0.22, 0.3, 0.07, -0.22, { 64, 88, 220 })
		bx("Grass", 0.32, 0.065, 0.32, 0.3, 0.068, -0.22, { 88, 150, 52 })
		bx("XA", 0.3, 0.08, 0.07, 0.25, 0.08, 0.2, RED, 1.15, nil, CF.Angles(0, math.rad(45), 0))
		bx("XB", 0.3, 0.08, 0.07, 0.25, 0.08, 0.2, RED, 1.15, nil, CF.Angles(0, math.rad(-45), 0))
	elseif s == "scroll" then
		cx("Main", 1.1, 0.34, 0, 0.18, 0, col)
		cx("Rod", 1.36, 0.12, 0, 0.18, 0, WOOD)
		ball("KnobL", 0.16, -0.7, 0.18, 0, WOOD, 0.8)
		ball("KnobR", 0.16, 0.7, 0.18, 0, WOOD, 0.8)
		cx("Ribbon", 0.1, 0.38, 0, 0.18, 0, RED)
		cz("Seal", 0.06, 0.26, 0, 0.18, -0.2, RED, 0.85)
		bx("Tail", 0.06, 0.25, 0.04, 0.05, 0.02 + 0.06, -0.19, RED, nil, nil, CF.Angles(0, 0, math.rad(15)))
		bx("Text", 0.7, 0.02, 0.1, 0, 0.35, -0.05, INK, 1.4)
	elseif s == "seal" then
		cy("Main", 0.3, 1.0, 0, 0.18, 0, col)
		cy("Rim", 0.06, 1.06, 0, 0.32, 0, col, 0.8)
		cy("Neck", 0.4, 0.4, 0, 0.55, 0, col, 0.9)
		ball("Knob", 0.5, 0, 0.88, 0, col, 1.05)
		cy("Face", 0.04, 0.7, 0, 0.02, 0, INK)
		bx("Mark", 0.5, 0.05, 0.12, 0, 0.35, -0.38, GOLD, 1.15)
		ball("Gem", 0.16, 0, 1.13, 0, RED, 1, "Neon")
	elseif s == "lamp" then
		-- v40 a brass desert lantern: a round foot, four posts round amber glass with the oil cup and a little flame
		-- inside, a stepped roof with a finial and a carrying ring (the hand holds the ring, the lantern hangs)
		local BRASS = { 190, 146, 62 }
		cy("Main", 0.16, 1.0, 0, 0.08, 0, col, 0.82)
		cy("FootRim", 0.08, 1.1, 0, 0.19, 0, BRASS, 0.9)
		for k = 0, 3 do
			local a = math.rad(k * 90 + 45)
			local x, z = math.sin(a) * 0.43, math.cos(a) * 0.43
			bx("Post" .. k, 0.1, 0.96, 0.1, x, 0.72, z, BRASS)
			ball("Stud" .. k, 0.13, x, 0.27, z, RED)
		end
		for k, z in { -0.43, 0.43 } do
			bx("PaneF" .. k, 0.76, 0.86, 0.05, 0, 0.72, z, { 255, 208, 128 }, 1, "Glass")
		end
		for k, x in { -0.43, 0.43 } do
			bx("PaneS" .. k, 0.05, 0.86, 0.76, x, 0.72, 0, { 255, 208, 128 }, 1, "Glass")
		end
		cy("OilCup", 0.22, 0.46, 0, 0.32, 0, BRASS, 0.8)
		cy("Oil", 0.04, 0.38, 0, 0.44, 0, { 70, 46, 24 })
		cy("Wick", 0.2, 0.05, 0, 0.54, 0, { 40, 30, 24 })
		ball("Flame", 0.3, 0, 0.8, 0, { 255, 170, 64 }, 1, "Neon")
		ball("FlameCore", 0.16, 0, 0.74, 0, { 255, 238, 176 }, 1, "Neon")
		bx("Plate", 1.12, 0.1, 1.12, 0, 1.2, 0, col, 0.78)
		bx("Roof1", 0.9, 0.14, 0.9, 0, 1.31, 0, col, 0.95)
		bx("Roof2", 0.62, 0.14, 0.62, 0, 1.45, 0, BRASS, 1.05)
		bx("Roof3", 0.34, 0.14, 0.34, 0, 1.59, 0, col, 1.1)
		ball("Cap", 0.22, 0, 1.74, 0, BRASS, 1.1)
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2
			bx("Ring" .. k, 0.23, 0.09, 0.09, math.cos(a) * 0.26, 1.98 + math.sin(a) * 0.26, 0, BRASS, 0.9, nil, CF.Angles(0, 0, a + math.pi / 2))
		end
	elseif s == "hourglass" then
		-- two turned wooden plates and three posts round a glass with sand running from the top bulb into the bottom
		cy("Main", 0.14, 1.0, 0, 0.07, 0, col)
		cy("Top", 0.14, 1.0, 0, 1.73, 0, col)
		cy("BaseRim", 0.06, 1.08, 0, 0.16, 0, col, 0.75)
		cy("TopRim", 0.06, 1.08, 0, 1.64, 0, col, 0.75)
		ball("Knob", 0.24, 0, 1.86, 0, col, 1.1)
		for k = 0, 2 do
			local a = math.rad(k * 120)
			local x, z = math.sin(a) * 0.4, math.cos(a) * 0.4
			cy("Post" .. k, 1.5, 0.1, x, 0.9, z, col, 0.9)
			ball("PostKnobA" .. k, 0.16, x, 0.42, z, col, 1.1)
			ball("PostKnobB" .. k, 0.16, x, 1.38, z, col, 1.1)
		end
		ball("BulbLow", 0.6, 0, 0.5, 0, { 200, 226, 232 }, 1, "Glass")
		ball("BulbHigh", 0.6, 0, 1.3, 0, { 200, 226, 232 }, 1, "Glass")
		cy("Neck", 0.22, 0.12, 0, 0.9, 0, { 200, 226, 232 }, 1, "Glass")
		cy("SandLow", 0.16, 0.42, 0, 0.3, 0, { 236, 196, 120 })
		cy("SandPile", 0.1, 0.22, 0, 0.42, 0, { 236, 196, 120 }, 1.05)
		cy("SandHigh", 0.12, 0.3, 0, 1.18, 0, { 236, 196, 120 })
		cy("Stream", 0.5, 0.03, 0, 0.72, 0, { 236, 196, 120 }, 1.1)
	elseif s == "goldskin" then
		-- the waterskin in gold leather: the same fat belly, gold bands with red and blue stones, a brass spout
		bx("Main", 1.15, 1.0, 0.8, 0, 0.85, 0, col)
		cz("Belly", 0.8, 1.2, 0, 0.6, 0, col, 0.95)
		cz("Shoulder", 0.78, 0.9, 0, 1.3, 0, col, 1.05)
		bx("Seam", 1.2, 0.09, 0.84, 0, 0.95, 0, { 168, 50, 42 })
		bx("Band", 1.22, 0.06, 0.86, 0, 0.5, 0, col, 0.75)
		for k, x in { -0.35, 0, 0.35 } do
			ball("Stone" .. k, 0.16, x, 0.95, -0.44, if k == 2 then BLUE else RED, 1, "Neon")
		end
		cy("Neck", 0.4, 0.42, 0, 1.85, 0, col, 0.85)
		cy("Collar", 0.1, 0.52, 0, 1.72, 0, { 190, 150, 70 }, 0.9)
		cy("Spout", 0.18, 0.3, 0, 2.12, 0, { 190, 150, 70 })
		cy("Cap", 0.1, 0.36, 0, 2.26, 0, { 190, 150, 70 }, 0.8)
		ball("CapGem", 0.14, 0, 2.36, 0, RED, 1, "Neon")
		bx("Strap", 0.14, 1.75, 0.12, 0.1, 1.05, -0.42, RED, 0.9, nil, CF.Angles(0, 0, math.rad(32)))
		bx("Shine", 0.5, 0.1, 0.05, -0.25, 1.15, -0.42, col, 1.4)
	elseif s == "goggles" then
		-- desert goggles: two brass cups with dark lenses on a leather strap, a riveted bridge
		bx("Main", 1.3, 0.12, 0.5, 0, 0.06, 0.15, col)
		for k, x in { -0.34, 0.34 } do
			cy("Cup" .. k, 0.34, 0.56, x, 0.17, -0.12, { 190, 150, 70 })
			cy("Rim" .. k, 0.08, 0.64, x, 0.36, -0.12, { 190, 150, 70 }, 0.8)
			cy("Lens" .. k, 0.04, 0.46, x, 0.39, -0.12, { 40, 70, 78 }, 1, "Glass")
			ball("Glint" .. k, 0.1, x - 0.1, 0.42, -0.24, { 230, 250, 255 }, 1, "Neon")
		end
		bx("Bridge", 0.2, 0.1, 0.12, 0, 0.3, -0.12, { 190, 150, 70 }, 0.75)
		for k, x in { -0.66, 0.66 } do
			bx("StrapEnd" .. k, 0.2, 0.1, 0.6, x, 0.06, 0.35, col, 0.85)
			ball("Rivet" .. k, 0.1, x, 0.13, 0.12, { 190, 150, 70 })
		end
		bx("Buckle", 0.3, 0.12, 0.12, 0, 0.08, 0.62, { 190, 150, 70 })
	elseif s == "whip" then
		-- a coiled camel whip on the ground: a wrapped handle with a brass knob, the plaited thong in two loops, the tail
		cx("Main", 1.1, 0.2, -0.2, 0.12, 0.62, col, 0.9)
		for k = 0, 3 do
			cx("Wrap" .. k, 0.08, 0.23, -0.6 + k * 0.22, 0.12, 0.62, { 168, 50, 42 })
		end
		ball("Knob", 0.26, -0.8, 0.12, 0.62, { 190, 150, 70 })
		cx("Ferrule", 0.12, 0.24, 0.38, 0.12, 0.62, { 190, 150, 70 })
		for loop = 1, 2 do
			local r0 = if loop == 1 then 0.62 else 0.42
			for k = 0, 11 do
				local a = k / 12 * math.pi * 2
				bx("Coil" .. loop .. "_" .. k, 0.36, 0.1, 0.12, math.cos(a) * r0 + 0.1, 0.05 + loop * 0.08, math.sin(a) * r0 - 0.05, col, 0.95 + (k % 2) * 0.1, nil, CF.Angles(0, -a + math.rad(90), 0))
			end
		end
		bx("Tail", 0.06, 0.04, 0.7, 0.75, 0.05, -0.6, { 214, 196, 150 }, 1, nil, CF.Angles(0, math.rad(30), 0))
	elseif s == "whiphand" then
		-- the whip in the hand: only the handle (the client draws the lash)
		cy("Main", 1.1, 0.2, 0, 0.55, 0, col, 0.9)
		for k = 0, 3 do
			cy("Wrap" .. k, 0.08, 0.23, 0, 0.18 + k * 0.22, 0, { 168, 50, 42 })
		end
		ball("Knob", 0.26, 0, 0.0 + 0.1, 0, { 190, 150, 70 })
		cy("Ferrule", 0.12, 0.24, 0, 1.12, 0, { 190, 150, 70 })
		ball("Tip", 0.12, 0, 1.2, 0, col, 0.8)
	elseif s == "darbuka" then
		-- a goblet drum: goat-skin head on a brass rim, the round bowl with mother-of-pearl inlay bands, the narrow
		-- waist and the flared foot
		cy("Main", 0.5, 1.06, 0, 1.12, 0, col)
		cy("Head", 0.06, 1.0, 0, 1.4, 0, { 240, 226, 196 })
		cy("Rim", 0.1, 1.12, 0, 1.36, 0, { 190, 150, 70 })
		ball("Bowl", 1.1, 0, 0.98, 0, col, 1.02)
		cy("InlayA", 0.08, 1.12, 0, 1.18, 0, { 236, 230, 214 })
		cy("InlayB", 0.08, 1.1, 0, 0.88, 0, { 236, 230, 214 })
		for k = 0, 7 do
			local a = math.rad(k * 45)
			bx("Pearl" .. k, 0.14, 0.14, 0.05, math.sin(a) * 0.56, 1.03, math.cos(a) * 0.56, if k % 2 == 0 then { 40, 150, 140 } else { 236, 230, 214 }, 1, nil, CF.Angles(0, a, math.rad(45)))
		end
		cy("Waist", 0.4, 0.42, 0, 0.42, 0, col, 0.9)
		cy("WaistBand", 0.06, 0.46, 0, 0.5, 0, { 190, 150, 70 })
		cy("Foot", 0.18, 0.7, 0, 0.09, 0, col, 0.85)
		cy("FootRim", 0.05, 0.76, 0, 0.2, 0, { 236, 230, 214 })
	elseif s == "binoculars" then
		-- two leather barrels with brass rims, glass lenses in front, eyepieces behind, a bridge with a focus wheel
		cz("Main", 1.0, 0.5, -0.3, 0.3, 0, col)
		cz("Barrel2", 1.0, 0.5, 0.3, 0.3, 0, col)
		for k, x in { -0.3, 0.3 } do
			cz("Rim" .. k, 0.14, 0.58, x, 0.3, -0.5, GOLD)
			cz("Lens" .. k, 0.04, 0.42, x, 0.3, -0.58, { 150, 196, 220 }, 1, "Glass")
			cz("Eye" .. k, 0.22, 0.4, x, 0.3, 0.58, IRON)
			cz("EyeRim" .. k, 0.06, 0.44, x, 0.3, 0.42, GOLD, 0.85)
			bx("Grip" .. k, 0.06, 0.3, 0.5, x + (if x < 0 then -0.23 else 0.23), 0.3, 0, col, 0.75)
		end
		bx("Bridge", 0.36, 0.14, 0.46, 0, 0.42, 0.12, GOLD)
		cx("Wheel", 0.2, 0.26, 0, 0.56, 0.12, GOLD, 0.8)
		bx("Strap", 1.1, 0.05, 0.08, 0, 0.08, 0.46, LEATHER)
		bx("Shine", 0.06, 0.05, 0.6, -0.42, 0.5, -0.05, col, 1.6)
	elseif s == "painting" then
		-- a gilded frame round a little desert scene (sky, dunes, sun, a camel), propped on a back leg
		bx("Main", 1.78, 1.44, 0.1, 0, 0.88, 0, { 136, 182, 220 })
		bx("Sky2", 1.78, 0.5, 0.04, 0, 1.36, -0.06, { 170, 204, 230 })
		cz("Sun", 0.04, 0.36, -0.48, 1.22, -0.09, { 250, 214, 110 })
		bx("Dune", 1.78, 0.5, 0.04, 0, 0.41, -0.07, { 222, 170, 96 })
		bx("Dune2", 1.1, 0.34, 0.04, 0.32, 0.6, -0.075, { 196, 140, 74 }, nil, nil, CF.Angles(0, 0, math.rad(8)))
		bx("CamelBody", 0.3, 0.12, 0.02, 0.22, 0.8, -0.1, INK)
		bx("CamelHump", 0.13, 0.08, 0.02, 0.2, 0.89, -0.1, INK)
		bx("CamelNeck", 0.05, 0.18, 0.02, 0.39, 0.88, -0.1, INK, nil, nil, CF.Angles(0, 0, math.rad(-20)))
		bx("CamelHead", 0.11, 0.05, 0.02, 0.45, 0.96, -0.1, INK)
		bx("CamelLegA", 0.03, 0.14, 0.02, 0.12, 0.68, -0.1, INK)
		bx("CamelLegB", 0.03, 0.14, 0.02, 0.32, 0.68, -0.1, INK)
		bx("FrameTop", 2.1, 0.17, 0.2, 0, 1.68, 0, col)
		bx("FrameBottom", 2.1, 0.17, 0.2, 0, 0.085, 0, col)
		bx("FrameLeft", 0.17, 1.76, 0.2, -0.97, 0.88, 0, col, 0.92)
		bx("FrameRight", 0.17, 1.76, 0.2, 0.97, 0.88, 0, col, 0.92)
		bx("Inner", 1.82, 0.05, 0.14, 0, 1.58, -0.02, col, 0.7)
		for k, at in { { -0.97, 1.68 }, { 0.97, 1.68 }, { -0.97, 0.085 }, { 0.97, 0.085 } } do
			ball("Stud" .. k, 0.24, at[1], at[2], -0.04, col, 1.2)
		end
		bx("Back", 1.8, 1.46, 0.03, 0, 0.88, 0.065, WOOD, 0.9)
		bx("Leg", 0.12, 1.3, 0.1, 0, 0.62, 0.3, WOOD, nil, nil, CF.Angles(math.rad(-22), 0, 0))
	elseif s == "tap" then
		-- a brass spigot: an iron spike to push into the cactus, a fat body with bands, a T handle and a spout
		cz("Main", 0.7, 0.36, 0, 0.3, 0, col)
		cz("Collar", 0.1, 0.46, 0, 0.3, -0.36, col, 0.8)
		cz("Band", 0.06, 0.42, 0, 0.3, 0.2, col, 1.2)
		cz("Spike", 0.4, 0.16, 0, 0.3, -0.6, IRON)
		cz("Tip", 0.2, 0.09, 0, 0.3, -0.88, IRON, 1.25)
		cy("Stem", 0.3, 0.12, 0, 0.56, 0.02, col, 0.9)
		cx("Handle", 0.6, 0.1, 0, 0.72, 0.02, col)
		ball("KnobA", 0.18, -0.3, 0.72, 0.02, RED)
		ball("KnobB", 0.18, 0.3, 0.72, 0.02, RED)
		bx("Spout", 0.14, 0.14, 0.32, 0, 0.3, 0.46, col, 0.9)
		cy("Lip", 0.22, 0.16, 0, 0.2, 0.6, col, 0.85)
		ball("Drop", 0.12, 0, 0.06, 0.6, { 120, 190, 230 }, 1, "Glass")
		bx("Shine", 0.4, 0.04, 0.05, 0, 0.47, -0.04, col, 1.5)
	else
		bx("Main", 1, 1, 1, 0, 0.5, 0, col)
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
		p.Shape = if shape == "Cylinder" then R.Enum.PartType.Cylinder elseif shape == "Ball" then R.Enum.PartType.Ball else R.Enum.PartType.Block
		p.Size = size
		p.CFrame = cf
		p.Color = c3(col, k)
		p.Material = if material == "Neon" then R.Enum.Material.Neon elseif material == "Glass" then R.Enum.Material.Glass else R.Enum.Material.SmoothPlastic
		if material == "Glass" then
			p.Transparency = 0.45
		end
		p.CastShadow = name == "Main"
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
	local look = it
	if it and opts.hand and it.shape == "whip" then
		look = table.clone(it)
		look.shape = "whiphand"
	end
	shapes(add, look or { shape = "", color = { 200, 0, 200 } })
	if it and it.shape == "torch" and not opts.icon then
		local flame = model:FindFirstChild("Flame")
		if flame then
			local light = R.Instance.new("PointLight")
			light.Color = rgb(255, 170, 80)
			light.Range = 18
			light.Brightness = 1.6
			light.Shadows = true
			light.Name = "FlameLight"
			light.Parent = flame
			flicker(light)
			local fire = R.Instance.new("Fire")
			fire.Size = 2
			fire.Heat = 6
			fire.Color = rgb(255, 140, 40)
			fire.SecondaryColor = rgb(120, 40, 20)
			fire.Parent = flame
			local crackle = R.Instance.new("Sound")
			crackle.Name = "Crackle"
			crackle.SoundId = "rbxassetid://9120193895"
			crackle.Looped = true
			crackle.Volume = 0.3
			crackle.RollOffMinDistance = 4
			crackle.RollOffMaxDistance = 36
			crackle.Playing = true
			crackle.Parent = flame
		end
	end
	if it and it.shape == "lamp" and not opts.icon then
		local flame = model:FindFirstChild("Flame")
		if flame then
			local light = R.Instance.new("PointLight")
			light.Name = "FlameLight"
			light.Color = rgb(255, 186, 100)
			light.Range = 24
			light.Brightness = 1.6
			light.Shadows = true
			light.Parent = flame
			flicker(light)
			if script then
				local embers = R.Instance.new("ParticleEmitter")
				embers.Name = "Embers"
				embers.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				embers.Color = R.ColorSequence.new(rgb(255, 190, 90))
				embers.LightEmission = 1
				embers.Size = R.NumberSequence.new({ R.NumberSequenceKeypoint.new(0, 0.12), R.NumberSequenceKeypoint.new(1, 0) })
				embers.Transparency = R.NumberSequence.new({ R.NumberSequenceKeypoint.new(0, 0.2), R.NumberSequenceKeypoint.new(1, 1) })
				embers.Lifetime = R.NumberRange.new(0.6, 1.1)
				embers.Speed = R.NumberRange.new(0.6, 1.4)
				embers.SpreadAngle = R.Vector2.new(25, 25)
				embers.Rate = 5
				embers.Parent = flame
			end
		end
	end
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
