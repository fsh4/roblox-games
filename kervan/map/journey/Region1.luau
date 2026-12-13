-- D3 Region 1, Oasis Shore: the site kit. Every site is a model whose origin is its ground centre (an invisible
-- "Origin" part, the model's PrimaryPart) with its front (-Z) turned to the road by the journey plan. The terrain under
-- a site is flattened to y = 0, so floors sit at 0. Roadside and far props sit on the dune surface.
local R = require("../lib/rbx")
local Kit = require("../lib/Kit")
local P = require("../lib/Pal")
local Rng = require("../lib/Rng")
local J = require("./Props")
local Bd = require("./Build")

local C, S = J.C, J.S
local Instance, Vector3, CFrame = R.Instance, R.Vector3, R.CFrame
local rad = math.rad

local Region = {}
local B = {}

local function campfire(k, x, z)
	for i = 0, 6 do
		local a = rad(i * 360 / 7)
		k:chamfer(i % 2 == 0 and P.stone.m or P.stone.d, 1.1, 0.7, 0.9, x + math.cos(a) * 1.6, 0, z + math.sin(a) * 1.6, 0.25, -i * 51)
	end
	for i = 0, 2 do
		k:cylX(P.wood.d, 2.6, 0.45, x, 0.35 + i * 0.1, z, i * 60)
	end
	k:neon(P.flame, 0.9, 1.3, 0.9, x, 1.1, z, 20, { nc = true })
	k:neon(P.flameHot, 0.5, 0.8, 0.5, x, 1.0, z, 60, { nc = true })
end

local function trough(k, x, z, yaw)
	k:block(P.stone.m, 6, 1.4, 2, x, 0.7, z, yaw)
	k:block(P.water, 5.2, 0.2, 1.3, x, 1.32, z, yaw, { smooth = true, name = "Water" })
end

-- stops ----------------------------------------------------------------------------------------------

function B.Well()
	local k = Kit.prop("Well")
	k:block(P.stone.ml, 26, 0.3, 26, 0, 0.15, 0, 0, { smooth = true })
	k:merge(J.well(), 0, 0.3, 2)
	trough(k, -7, -3, 90)
	k:merge(J.wall(14, 2.2, 6), 0, 0, 11)
	k:merge(J.wall(10, 2.0, 7), 11, 0, 4, 90)
	k:merge(J.palm(15, 61), 9, 0, 9)
	k:merge(J.palm(12, 62), -9, 0, 10)
	k:merge(J.palm(13, 63), -11, 0, 6)
	k:merge(C.pot(P.adobe.m, P.teal.m, 0.9), 5, 0.3, -6)
	k:merge(C.pot(P.adobe.l, P.madder.m, 0.7), 6.2, 0.3, -4.6)
	k:merge(C.sack(P.saffron.m), -4, 0.3, 8)
	k:anchor("Loot", 6, 0.5, -5, 0, { Tier = 1 })
	k:anchor("RestPoint", 0, 0.5, -12, 0, {})
	return k
end

function B.DateGarden()
	local k = Kit.prop("DateGarden")
	local W, D = 54, 44
	k:merge(J.wall(W / 2 - 5, 2.4, 1), -W / 4 - 2.5, 0, -D / 2)
	k:merge(J.wall(W / 2 - 5, 2.4, 2), W / 4 + 2.5, 0, -D / 2)
	k:merge(J.wall(W, 2.4, 3), 0, 0, D / 2)
	k:merge(J.wall(D, 2.4, 4), -W / 2, 0, 0, 90)
	k:merge(J.wall(D, 2.4, 5), W / 2, 0, 0, 90)
	local rng = Rng.new(77)
	for ix = 0, 3 do
		for iz = 0, 2 do
			if not (ix == 1 and iz == 1) then
				k:merge(J.palm(rng:range(13, 18), rng:int(1, 999)), -18 + ix * 12 + rng:range(-2, 2), 0, -8 + iz * 12 + rng:range(-2, 2))
			end
		end
	end
	k:merge(J.pond(5, 4, 3), -6, 0, 4)
	k:merge(J.hut(9), 18, 0, 14, 180)
	k:merge(C.crate(3), 6, 0, -14)
	k:merge(C.sack(P.madder.m), 8, 0, -13)
	k:merge(J.canal(20, 2.4), -W / 2 + 6, 0, 8)
	k:anchor("Loot", 7, 0.5, -12, 0, { Tier = 1 })
	k:anchor("RestPoint", 0, 0.5, -D / 2 - 6, 0, {})
	return k
end

function B.Market()
	local k = Kit.prop("Market")
	k:block(P.stone.ml, 46, 0.3, 40, 0, 0.15, 0, 0, { name = "MarketSquare" })
	local stalls = {
		{ "Dates", P.madder.m, P.saffron.l, "spice", "DATES" },
		{ "Water", P.cobalt.m, P.cream, "pots", "WATER" },
		{ "Cloth", P.teal.m, P.saffron.m, "cloth", "CLOTH" },
	}
	for i, s in stalls do
		k:merge(S.stall(s[1], s[2], s[3], s[4], s[5]), (i - 2) * 14, 0.3, 10)
	end
	k:merge(J.well(), 0, 0.3, -6, 45)
	k:merge(J.house(12, 10, 9, 51, { awning = P.madder.m, pots = true }), -36, 0, 2, 90)
	k:merge(J.house(10, 10, 8, 52, { awning = P.teal.m, inside = false }), 35, 0, 4, -90)
	k:merge(J.house(14, 11, 10, 53, { pots = true }), -17, 0, 34, 180)
	k:merge(J.house(10, 9, 9, 54, { inside = false }), 15, 0, 34, 180)
	k:merge(J.tower(18), 38, 0, 32)
	k:merge(C.lampPost(9), -18, 0.3, -16)
	k:merge(C.lampPost(9), 18, 0.3, -16)
	k:merge(J.palm(15, 55), -30, 0, -14)
	k:merge(J.palm(13, 56), 31, 0, -12)
	k:anchor("Loot", -6, 0.5, 4, 0, { Tier = 1 })
	k:anchor("RestPoint", 0, 0.5, -22, 0, {})
	return k
end

function B.WaterMill()
	local k = Kit.prop("WaterMill")
	k:merge(J.mill(), 4, 0, 4, 0)
	k:merge(J.pond(10, 7, 9), 15, 0, 28)
	k:merge(J.field(18, 24, P.saffron.m, 3), -18, 0, 10)
	k:merge(J.field(18, 22, nil, 4), -18, 0, -16)
	k:merge(J.scarecrow(3), -18, 0, -2)
	k:merge(J.palm(16, 91), 24, 0, -14)
	k:merge(J.palm(13, 92), 26, 0, -8)
	k:merge(J.palm(14, 93), -4, 0, 24)
	k:merge(C.sack(P.cream), -4, 0, -10)
	k:merge(C.sack(P.saffron.l), -5.4, 0, -8.6)
	k:anchor("Loot", -4, 0.5, -12, 0, { Tier = 1 })
	k:anchor("RestPoint", 0, 0.5, -24, 0, {})
	return k
end

function B.ShepherdHut()
	local k = Kit.prop("ShepherdHut")
	k:merge(J.hut(71), 8, 0, 6, 0)
	k:merge(J.pen(22, 16), -10, 0, 6)
	for i = 1, 5 do
		k:merge(J.sheep(70 + i), -10 + (i - 3) * 3.6, 0, 6 + (i % 2) * 3)
	end
	campfire(k, 6, -8)
	k:merge(J.rock(77, 2.4), 18, 0, 16)
	k:merge(J.rock(78, 1.8), 21, 0, 10)
	k:merge(J.rock(79, 1.4), -22, 0, -10)
	k:merge(J.palm(12, 74), 18, 0, -4)
	k:anchor("Loot", 12, 0.5, -6, 0, { Tier = 1 })
	k:anchor("RestPoint", 0, 0.5, -20, 0, {})
	return k
end

-- big place (D4 200-400): an abandoned oasis village round a pool, with a dovecote landmark
function B.OasisVillage()
	local k = Kit.prop("OasisVillage")
	k:merge(J.pond(18, 13, 21), 0, 0, 6)
	local rng = Rng.new(2024)
	local houses = { { -48, -26, 90 }, { -52, 8, 90 }, { -42, 42, 135 }, { -8, 56, 180 }, { 26, 54, 180 }, { 54, 26, -90 }, { 50, -12, -90 }, { 40, -44, -45 } }
	for i, h in houses do
		local w, d, hh = 10 + (i % 3) * 2, 9 + (i % 2) * 2, 7 + (i % 3) * 2
		if i % 3 == 0 then
			k:merge(J.wall(w, hh * 0.55, i), h[1], 0, h[2], h[3])
			k:merge(J.wall(d, hh * 0.35, i + 9), h[1] + 3, 0, h[2] + 3, h[3] + 90)
		else
			k:merge(J.house(w, d, hh, 60 + i, { awning = if i == 2 then P.madder.m elseif i == 5 then P.teal.m else nil, pots = i % 2 == 0, inside = i == 1 }), h[1], 0, h[2], h[3])
		end
	end
	k:merge(J.tower(24), -22, 0, 72)
	k:merge(J.gate("ABANDONED VILLAGE", 16), 0, 0, -66, 180)
	for _ = 1, 14 do
		local a = rng:range(0, math.pi * 2)
		local d = rng:range(70, 86)
		k:merge(J.palm(rng:range(12, 18), rng:int(1, 999)), math.cos(a) * d, 0, math.sin(a) * d + 6)
	end
	for _ = 1, 5 do
		k:merge(J.palm(rng:range(12, 16), rng:int(1, 999)), rng:range(-20, 20), 0, 22 + rng:range(-3, 3))
	end
	campfire(k, 10, -20)
	k:merge(C.crate(5), -8, 0, -24)
	k:merge(C.crate(6), -10, 0, -22, 30)
	k:merge(C.barrel(), 14, 0, -26)
	k:anchor("Loot", -8, 0.5, -26, 0, { Tier = 2 })
	k:anchor("Loot", 30, 0.5, 2, 0, { Tier = 2 })
	k:anchor("Loot", -26, 0.5, 30, 0, { Tier = 2 })
	return k
end

-- the fixed backbone ---------------------------------------------------------------------------------

-- the end of Region 1 (D8): a walled caravanserai built from the player-scale kit. The open gate faces the road
-- (-Z after the plan turns it back toward the riders); rooms line the courtyard, a well in the middle.
function B.Caravanserai()
	local k = Kit.prop("Caravanserai")
	local W, D, H, T = 72, 64, 14, 2
	local gate = 12
	Bd.face(k, CFrame.new(0, 0, -D / 2), W, H, T, { { x = 0, w = gate, y0 = 0, y1 = 11 } }, P.adobe.m)
	Bd.face(k, CFrame.new(0, 0, D / 2) * CFrame.Angles(0, rad(180), 0), W, H, T, {}, P.adobe.m)
	for _, sx in { -1, 1 } do
		Bd.face(k, CFrame.new(sx * W / 2, 0, 0) * CFrame.Angles(0, rad(-90 * sx), 0), D - T, H, T, {}, P.adobe.m)
	end
	-- crenellations and a painted band all round
	for _, sz in { -1, 1 } do
		for i = 0, 11 do
			k:block(P.adobe.ml, 2.4, 1.6, T + 0.4, -W / 2 + 3 + i * (W - 6) / 11, H + 0.8, sz * D / 2)
		end
		k:block(P.teal.m, W + 0.4, 0.6, 0.3, 0, H - 2, sz * (D / 2 + T / 2 + 0.1), 0, { smooth = true })
	end
	for _, sx in { -1, 1 } do
		for i = 0, 9 do
			k:block(P.adobe.ml, T + 0.4, 1.6, 2.4, sx * W / 2, H + 0.8, -D / 2 + 3 + i * (D - 6) / 9)
		end
		-- corner towers
		for _, sz in { -1, 1 } do
			k:octo(P.adobe.md, H + 5, 9, sx * W / 2, 0, sz * D / 2)
			k:octo(P.adobe.l, 1, 10, sx * W / 2, H + 5, sz * D / 2)
			k:octo(P.teal.m, 0.6, 9.2, sx * W / 2, H, sz * D / 2)
		end
	end
	-- the portal: a tall frame round the gate, a sign and lanterns
	for _, sx in { -1, 1 } do
		k:block(P.adobe.l, 4, H + 6, T + 2, sx * (gate / 2 + 2), (H + 6) / 2, -D / 2 - 0.6)
		k:merge(C.lantern(1, 1), sx * (gate / 2 + 2), 8, -D / 2 - 2.4)
	end
	k:block(P.adobe.l, gate + 8, 4, T + 2, 0, H + 4, -D / 2 - 0.6)
	k:block(P.cobalt.m, gate, 0.8, 0.3, 0, 11.4, -D / 2 - T / 2 - 0.2, 0, { smooth = true })
	-- rooms along the back and the sides of the courtyard
	for i = -1, 1 do
		k:merge(J.house(10, 8, 8, 300 + i, { pots = i == 0, inside = i == 0 }), i * 21, 0, D / 2 - 9, 180)
	end
	k:merge(J.well(), 0, 0, 2)
	k:merge(J.palm(17, 31), -14, 0, -4)
	k:merge(J.palm(15, 32), 15, 0, -6)
	k:merge(C.crate(1), 20, 0, -20)
	k:merge(C.crate(2), 21.5, 0, -17.5, 25)
	k:merge(C.sack(P.saffron.m), -20, 0, -19)
	k:merge(J.signpost("REGION 2 SOON", 9), -10, 0, -24, 0)
	k:anchor("RegionEnd", 0, 0.5, -14, 0, { RegionEnd = true })
	return k
end

-- where the ride starts (D1): a small caravan camp behind the waiting camels, the road leaving it. Front -Z = travel.
function B.StartCamp()
	local k = Kit.prop("StartCamp")
	k:merge(Bd.tent(1, 2201), -16, 0, 8, 0)
	k:merge(Bd.tent(2, 2202), 17, 0, 10, 0)
	campfire(k, 0, 4)
	for i = 0, 2 do
		k:merge(C.cushion(P.madder.m, P.saffron.l), math.cos(i * 2.1) * 4, 0, 4 + math.sin(i * 2.1) * 4)
	end
	-- hitching rail and supplies
	k:block(P.wood.m, 10, 0.5, 0.5, -16, 3.2, -6)
	for _, x in { -20.5, -11.5 } do
		k:cylV(P.wood.d, 3.6, 0.6, x, 0, -6)
	end
	k:merge(C.crate(41), 9, 0, -3)
	k:merge(C.crate(42), 10.6, 0, -0.6, 25)
	k:merge(C.sack(P.saffron.m), 7.4, 0, -0.5)
	k:merge(C.barrel(), 12.4, 0, -4)
	k:merge(J.palm(16, 43), -28, 0, -2)
	k:merge(J.palm(13, 44), 29, 0, -1)
	k:merge(J.signpost("OASIS SHORE  20 KM", 12), 10, 0, -10, 0)
	return k
end

-- roadside (D4 10-40) ----------------------------------------------------------------------------------

local function bush(v)
	return J.bush(100 + v, 0.9 + v * 0.2)
end
local function rock(v)
	return J.rock(200 + v, 0.8 + v * 0.35)
end

local function palmPair(v)
	local k = Kit.prop("PalmPair")
	local rng = Rng.new(300 + v)
	k:merge(J.palm(rng:range(12, 17), rng:int(1, 999)), 0, 0, 0)
	k:merge(J.palm(rng:range(9, 13), rng:int(1, 999)), rng:range(2.5, 4), 0, rng:range(-2, 2))
	if v ~= 2 then
		k:merge(J.bush(rng:int(1, 999), 0.8), -2.5, 0, 1.5)
	end
	return k
end

local function bones(v)
	local k = Kit.prop("Bones")
	local bone = P.cream
	k:block(bone, 0.6, 0.6, 7, 0, 0.3, 0, v * 25, { smooth = true })
	for i = 0, 5 do
		local z = -2.6 + i * 1.0
		for _, s in { -1, 1 } do
			k:block(bone, 0.35, 2.2 - math.abs(i - 2.5) * 0.3, 0.35, s * 1.0, 1.0, z, v * 25, { roll = s * 30, smooth = true })
		end
	end
	k:block(bone, 1.2, 0.9, 2.2, 0.6, 0.45, -4.6, v * 25 + 15, { smooth = true })
	k:block(P.ink, 0.3, 0.3, 0.3, 1.1, 0.7, -4.2, v * 25 + 15, { smooth = true })
	return k
end

local function cairn(v)
	local k = Kit.prop("Cairn")
	local rng = Rng.new(400 + v)
	local y = 0
	for i = 1, 4 + v do
		local w = 2.6 - i * 0.32
		local h = rng:range(0.7, 1.0)
		k:chamfer(i % 2 == 0 and P.stone.m or P.stone.ml, w, h, w * 0.9, rng:range(-0.2, 0.2), y, rng:range(-0.2, 0.2), 0.2, rng:range(0, 90))
		y += h - 0.05
	end
	if v == 2 then
		k:block(P.madder.m, 0.2, 1.8, 1.2, 0.2, y + 0.6, 0, 0, { smooth = true })
		k:block(P.wood.d, 0.25, 2.6, 0.25, 0, y + 0.9, 0)
	end
	return k
end

local function shrub(v)
	local k = Kit.prop("Shrub")
	local rng = Rng.new(500 + v)
	for i = 1, 7 + v * 2 do
		local h = rng:range(1.2, 2.6)
		k:block(i % 2 == 0 and P.wood.m or P.camel.d, 0.22, h, 0.22, rng:range(-0.4, 0.4), h / 2, rng:range(-0.4, 0.4), rng:range(0, 180), { roll = rng:range(-35, 35), pitch = rng:range(-35, 35), smooth = true })
	end
	k:ball(P.palm.d, 1.4 + v * 0.3, 0, 0.5, 0)
	return k
end

local function wreck(v)
	local k = Kit.prop("Wreck")
	k:block(P.wood.m, 4, 0.4, 7, 0, 0.9, 0, 0, { roll = 9 })
	for _, s in { -1, 1 } do
		k:block(P.wood.d, 0.3, 1.0, 7, s * 2, 1.4, 0, 0, { roll = 9 })
	end
	k:raw("Cylinder", Vector3.new(0.5, 3.4, 3.4), CFrame.new(-2.4, 1.2, 1.8) * CFrame.Angles(0, 0, rad(12)), P.wood.d)
	k:raw("Cylinder", Vector3.new(0.5, 3.4, 3.4), CFrame.new(3.4, 0.2, -1.5) * CFrame.Angles(0, rad(30), rad(80)), P.wood.d)
	k:merge(C.crate(10 + v), 0.6, 1.1, 1.6, 15)
	k:merge(C.sack(if v == 1 then P.saffron.m else P.cream), -3.6, 0, -2.4)
	if v == 2 then
		k:merge(C.barrel(), 3, 0, 2.8)
	end
	k:anchor("Loot", 0, 1.5, -4.5, 0, { Tier = 1 })
	return k
end

-- far landmarks (J1: few but big) --------------------------------------------------------------------





local function ruin(v)
	return Bd.ruin(v)
end



-- random roadside buildings (Dusty Trip style loot places) -------------------------------------------------

local function houseSite(v)
	return Bd.house(v, 1500 + v)
end


-- nomad tent: dark striped wool roof on poles, a rug, a fire and pots
local function tent(v)
	return Bd.tent(v)
end


-- small mud shed / storeroom with a lean-to
local function shed(v)
	return Bd.shed(v)
end


-- a part dune: three overlapping sand ridges, gentle windward side (-X) and a steep slip face (+X), long along Z

-- backdrop palm grove: a few palms, bushes and a low wall, fills the middle distance (replaces the old dunes / mesas)
local function grove(v)
	local k = Kit.prop("Grove")
	local rng = Rng.new(2300 + v)
	for _ = 1, 5 + v * 2 do
		local a = rng:range(0, math.pi * 2)
		local d = rng:range(2, 16)
		k:merge(J.palm(rng:range(13, 20), rng:int(1, 999)), math.cos(a) * d, 0, math.sin(a) * d)
	end
	for _ = 1, 5 do
		local a = rng:range(0, math.pi * 2)
		k:merge(J.bush(rng:int(1, 999), 1.4), math.cos(a) * 15, 0, math.sin(a) * 15)
	end
	if v ~= 2 then
		k:merge(J.wall(16, 2.4, v), 0, 0, 18)
	end
	return k
end

local VARIANT = { House = houseSite, Tent = tent, Shed = shed, Bush = bush, Rock = rock, PalmPair = palmPair, Bones = bones, Cairn = cairn, Shrub = shrub, Wreck = wreck, Ruin = ruin, Grove = grove }
local VARIANTS = { House = 3, Tent = 2, Shed = 2, Bush = 3, Rock = 3, PalmPair = 3, Bones = 2, Cairn = 2, Shrub = 3, Wreck = 2, Ruin = 2, Grove = 3 }
local NO_COLLIDE = { Bush = true, Shrub = true, PalmPair = true, Bones = true }
-- camels walk through these whole (small roadside clutter) and through any low, small part of the others
local CAMEL_PASS = { Rock = true, Cairn = true, Wreck = true }
local PASS = "CamelPass"
local SIGNS = { Well = "OLD WELL", DateGarden = "DATE GARDEN", Market = "VILLAGE MARKET", WaterMill = "WATER MILL", ShepherdHut = "SHEPHERD'S HUT", OasisVillage = "ABANDONED VILLAGE" }

local function finish(model, kind, variant)
	local origin = Instance.new("Part")
	origin.Name = "Origin"
	origin.Anchored = true
	origin.CanCollide = false
	origin.CanQuery = false
	origin.CanTouch = false
	origin.Transparency = 1
	origin.Size = Vector3.new(1, 1, 1)
	origin.CFrame = CFrame.new()
	origin.Parent = model
	model.PrimaryPart = origin
	model:SetAttribute("Kind", kind)
	model:SetAttribute("Variant", variant or 1)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local top = d.CFrame.Position.Y + d.Size.Y / 2
			local foot = math.max(d.Size.X, d.Size.Z)
			if CAMEL_PASS[kind] or (top < 3.2 and foot < 8 and d.Name ~= "Origin") then
				d.CollisionGroup = PASS
			end
		end
	end
	if NO_COLLIDE[kind] then
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
			end
		end
	end
	return model
end

function Region.props()
	local list = {}
	for _, kind in { "Well", "DateGarden", "Market", "WaterMill", "ShepherdHut", "OasisVillage", "StartCamp", "Caravanserai" } do
		table.insert(list, { name = kind, kind = kind, k = B[kind]() })
	end
	for kind, n in VARIANTS do
		for v = 1, n do
			table.insert(list, { name = kind .. "_" .. v, kind = kind, v = v, k = VARIANT[kind](v) })
		end
	end
	for kind, text in SIGNS do
		local k = Kit.prop("Signpost")
		k:merge(J.signpost(text, math.min(11, #text * 0.7 + 2)), 0, 0, 0, 180)
		table.insert(list, { name = "Signpost_" .. kind, kind = "Signpost", k = k })
	end
	table.insert(list, { name = "Milestone", kind = "Milestone", k = J.milestone() })
	table.sort(list, function(a, b)
		return a.name < b.name
	end)
	return list
end

function Region.build(parent)
	local folder = Instance.new("Folder")
	folder.Name = "Region1"
	folder:SetAttribute("Title", "Oasis Shore")
	local stats = {}
	for _, e in Region.props() do
		local m = Kit.build(e.k, folder, nil, nil, e.name)
		finish(m, e.kind, e.v)
		table.insert(stats, { id = e.name, parts = #e.k.parts })
	end
	folder.Parent = parent
	return folder, stats
end

Region.VARIANTS = VARIANTS
Region.SIGNS = SIGNS
return Region
