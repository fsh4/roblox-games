-- D3 Region 1, Oasis Shore: the site kit. Every site is a model whose origin is its ground centre (an invisible
-- "Origin" part, the model's PrimaryPart) with its front (-Z) turned to the road by the journey plan. The terrain under
-- a site is flattened to y = 0, so floors sit at 0. Roadside and far props sit on the dune surface.
local R = require("../lib/rbx")
local Kit = require("../lib/Kit")
local P = require("../lib/Pal")
local Rng = require("../lib/Rng")
local J = require("./Props")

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
	k:merge(J.house(12, 10, 9, 51, { awning = P.madder.m, pots = true }), -28, 0, 2, 90)
	k:merge(J.house(10, 10, 8, 52, { awning = P.teal.m }), 28, 0, 4, -90)
	k:merge(J.house(14, 11, 10, 53, { pots = true }), -16, 0, 26, 180)
	k:merge(J.house(10, 9, 9, 54), 14, 0, 27, 180)
	k:merge(J.tower(15), 30, 0, 24)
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
	local houses = { { -34, -18, 90 }, { -38, 6, 90 }, { -30, 30, 135 }, { -6, 40, 180 }, { 18, 38, 180 }, { 38, 20, -90 }, { 36, -8, -90 }, { 28, -32, -45 } }
	for i, h in houses do
		local w, d, hh = 10 + (i % 3) * 2, 9 + (i % 2) * 2, 7 + (i % 3) * 2
		if i % 3 == 0 then
			k:merge(J.wall(w, hh * 0.55, i), h[1], 0, h[2], h[3])
			k:merge(J.wall(d, hh * 0.35, i + 9), h[1] + 3, 0, h[2] + 3, h[3] + 90)
		else
			k:merge(J.house(w, d, hh, 60 + i, { awning = if i == 2 then P.madder.m elseif i == 5 then P.teal.m else nil, pots = i % 2 == 0 }), h[1], 0, h[2], h[3])
		end
	end
	k:merge(J.tower(22), -16, 0, 52)
	k:merge(J.gate("ABANDONED VILLAGE", 16), 0, 0, -50, 180)
	for _ = 1, 14 do
		local a = rng:range(0, math.pi * 2)
		local d = rng:range(48, 66)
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

-- caravanserai facade across the road with the gate in the middle; the building goes +Z (behind the facade).
-- At the start the caravan leaves through it (D1); at the end it arrives at another one.
local function serai(name, text, depth)
	local k = Kit.prop(name)
	k:merge(J.gate(text, 22), 0, 0, 0)
	for _, sx in { -1, 1 } do
		k:block(P.adobe.m, 44, 13, 5, sx * 37, 6.5, 0)
		k:block(P.adobe.l, 46, 0.8, 6, sx * 37, 13.4, 0)
		for i = 0, 6 do
			k:block(P.adobe.m, 2.4, 1.6, 2.4, sx * (17 + i * 6.4), 14.6, -1.2)
		end
		for i = 0, 2 do
			k:block(P.ink, 1.6, 2.6, 0.3, sx * (24 + i * 12), 8.5, -2.6, 0, { smooth = true })
		end
		k:octo(P.adobe.md, 19, 9, sx * 60, 0, 0)
		k:octo(P.adobe.l, 1, 10, sx * 60, 19, 0)
		k:octo(P.teal.m, 0.6, 9.2, sx * 60, 12, 0)
		k:block(P.adobe.m, 5, 13, depth, sx * 60, 6.5, depth / 2)
		k:merge(C.lampPost(9), sx * 16, 0, -8)
		k:merge(J.palm(16, sx > 0 and 3 or 4), sx * 28, 0, -10)
		k:merge(J.palm(13, sx > 0 and 5 or 6), sx * 34, 0, -7)
	end
	k:block(P.adobe.m, 124, 13, 5, 0, 6.5, depth)
	k:block(P.stone.ml, 30, 0.3, 30, 0, 0.15, -12, 0, { smooth = true })
	k:merge(C.crate(1), 10, 0.3, -18)
	k:merge(C.crate(2), 11.5, 0.3, -15.5, 25)
	k:merge(C.sack(P.saffron.m), -10, 0.3, -17)
	k:merge(C.sack(P.cream), -11.6, 0.3, -15.4)
	k:merge(C.pot(P.adobe.m, P.teal.m, 0.9), -14, 0.3, -20)
	return k
end

function B.HanGate()
	return serai("HanGate", "THE HAN", 60)
end

function B.Caravanserai()
	local k = serai("Caravanserai", "CARAVANSERAI", 60)
	k:merge(J.signpost("REGION 2 SOON", 9), -14, 0, -24, 0)
	k:anchor("RegionEnd", 0, 0.5, -14, 0, { RegionEnd = true })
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

local STRATA = { P.stone.d, P.adobe.m, P.stone.md, P.adobe.ml, P.stone.m, P.sand.d }

local function mesa(v)
	local k = Kit.prop("Mesa")
	local rng = Rng.new(600 + v * 17)
	local w, d = rng:range(56, 86), rng:range(40, 60)
	local layers = rng:int(4, 6)
	local y = -4
	for i = 1, layers do
		local h = rng:range(6, 11)
		local t = 1 - (i - 1) * 0.07
		for j = 1, 3 do
			local ox, oz = rng:range(-6, 6), rng:range(-5, 5)
			local sw, sd = w * t * rng:range(0.55, 0.8), d * t * rng:range(0.6, 0.9)
			k:chamfer(STRATA[(i + v) % #STRATA + 1], sw, h, sd, ox + (j - 2) * w * 0.18, y, oz, if i == layers then 1.2 else 0.6, rng:range(-8, 8), if i == layers then P.stone.l else nil)
		end
		y += h
	end
	for _ = 1, 6 do
		local a = rng:range(0, math.pi * 2)
		k:chamfer(P.stone.md, rng:range(4, 8), rng:range(3, 6), rng:range(4, 7), math.cos(a) * w * 0.45, -1, math.sin(a) * d * 0.5, 0.6, rng:range(0, 90))
	end
	for _, s in { 0, 90, 180, 270 } do
		local f = CFrame.Angles(0, rad(s), 0)
		local reach = if s % 180 == 0 then d / 2 else w / 2
		local len = if s % 180 == 0 then w * 0.8 else d * 0.8
		k:raw("Wedge", Vector3.new(len, 9, 14), f * CFrame.new(0, 0.5, -reach - 4) * CFrame.Angles(0, rad(180), 0), P.sand.md)
	end
	return k
end

local function spire(v)
	local k = Kit.prop("Spire")
	local rng = Rng.new(700 + v * 13)
	local y = -3
	local w = rng:range(12, 16)
	for i = 1, rng:int(5, 7) do
		local h = rng:range(5, 9)
		k:chamfer(STRATA[(i + v) % #STRATA + 1], w, h, w * rng:range(0.75, 1), rng:range(-1.5, 1.5), y, rng:range(-1.5, 1.5), 0.6, rng:range(0, 90))
		y += h
		w *= rng:range(0.8, 0.95)
	end
	k:chamfer(P.stone.l, w * 1.3, 2.4, w * 1.2, 0, y, 0, 0.6, 20)
	for _ = 1, 4 do
		local a = rng:range(0, math.pi * 2)
		k:chamfer(P.stone.md, rng:range(3, 6), rng:range(2, 4), rng:range(3, 5), math.cos(a) * 10, -1, math.sin(a) * 10, 0.5, rng:range(0, 90))
	end
	return k
end

local function palmOasis(v)
	local k = Kit.prop("PalmOasis")
	local rng = Rng.new(800 + v)
	k:merge(J.pond(9 + v * 3, 6 + v * 2, 30 + v), 0, 0, 0)
	for _ = 1, 6 + v * 2 do
		local a = rng:range(0, math.pi * 2)
		local d = rng:range(14, 26)
		k:merge(J.palm(rng:range(12, 19), rng:int(1, 999)), math.cos(a) * d, 0, math.sin(a) * d)
	end
	for _ = 1, 4 do
		local a = rng:range(0, math.pi * 2)
		k:merge(J.bush(rng:int(1, 999), 1.2), math.cos(a) * 18, 0, math.sin(a) * 18)
	end
	return k
end

local function ruin(v)
	local k = Kit.prop("Ruin")
	local rng = Rng.new(900 + v)
	k:merge(J.wall(22, 5, 1), 0, 0, 8)
	k:merge(J.wall(14, 3.2, 2), -11, 0, 0, 90)
	k:merge(J.wall(9, 2.2, 3), 9, 0, -4, 90)
	for _, s in { -1, 1 } do
		k:block(P.adobe.m, 3, 10, 3, s * 5, 5, -10)
	end
	if v == 1 then
		k:block(P.adobe.ml, 13, 2.4, 3.2, 0, 11.2, -10)
	else
		k:block(P.adobe.ml, 6, 2.4, 3.2, -3.5, 11.2, -10, 0, { roll = -8 })
	end
	for _ = 1, 6 do
		k:chamfer(P.adobe.md, rng:range(1.5, 3), rng:range(0.8, 1.6), rng:range(1.5, 3), rng:range(-12, 12), 0, rng:range(-14, 12), 0.3, rng:range(0, 90))
	end
	k:merge(J.palm(14, 900 + v), 12, 0, 10)
	k:anchor("Loot", 0, 0.5, 2, 0, { Tier = 1 })
	return k
end

local function rockGroup(v)
	local k = Kit.prop("RockGroup")
	local rng = Rng.new(1000 + v)
	for i = 1, 3 + v do
		local a = rng:range(0, math.pi * 2)
		local d = if i == 1 then 0 else rng:range(6, 14)
		k:merge(J.rock(rng:int(1, 999), rng:range(1.8, 3.4) * (if i == 1 then 1.4 else 1)), math.cos(a) * d, -0.5, math.sin(a) * d)
	end
	return k
end

-- random roadside buildings (Dusty Trip style loot places) -------------------------------------------------

local function houseSite(v)
	local k = Kit.prop("House")
	local rng = Rng.new(1100 + v)
	local w, d, h = 10 + v * 2, 9 + (v % 2) * 2, 8 + v
	k:merge(J.house(w, d, h, 1100 + v, { awning = if v == 1 then P.madder.m elseif v == 3 then P.teal.m else nil, pots = true }), 0, 0, 2)
	if v >= 2 then
		k:merge(J.wall(w + 8, 2.2, v), 0, 0, d / 2 + 6)
		k:merge(J.wall(d + 6, 2.2, v + 3), -(w / 2 + 4), 0, 4, 90)
	end
	if v == 3 then
		k:merge(J.house(8, 8, 7, 1200, {}), w / 2 + 6, 0, 5, -90)
	end
	k:merge(J.palm(rng:range(12, 16), rng:int(1, 999)), w / 2 + 3, 0, -d / 2 - 2)
	k:merge(C.crate(v), -w / 2 + 1.5, 0, -d / 2 - 3)
	k:merge(C.sack(if v == 2 then P.cream else P.saffron.m), -w / 2 + 3.5, 0, -d / 2 - 2.6)
	k:anchor("Loot", 0, 0.5, 2, 0, { Tier = 1 })
	return k
end

-- nomad tent: dark striped wool roof on poles, a rug, a fire and pots
local function tent(v)
	local k = Kit.prop("Tent")
	local W, D, H = 12 + v * 2, 9, 5.5
	local cloth = if v == 1 then { P.ink, P.madder.d } else { P.wood.d, P.saffron.d }
	local n = 6
	for i = 0, n - 1 do
		local x = -W / 2 + W / n * (i + 0.5)
		for _, sz in { -1, 1 } do
			k:raw("Wedge", Vector3.new(W / n + 0.02, 2.4, D / 2), CFrame.new(x, H - 1.2, sz * D / 4) * CFrame.Angles(0, if sz > 0 then rad(180) else 0, 0), cloth[i % 2 + 1])
		end
	end
	k:block(cloth[1], W, 3.3, 0.3, 0, 1.65 + 0.6, D / 2, 0, { smooth = true })
	for _, sx in { -1, 0, 1 } do
		k:cylV(P.wood.m, H + 0.4, 0.4, sx * (W / 2 - 0.4), 0, 0)
		for _, sz in { -1, 1 } do
			k:cylV(P.wood.d, H - 2.4, 0.35, sx * (W / 2 - 0.4), 0, sz * (D / 2 - 0.3))
		end
	end
	k:merge(C.carpet(P.madder.m, P.saffron.m, P.cobalt.m, W - 3, D - 3), 0, 0.05, 0)
	k:merge(C.cushion(P.madder.m, P.saffron.l), -2, 0.3, 2)
	k:merge(C.pot(P.adobe.m, P.teal.m, 0.8), W / 2 - 1.5, 0, 2.5)
	campfire(k, 0, -D / 2 - 5)
	k:merge(C.sack(P.cream), W / 2 + 1.5, 0, -2)
	k:anchor("Loot", 0, 0.5, 1, 0, { Tier = 1 })
	return k
end

-- small mud shed / storeroom with a lean-to
local function shed(v)
	local k = Kit.prop("Shed")
	k:merge(J.house(8, 7, 6 + v, 1300 + v, { wall = if v == 1 then P.adobe.ml else P.stone.ml }), 0, 0, 1)
	k:block(P.wood.l, 8, 0.3, 4, 0, 5.4, -4.5, 0, { pitch = 12, smooth = true })
	for _, s in { -1, 1 } do
		k:cylV(P.wood.d, 5.4, 0.4, s * 3.6, 0, -6.2)
	end
	k:merge(C.barrel(), -2.5, 0, -5)
	k:merge(C.crate(20 + v), 2.2, 0, -5, 15)
	k:anchor("Loot", 0, 0.5, -4, 0, { Tier = 1 })
	return k
end

-- a part dune: three overlapping sand ridges, gentle windward side (-X) and a steep slip face (+X), long along Z
local function dune(v)
	local k = Kit.prop("Dune")
	local rng = Rng.new(1400 + v * 31)
	local cols = { P.sand.m, P.sand.ml, P.sand.md }
	for i = 1, 3 do
		local L = rng:range(50, 110) * (1 - (i - 1) * 0.22)
		local H = rng:range(8, 18) * (1 - (i - 1) * 0.25)
		local ox, oz = (i - 1) * rng:range(-6, 6), (i - 1) * rng:range(-L * 0.35, L * 0.35)
		local wind, slip = H * 3.2, H * 1.5
		local col = cols[(i + v) % 3 + 1]
		k:raw("Wedge", Vector3.new(L, H, wind), CFrame.new(ox - wind / 2, H / 2, oz) * CFrame.Angles(0, rad(90), 0), col)
		k:raw("Wedge", Vector3.new(L, H, slip), CFrame.new(ox + slip / 2, H / 2, oz) * CFrame.Angles(0, rad(-90), 0), col)
		for _, e in { -1, 1 } do
			local cap = math.min(L * 0.25, 18)
			k:raw("Wedge", Vector3.new(wind + slip - 1, H * 0.9, cap), CFrame.new(ox + (slip - wind) / 2, H * 0.45, oz + e * (L / 2 + cap / 2 - 0.5)) * CFrame.Angles(0, if e > 0 then rad(180) else 0, 0), col)
		end
	end
	return k
end

local VARIANT = { House = houseSite, Tent = tent, Shed = shed, Dune = dune, Bush = bush, Rock = rock, PalmPair = palmPair, Bones = bones, Cairn = cairn, Shrub = shrub, Wreck = wreck, Mesa = mesa, Spire = spire, PalmOasis = palmOasis, Ruin = ruin, RockGroup = rockGroup }
local VARIANTS = { House = 3, Tent = 2, Shed = 2, Dune = 4, Bush = 3, Rock = 3, PalmPair = 3, Bones = 2, Cairn = 2, Shrub = 3, Wreck = 2, Mesa = 4, Spire = 3, PalmOasis = 2, Ruin = 2, RockGroup = 3 }
local NO_COLLIDE = { Bush = true, Shrub = true, PalmPair = true, Bones = true }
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
	for _, kind in { "Well", "DateGarden", "Market", "WaterMill", "ShepherdHut", "OasisVillage", "HanGate", "Caravanserai" } do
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
