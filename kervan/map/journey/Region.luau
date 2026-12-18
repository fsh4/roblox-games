-- Journey v5 site kit, "The Sand Road" (after the owner's concept map): START CAMP -> WELL OASIS -> MARKET OASIS ->
-- MILL OASIS -> the BLUE DOME CITY at the end. Sparse desert between them: adobe houses and ruins with a glowing
-- chest inside (Dead Rails style loot), wrecked carts, cacti, skulls, dry bushes, low stepped stud dunes far out.
-- Every site is a model whose origin is its ground centre (an invisible "Origin" part, the PrimaryPart), front (-Z)
-- turned to the road by the plan. Anchors: "Loot" (a thing lies here), "Chest" (a chest stands here, opened with a
-- hold), "RegionEnd" (the arrival). Built with the LihFolk numbers: storey 11, door 4.4 x 8, hero >= 1.5x anything.
local R = require("../lib/rbx")
local Kit = require("../lib/Kit")
local P = require("../lib/Pal")
local Rng = require("../lib/Rng")
local J = require("./Props")
local Bd = require("./Build")
local O = require("./Oasis")

local C, S = J.C, J.S
local Instance, Vector3, CFrame = R.Instance, R.Vector3, R.CFrame
local rad, sin, cos = math.rad, math.sin, math.cos

local Region = {}
local B = {}

Region.TITLE = "The Sand Road"

-- small shared pieces ------------------------------------------------------------------------------------------

local function campfire(k, x, z, pot)
	for i = 0, 6 do
		local a = rad(i * 360 / 7)
		k:chamfer(i % 2 == 0 and P.stone.m or P.stone.d, 1.1, 0.7, 0.9, x + cos(a) * 1.6, 0, z + sin(a) * 1.6, 0.25, -i * 51)
	end
	for i = 0, 2 do
		k:cylX(P.wood.d, 2.6, 0.45, x, 0.35 + i * 0.1, z, i * 60)
	end
	k:neon(P.flame, 0.9, 1.3, 0.9, x, 1.1, z, 20, { nc = true })
	k:neon(P.flameHot, 0.5, 0.8, 0.5, x, 1.0, z, 60, { nc = true })
	if pot then
		-- a tripod over the fire with a hanging pot
		for i = 0, 2 do
			local a = rad(i * 120)
			k:block(P.wood.d, 0.3, 5.2, 0.3, x + cos(a) * 1.4, 2.4, z + sin(a) * 1.4, -i * 120, { pitch = 16 })
		end
		k:block(P.ink, 0.15, 1.2, 0.15, x, 3.6, z)
		k:cylV(P.ink, 1.1, 1.7, x, 2.1, z)
		k:cylV(P.bronze, 0.2, 1.8, x, 3.05, z)
	end
end

local function trough(k, x, z, yaw)
	k:block(P.stone.m, 6, 1.4, 2, x, 0.7, z, yaw)
	k:block(P.water, 5.2, 0.2, 1.3, x, 1.32, z, yaw, { smooth = true, name = "Water" })
end

-- a market stall: counter, four corner poles, a striped cloth roof (two colours), goods on the counter.
-- Front -Z. Loot on the counter.
local STALL_MESH = { spice = "Stall_Spice", pots = "Stall_Pots", cloth = "Stall_Cloth", fruit = "Stall_Fruit" }

-- a market stall: a brick mesh (tools/models/oasis_props.py) on a "MeshProp" anchor, with invisible colliders for
-- the counter and the four posts. Front -Z. Loot on the counter.
local function stall(k, x, z, yaw, _colA, _colB, goods, loot)
	local f = CFrame.new(x, 0, z) * CFrame.Angles(0, rad(yaw or 0), 0)
	local s = Kit.prop("Stall")
	s:anchor("MeshProp", 0, 0, 0, 0, { Prop = STALL_MESH[goods] or "Stall_Spice" })
	s:block(P.wood.m, 9.2, 3.3, 2.4, 0, 1.65, -2, 0, { tr = 1, name = "Collider" })
	s:block(P.wood.m, 9.2, 5, 1.6, 0, 2.5, 2, 0, { tr = 1, name = "Collider" })
	for _, sx in { -1, 1 } do
		for _, sz in { -2.9, 2.9 } do
			s:block(P.wood.d, 0.9, 8, 0.9, sx * 4.6, 4, sz, 0, { tr = 1, name = "Collider" })
		end
	end
	if loot then
		s:anchor("Loot", 0, 3.5, -2, 0, { Tier = 1 })
	end
	for _, p in s.parts do
		local q = table.clone(p)
		q.cf = f * p.cf
		table.insert(k.parts, q)
	end
	for _, a in s.anchors do
		table.insert(k.anchors, { name = a.name, cf = f * a.cf, attrs = a.attrs })
	end
end

-- a striped round tent like the concept's start camp: eight wall panels in two colours, a stepped cone roof,
-- a flag on top, the front panel open as the door
local function roundTent(k, x, z, colA, colB, dia, seed)
	dia = dia or 16
	local h = 6
	local r = dia / 2
	local side = dia * 0.4142
	for i = 0, 7 do
		local a = i * 45
		local px, pz = x - sin(rad(a)) * (r - 0.3), z - cos(rad(a)) * (r - 0.3)
		if i ~= 0 then
			k:block(i % 2 == 0 and colA or colB, side + 0.1, h, 0.5, px, h / 2, pz, a, { smooth = true })
		else
			for _, s in { -1, 1 } do
				k:block(colB, 1, h, 0.5, px + s * (side / 2 - 0.5) * cos(rad(a)), h / 2, pz, a + s * 20, { smooth = true })
			end
		end
	end
	local layers = 5
	for l = 0, layers - 1 do
		local w = dia + 0.6 - l * (dia / layers)
		k:octo(l % 2 == 0 and colA or colB, 1.3, w, x, h + l * 1.25, z)
	end
	k:cylV(P.wood.d, 3, 0.35, x, h + layers * 1.25, z)
	k:block(colA, 0.1, 1.1, 1.8, x, h + layers * 1.25 + 2.4, z + 0.9, 0, { smooth = true })
	k:block(P.madder.m, dia - 3, 0.1, dia - 3, x, 0.05, z, 0, { smooth = true })
	k:merge(C.cushion(P.saffron.m, P.cream), x - 2, 0.1, z + 2)
	k:merge(C.cushion(P.cobalt.m, P.cream), x + 2, 0.1, z + 2.6)
end

-- the glowing loot chest of the houses: only its anchor (the server places the chest itself)
local function chest(k, x, y, z, yaw)
	k:anchor("Chest", x, y, z, yaw or 0, {})
end

-- the camp's gallows-like signpost: a tall post with an arm, a lantern and a board
local function campSign(k, x, z, text)
	k:chamfer(P.stone.m, 2, 0.8, 2, x, 0, z, 0.3)
	k:block(P.wood.d, 0.8, 9, 0.8, x, 5.2, z)
	k:block(P.wood.d, 4, 0.6, 0.6, x + 1.8, 9.2, z)
	k:block(P.wood.d, 0.4, 2.6, 0.4, x + 1.2, 8.1, z, 0, { roll = 45 })
	k:merge(C.lantern(1, 1), x + 3.4, 7.4, z)
	S.signBoard(k, text, x, 6.2, z - 0.5, math.min(12, #text * 0.7 + 2), 0)
end

-- stops ------------------------------------------------------------------------------------------------------

-- a house that faces (tx, tz), with a chest inside when asked; returns its door point (in front of it)
local function placeHouse(k, v, seed, x, z, tx, tz, withChest, o)
	o = o or {}
	local h = Bd.house(v, seed, { w = o.w or 18, d = o.d or 16 })
	if withChest then
		chest(h, 0, 0.7, 3, 180)
	end
	local yaw = O.face(x, z, tx, tz)
	k:merge(h, x, 0, z, yaw)
	local d = (o.d or 16) / 2 + 5
	return { x - sin(rad(yaw)) * d, z - cos(rad(yaw)) * d }
end

-- the big well: a brick mesh (sandstone ring, zellige band, winch, tiled roof) on a "MeshProp" anchor; the ring
-- and the posts collide through invisible parts
local function bigWell(k, x, z)
	k:anchor("MeshProp", x, 0, z, 0, { Prop = "Well" })
	k:cylV(P.stone.m, 6.3, 12, x, 0, z, { tr = 1, name = "Collider" })
	k:cylV(P.stone.m, 1, 15, x, 0, z, { tr = 1, name = "Collider" })
	for _, s in { -1, 1 } do
		k:block(P.wood.d, 1.3, 9, 1.3, x + s * 5.2, 10.5, z, 0, { tr = 1, name = "Collider" })
	end
end

-- where the ride starts: three striped round tents round a fire on trodden sand, camel rails, supplies, palms.
-- Front -Z = the direction of travel: the camels wait beside the road ahead, so the camp keeps z > -24.
function B.StartCamp()
	local k = Kit.prop("StartCamp")
	O.blob(k, O.WET, 0, 16, 54, 38, O.H.wet, 4100)
	O.blob(k, O.DRY, -48, 26, 14, 10, O.H.dry, 4101)
	O.blob(k, O.DRY, 50, 30, 12, 9, O.H.dry, 4102)
	roundTent(k, -34, 14, P.madder.m, P.cream, 18, 1)
	roundTent(k, 34, 18, P.cobalt.m, P.cream, 16, 2)
	roundTent(k, 0, 50, P.saffron.m, P.cream, 20, 3)
	campfire(k, 0, 6, true)
	for i = 0, 4 do
		local a = rad(i * 72 + 36)
		k:cylX(P.wood.m, 3.4, 1, cos(a) * 5.4, 0.5, 6 + sin(a) * 5.4, i * 72 + 126)
	end
	k:block(P.madder.m, 12, 0.14, 8, 0, 0.2, 6, 0, { smooth = true })
	k:block(P.saffron.m, 8, 0.16, 5, 0, 0.21, 6, 0, { smooth = true })
	O.path(k, { { 0, -22 }, { 0, -4 } }, 5)
	O.path(k, { { -6, 8 }, { -25, 12 } }, 4)
	O.path(k, { { 6, 9 }, { 26, 15 } }, 4)
	O.path(k, { { 0, 15 }, { 0, 40 } }, 4)
	for _, sx in { -1, 1 } do
		local x = sx * 42
		k:block(P.wood.m, 12, 0.5, 0.5, x, 3.2, -14)
		for _, dx in { -5.5, 5.5 } do
			k:cylV(P.wood.d, 3.6, 0.6, x + dx, 0, -14)
		end
		k:block(P.stone.m, 6, 1.4, 2, x, 0.7, -10)
		k:block(P.water, 5.2, 0.2, 1.3, x, 1.32, -10, 0, { smooth = true, name = "Water" })
	end
	-- supplies: crates, barrels, sacks by the tents
	for i, p in { { 12, -4 }, { 14, -1.4 }, { -12, -3 } } do
		k:merge(C.crate(40 + i), p[1], 0, p[2], i * 20)
	end
	k:merge(C.crate(44), 13, 2, -2.6, 10)
	k:merge(C.sack(P.saffron.m), 10, 0, -1)
	k:merge(C.sack(P.cream), -14.4, 0, -1.4)
	k:merge(C.barrel(), 16.6, 0, -5)
	k:merge(C.barrel(), -10, 0, -6)
	O.lamp(k, -8, -10, C)
	O.lamp(k, 8, -12, C)
	O.grove(k, -66, 2, 3, 7, 4110)
	O.grove(k, 68, 6, 3, 7, 4111)
	O.grove(k, -34, 62, 2, 5, 4112)
	k:merge(J.bush(45, 1.4), 26, 0, 46)
	k:merge(J.bush(46, 1.2), -56, 0, 40)
	campSign(k, 7, -18, "THE SAND ROAD  20 KM")
	return k
end

-- WELL OASIS: a wide green oasis round a paved square with a big roofed well; five adobe houses stand apart
-- round it with paths to their doors, a spring pond with reeds, palm groves, two stalls by the way in.
function B.WellOasis()
	local k = Kit.prop("WellOasis")
	-- the village stands on sand: green only round the spring pond
	O.waterGarden(k, 46, 30, 18, 12, 3130)
	-- the round well square in the middle, paths out to every door like spokes
	k:cylV(P.stone.m, O.H.plaza, 34, 0, 0, 0)
	k:cylV(P.stone.l, O.H.plaza + 0.02, 26, 0, 0, 0)
	bigWell(k, 0, 0)
	trough(k, -10, -13, 0)
	trough(k, 10, -13, 0)
	O.path(k, { { 0, -92 }, { 0, -17 } }, 8)
	-- stalls in two rows along the way in, lamps between them
	local stalls = { { -12, -34, P.saffron.m, "fruit" }, { 12, -40, P.teal.m, "pots" }, { -12, -56, P.cobalt.m, "cloth" }, { 12, -62, P.madder.m, "spice" } }
	for i, st in stalls do
		O.yard(k, st[1] + (st[1] < 0 and -2 or 2), st[2], 8, 6, 3150 + i)
		stall(k, st[1], st[2], O.face(st[1], st[2], 0, st[2]), st[3], P.cream, st[4], i % 2 == 1)
	end
	for _, z in { -26, -72 } do
		O.lamp(k, -5.5, z, C)
		O.lamp(k, 5.5, z - 6, C)
	end
	-- houses on a wide ring, far apart, each on its own yard with a spoke path to the square
	local R = 62
	local spots = { { -128, 1, true }, { -62, 3, false }, { 2, 1, true }, { 112, 2, true } }
	for i, s in spots do
		local a = rad(s[1])
		local x, z = sin(a) * R, cos(a) * R
		O.yard(k, x, z, 17, 15, 3160 + i)
		local door = placeHouse(k, s[2], 3110 + i, x, z, 0, 0, s[3])
		local len = math.sqrt(door[1] ^ 2 + door[2] ^ 2)
		local edge = { door[1] / len * 17, door[2] / len * 17 }
		O.path(k, { door, edge }, 4.5)
	end
	-- palms only in small clusters at the edge and across the pond
	O.grove(k, 62, 44, 3, 6, 3140)
	O.grove(k, -82, 36, 3, 7, 3141)
	O.grove(k, -84, -48, 2, 6, 3142)
	O.grove(k, 84, -34, 3, 7, 3143)
	k:merge(C.pot(P.adobe.m, P.teal.m, 0.9), 7, O.H.plaza, -8)
	k:merge(C.pot(P.adobe.l, P.madder.m, 0.7), 8.4, O.H.plaza, -6.6)
	k:merge(C.sack(P.saffron.m), -7, O.H.plaza, -8)
	k:anchor("Loot", 6, 0.6, -9, 0, { Tier = 1 })
	k:anchor("Loot", 30, 0.6, 18, 0, { Tier = 1 })
	k:anchor("WellPoint", 0, 3, -7.5, 0, { Water = true })
	k:anchor("RestPoint", 0, 0.5, -46, 0, {})
	k:anchor("TraderPoint", -13.4, 0, -34, -90, { Trader = "WellOasis" })
	return k
end

-- MARKET OASIS: a big paved bazaar square with a two-tier fountain, twelve striped stalls in a wide ring facing
-- it, lamps, carpets and crates between them, palm groves and two houses on the green round it.
function B.MarketOasis()
	local k = Kit.prop("MarketOasis")
	O.yard(k, 0, 0, 52, 50, 3200)
	k:octo(P.stone.ml, O.H.plaza, 80, 0, 0, 0)
	k:octo(P.stone.l, O.H.plaza + 0.02, 60, 0, 0, 0)
	k:octo(P.adobe.l, O.H.plaza + 0.04, 26, 0, 0, 0)
	O.path(k, { { 0, -98 }, { 0, -38 } }, 8)
	k:anchor("MeshProp", 0, O.H.plaza, 0, 0, { Prop = "Fountain" })
	k:octo(P.water, 0.2, 22.4, 0, O.H.plaza + 2.15, 0)
	k:cylV(P.stone.l, 3.4, 26, 0, O.H.plaza, 0, { tr = 1, name = "Collider" })
	k:cylV(P.stone.l, 13, 5, 0, O.H.plaza, 0, { tr = 1, name = "Collider" })
	local cols = {
		{ P.madder.m, P.cream },
		{ P.saffron.m, P.cream },
		{ P.cobalt.m, P.saffron.l },
		{ P.teal.m, P.cream },
		{ P.plum.m, P.cream },
		{ P.madder.m, P.saffron.m },
		{ P.palm.m, P.cream },
		{ P.saffron.d, P.cream },
		{ P.cobalt.m, P.cream },
		{ P.teal.d, P.saffron.l },
		{ P.plum.m, P.saffron.l },
		{ P.madder.d, P.cream },
	}
	local goods = { "spice", "pots", "cloth", "fruit" }
	local n = 10
	for i = 0, n - 1 do
		local a = 36 + i * (288 / (n - 1))
		local x, z = -sin(rad(a)) * 31, -cos(rad(a)) * 31
		stall(k, x, z, O.face(x, z, 0, 0), cols[i + 1][1], cols[i + 1][2], goods[i % 4 + 1], i % 2 == 0)
		if i % 3 == 1 then
			local lx, lz = -sin(rad(a + 13)) * 22, -cos(rad(a + 13)) * 22
			k:merge(C.carpet(cols[i + 1][1], P.saffron.m, P.cobalt.m, 5, 3.4), lx, O.H.plaza, lz, a)
		end
	end
	for _, a in { 22, -22, 120, -120 } do
		O.lamp(k, -sin(rad(a)) * 46, -cos(rad(a)) * 46, C)
	end
	for i, h in { { -50, 74, 1 }, { 52, 72, 3 } } do
		O.yard(k, h[1], h[2], 17, 15, 3240 + i)
		local door = placeHouse(k, h[3], 3220 + i, h[1], h[2], 0, 0, true)
		O.path(k, { door, { door[1] * 0.62, door[2] * 0.62 } }, 4.5)
	end
	-- v27: a spring pond beside the west grove to wade in, water the camels and watch the birds drink
	O.waterGarden(k, -86, 38, 11, 7, 3262)
	for i, g in { { -80, 14 }, { 80, 10 }, { -64, -62 }, { 64, -64 } } do
		O.blob(k, O.GRASS, g[1], g[2], 14, 11, O.H.grass, 3250 + i, { ring = 7 })
		O.grove(k, g[1], g[2], if i <= 2 then 4 else 3, 7, 3229 + i)
	end
	k:merge(C.crate(31), -9, O.H.plaza, 15)
	k:merge(C.barrel(), -11, O.H.plaza, 13)
	k:merge(C.sack(P.saffron.m), 10, O.H.plaza, 16)
	chest(k, 0, 0.6, 18, 180)
	k:merge(J.well(), -16, 0, -64)
	k:anchor("RestPoint", 0, 0.5, -64, 0, {})
	local ta = rad(36)
	local tx, tz = -sin(ta) * 33, -cos(ta) * 33
	k:anchor("TraderPoint", tx, O.H.plaza, tz, math.deg(math.atan2(tx, tz)), { Trader = "MarketOasis" })
	return k
end

-- MILL OASIS: a wide oasis. A big pond with reeds feeds a stream to a two-storey mill with a turquoise
-- dome and a large wheel; a footbridge crosses the stream; date palm gardens, fodder haystacks and a
-- farmhouse lie behind; palms along the water.
function B.MillOasis()
	local k = Kit.prop("MillOasis")
	local rng = Rng.new(3301)
	O.waterGarden(k, -46, -10, 22, 14, 3310)
	O.blob(k, O.GRASS, 8, -10, 40, 9, O.H.grass, 3311, { ring = 8 })
	O.yard(k, 50, -10, 20, 18, 3312)
	O.blob(k, O.DRY, -18, 72, 56, 30, O.H.dry, 3313)
	-- the stream from the pond to the wheel, a footbridge over it
	k:merge(J.canal(58, 5), 8.5, O.H.grass, -10, 90)
	k:merge(J.bridge(8, 5), 6, O.H.grass, -10, 90)
	O.path(k, { { 6, -114 }, { 6, -16 } }, 6)
	O.path(k, { { 6, -4 }, { 6, 38 }, { -12, 46 } }, 5)
	-- the mill: two storeys, a teal band and a dome
	local mx, mz = 50, -10
	local mill = Kit.prop("Mill")
	Bd.shell(mill, { w = 18, d = 18, h = 13, wall = P.adobe.ml, band = P.teal.m, shutter = P.teal.m, door = 0, windows = 1 })
	local top = Bd.PLINTH + 13 + 0.8
	mill:octo(P.adobe.l, 3, 12, 0, top, 0)
	mill:octo(P.teal.d, 0.8, 12.4, 0, top + 2.2, 0)
	mill:ball(P.teal.m, 11, 0, top + 3, 0)
	mill:cylV(P.brass.m, 1.8, 0.6, 0, top + 8.2, 0)
	mill:ball(P.brass.l, 1.2, 0, top + 10.2, 0)
	Bd.furnish(mill, 18, 18, Bd.PLINTH, rng, P.teal.m)
	chest(mill, 0, 0.7, 4, 180)
	k:merge(mill, mx, 0, mz, 180)
	local hub = CFrame.new(mx - 11, 8, mz)
	k:raw("Cylinder", Vector3.new(1.6, 15, 15), hub, P.wood.m)
	k:raw("Cylinder", Vector3.new(1.8, 2.4, 2.4), hub, P.wood.d)
	for i = 0, 9 do
		local c = hub * CFrame.Angles(rad(i * 36), 0, 0)
		k:raw("Block", Vector3.new(2.1, 0.6, 16), c, P.wood.d)
		k:raw("Block", Vector3.new(2.4, 1.8, 0.4), c * CFrame.new(0, 0, -7.8), P.wood.l)
	end
	for _, s in { -1, 1 } do
		k:block(P.stone.m, 1.2, 9, 1.2, mx - 11, 4.5, mz + s * 2)
	end
	k:merge(C.sack(P.saffron.m), mx - 4, 0, mz - 12)
	k:merge(C.sack(P.cream), mx - 2.4, 0, mz - 12.6)
	k:merge(C.barrel(), mx + 6, 0, mz - 12)
	-- a date palm garden behind the mill (no crop fields), haystacks of camel fodder by the barn
	O.grove(k, -40, 66, 4, 9, 3320)
	O.grove(k, 8, 70, 3, 7, 3321)
	for _, p in { { 34, 40 }, { 42, 50 } } do
		k:cylV(P.saffron.l, 2.6, 4, p[1], 0, p[2])
		k:cylV(P.saffron.m, 1.2, 2.6, p[1], 2.6, p[2])
	end
	k:merge(J.wall(30, 2, 3340), -44, 0, 98)
	k:merge(J.wall(24, 2, 3341), 2, 0, 98)
	O.yard(k, -88, 44, 16, 14, 3351)
	placeHouse(k, 1, 3350, -88, 44, -40, 44, true, { w = 18, d = 16 })
	O.grove(k, 80, 46, 3, 6, 3360)
	O.grove(k, -84, -34, 4, 8, 3370)
	O.grove(k, -24, -40, 2, 5, 3371)
	O.grove(k, -82, 12, 2, 5, 3372)
	O.grove(k, 88, -16, 3, 7, 3373)
	O.grove(k, 76, 88, 2, 5, 3374)
	k:anchor("Loot", mx - 4, 0.6, mz - 14, 0, { Tier = 1 })
	k:anchor("Loot", -14, 0.6, 38, 0, { Tier = 1 })
	k:merge(J.well(), 22, 0, -56)
	k:anchor("RestPoint", 6, 0.5, -56, 0, {})
	k:anchor("TraderPoint", mx - 7, 0, mz - 16, 0, { Trader = "MillOasis" })
	return k
end

-- the BLUE DOME CITY, the end of the road: a long crenellated wall with a tall gate (glowing inside), corner towers
-- with turquoise domes, two minarets and a huge dome behind the gate - the tallest thing on the map, seen from far.
-- Front -Z faces the road coming in.
-- v36 the gate: two wooden leaves (every part named GateDoor turns on its hinge, GateService opens them), iron
-- straps and studs, a heavy bar; shut, they keep everyone out until the siege is over
local function cityGate(k, gate, fz, T)
	local hgt = 15
	local leaf = gate / 2
	local z = fz + T / 2 - 0.5
	for _, sx in { -1, 1 } do
		local cx = sx * leaf / 2
		local function door(col, w, h, d, x, y, dz, o)
			o = o or {}
			o.name = "GateDoor"
			o.attrs = { Side = sx, Hinge = sx * leaf - x }
			k:block(col, w, h, d, x, y, z + dz, 0, o)
		end
		door(P.wood.d, leaf - 0.1, hgt - 0.1, 0.8, cx, hgt / 2, 0)
		for _, y in { 2.5, 7.5, 12.5 } do
			door(P.ink, leaf - 0.5, 0.6, 0.2, cx, y, -0.5, { smooth = true })
		end
		for i = 0, 2 do
			door(P.wood.m, 0.5, hgt - 1.2, 0.16, cx - leaf / 2 + 1.2 + i * 2.3, hgt / 2, -0.48, { smooth = true })
		end
		door(P.brass.m, 0.7, 0.7, 0.3, sx * 0.8, 7.5, -0.6, { smooth = true })
		door(P.brass.l, 0.36, 1.2, 0.34, sx * 0.8, 6.6, -0.62, { smooth = true })
	end
end

-- before the gate: low walls of sacks and crates the caravan can hide behind, fire baskets on both sides of the
-- road (the road itself stays open)
local function cityDefence(k, fz)
	local function sacks(x, z, yaw, n)
		for i = 0, n - 1 do
			local lx = (i - (n - 1) / 2) * 2.1
			local c, sn = cos(rad(yaw)), sin(rad(yaw))
			local px, pz = x + lx * c, z - lx * sn
			k:block(P.sand.d, 2, 1, 1.4, px, 0.5, pz, yaw, { smooth = true })
			if i < n - 1 then
				k:block(P.sand.md, 2, 1, 1.4, px + 1.05 * c, 1.5, pz - 1.05 * sn, yaw, { smooth = true })
			end
		end
	end
	for _, sx in { -1, 1 } do
		sacks(sx * 16, fz - 22, sx * 12, 5)
		sacks(sx * 30, fz - 14, sx * 30, 4)
		k:merge(C.crate(3460 + sx), sx * 23, 0, fz - 26, sx * 20)
		k:merge(C.crate(3470 + sx), sx * 24, 1.6, fz - 25.6, sx * 35, 0.8)
		k:merge(C.barrel(), sx * 21, 0, fz - 28)
		-- fire baskets on poles
		local bx, bz = sx * 10.5, fz - 10
		k:block(P.ink, 0.5, 5, 0.5, bx, 2.5, bz)
		k:cylV(P.ink, 1.2, 2.4, bx, 5, bz)
		k:cylV(P.wood.d, 0.6, 1.8, bx, 6.2, bz)
		k:neon(P.flame, 1.4, 1.4, 1.4, bx, 7.3, bz, 25, { nc = true })
		k:neon(P.flameHot, 0.8, 1, 0.8, bx, 7.2, bz, 70, { nc = true })
	end
end

-- the city dressed for the caravan: long banners down the front wall, flags on the towers, strings of lanterns and
-- bunting over the street, stalls and a fountain inside, and the spots the fireworks go up from
local function cityFestival(k, W, H, T, gate, fz)
	local cols = { P.madder.m, P.saffron.m, P.teal.m, P.cobalt.m }
	local front = fz - T / 2
	for i, x in { -50, -38, 38, 50 } do
		local c = cols[(i - 1) % 4 + 1]
		k:block(c, 3.4, 11, 0.2, x, H - 7.6, front - 0.45, 0, { smooth = true })
		k:block(P.brass.m, 3.6, 0.5, 0.3, x, H - 2, front - 0.5, 0, { smooth = true })
		k:wedge(c, 0.2, 1.6, 1.7, x - 0.85, H - 13.9, front - 0.45, 90, { pitch = 180 })
		k:wedge(c, 0.2, 1.6, 1.7, x + 0.85, H - 13.9, front - 0.45, -90, { pitch = 180 })
	end
	for _, sx in { -1, 1 } do
		for _, tx in { W / 2, gate / 2 + 5 } do
			local x = sx * tx
			local top = H + (if tx == W / 2 then 8 else 14) + 6
			k:block(P.ink, 0.3, 6, 0.3, x + sx * 2.5, top + 1, fz)
			k:block(cols[if tx == W / 2 then 1 else 2], 3.4, 2, 0.1, x + sx * 2.5 + sx * 1.8, top + 2.8, fz, 0, { smooth = true })
			k:anchor("Firework", x, top + 4, fz, 0, {})
		end
	end
	-- the street: three lines of lanterns and bunting from house to house
	for j, z in { fz + 8, fz + 24, fz + 40 } do
		k:cylX(P.wood.d, 22, 0.16, 0, 10.5, z)
		for i = -4, 4 do
			local x = i * 2.4
			local sag = 10.3 - (16 - x * x) * 0.03
			k:wedge(cols[(i + j) % 4 + 1], 0.1, 1.2, 1.4, x, sag - 0.6, z, 90, { pitch = 180, smooth = true })
		end
		for _, x in { -6, 0, 6 } do
			k:merge(C.lantern(0.9, 1), x, 9.2, z + 0.6)
		end
	end
	-- stalls along the street, facing in
	local goods = { "fruit", "spice", "cloth", "pots" }
	for i, z in { fz + 14, fz + 32 } do
		for _, sx in { -1, 1 } do
			stall(k, sx * 12.5, z, sx * 90, cols[i], P.cream, goods[(i + sx + 1) % 4 + 1], false)
		end
	end
	-- the fountain before the great dome
	local fzC = fz + 34
	k:octo(P.stone.m, 1.2, 12, 0, 0, fzC)
	k:octo(P.water, 0.25, 10.6, 0, 1.0, fzC)
	k:octo(P.teal.m, 0.3, 12.6, 0, 1.2, fzC)
	k:octo(P.stone.l, 3.4, 2, 0, 1, fzC)
	k:octo(P.teal.l, 0.6, 4.4, 0, 4.4, fzC)
	k:ball(P.water, 1.4, 0, 5.6, fzC)
	k:anchor("Firework", 0, 4, fzC, 0, {})
	k:anchor("Firework", -20, 2, fz + 30, 0, {})
	k:anchor("Firework", 20, 2, fz + 30, 0, {})
end

function B.City()
	local k = Kit.prop("City")
	local W, H, T = 130, 20, 3
	local gate = 14
	local fz = -30
	local wall, trim = P.stone.m, P.stone.l
	Bd.face(k, CFrame.new(0, 0, fz), W, H, T, { { x = 0, w = gate, y0 = 0, y1 = 15 } }, wall)
	for _, sx in { -1, 1 } do
		Bd.face(k, CFrame.new(sx * W / 2, 0, 10) * CFrame.Angles(0, rad(-90 * sx), 0), 80, H, T, {}, wall)
	end
	k:block(P.stone.md, W + 2, 1.4, T + 1.4, 0, 0.7, fz)
	-- merlons, a teal tile band and blind arches in blue along the front
	for i = 0, 17 do
		k:block(trim, 4, 2.2, T + 0.4, -W / 2 + 3 + i * (W - 6) / 17, H + 1.1, fz)
	end
	k:block(P.teal.m, W + 0.4, 1, 0.3, 0, H - 3, fz - T / 2 - 0.15, 0, { smooth = true })
	k:block(trim, W + 0.4, 0.8, 0.5, 0, H - 0.4, fz - T / 2 - 0.2, 0)
	for i = 0, 9 do
		local x = -W / 2 + 12 + i * ((W - 24) / 9)
		if math.abs(x) > gate / 2 + 10 then
			k:block(P.cobalt.d, 4, 8, 0.3, x, 6.5, fz - T / 2 - 0.15, 0, { smooth = true })
			k:block(P.cobalt.d, 2.8, 1.6, 0.3, x, 11, fz - T / 2 - 0.15, 0, { smooth = true })
			k:block(P.teal.l, 4.8, 0.5, 0.4, x, 2.3, fz - T / 2 - 0.2, 0, { smooth = true })
		end
	end
	local function tower(x, z, h, w, dome)
		k:octo(P.stone.md, h, w, x, 0, z)
		k:octo(trim, 1, w + 1, x, h, z)
		k:octo(P.teal.m, 0.8, w + 0.2, x, h - 3, z)
		k:octo(P.cobalt.m, 0.6, w + 0.2, x, h - 5, z)
		k:octo(wall, 2.5, w - 2, x, h + 1, z)
		k:ball(dome, w - 1.6, x, h + 3.5, z)
		k:cylV(P.brass.m, 2.2, 0.5, x, h + 3.5 + (w - 1.6) / 2 - 0.4, z)
		k:ball(P.brass.l, 1, x, h + 3.5 + (w - 1.6) / 2 + 2, z)
	end
	for _, sx in { -1, 1 } do
		tower(sx * W / 2, fz, H + 8, 12, P.teal.m)
		tower(sx * (gate / 2 + 5), fz, H + 14, 10, P.teal.l)
	end
	-- the gate: a tall frame in blue tiles, a warm glow from the street inside, lanterns
	for _, sx in { -1, 1 } do
		k:block(P.cobalt.m, 2, 17, T + 1, sx * (gate / 2 + 1), 8.5, fz - 0.4)
		k:merge(C.lantern(1.4, 1), sx * (gate / 2 + 3), 10, fz - T / 2 - 1.6)
	end
	k:block(P.cobalt.m, gate + 4, 2.4, T + 1, 0, 16.2, fz - 0.4)
	for i = 0, 5 do
		k:block(P.teal.l, 1.2, 1.2, 0.3, -5 + i * 2, 16.2, fz - T / 2 - 0.65, 0, { roll = 45 })
	end
	k:neon(P.lamp, gate - 2, 0.4, 30, 0, 0.35, fz + 16, 0, { nc = true })
	-- inside: a street, houses, the great dome on a high drum and two minarets: the tallest thing on the map
	k:block(P.stone.l, gate, 0.3, 40, 0, 0.15, fz + 20, 0, { smooth = true })
	for _, sx in { -1, 1 } do
		for i = 0, 1 do
			-- two a side, unfurnished: the city is the heaviest kit model (the festival takes the parts)
			local h = Bd.house(1 + (i % 3), 3400 + i + (sx + 1) * 5, { w = 18, d = 16, inside = false })
			k:merge(h, sx * (gate / 2 + 19 + i * 3), 0, fz + 16 + i * 18, sx * -90)
		end
	end
	local cz = fz + 64
	k:octo(trim, 24, 46, 0, 0, cz)
	k:octo(P.teal.m, 1.4, 46.4, 0, 18, cz)
	k:octo(P.cobalt.m, 1, 46.4, 0, 15.6, cz)
	k:octo(wall, 8, 38, 0, 24, cz)
	k:octo(P.teal.l, 1, 38.4, 0, 30, cz)
	k:ball(P.teal.m, 40, 0, 32, cz)
	k:ball(P.teal.l, 36, 0, 34.4, cz)
	k:cylV(P.brass.m, 6, 1.2, 0, 51.6, cz)
	k:ball(P.brass.l, 2.8, 0, 58.6, cz)
	for _, sx in { -1, 1 } do
		local x = sx * 32
		k:octo(trim, 66, 6, x, 0, cz)
		for _, y in { 22, 42, 60 } do
			k:octo(P.teal.m, 1.4, 7.4, x, y, cz)
		end
		k:octo(wall, 1.4, 8.4, x, 66, cz)
		k:octo(trim, 4, 4.4, x, 67.4, cz)
		k:ball(P.teal.m, 5, x, 71.4, cz)
		k:ball(P.brass.l, 1.1, x, 74.4, cz)
	end
	k:merge(J.palm(18, 3451), -gate / 2 - 8, 0, fz - 8)
	k:merge(J.palm(16, 3452), gate / 2 + 8, 0, fz - 9)
	k:merge(C.crate(3453), -14, 0, fz - 6)
	k:merge(C.barrel(), -12, 0, fz - 4)
	k:merge(J.well(), 28, 0, fz - 18)
	cityGate(k, gate, fz, T)
	cityDefence(k, fz)
	cityFestival(k, W, H, T, gate, fz)
	k:anchor("RegionEnd", 0, 0.5, fz + 8, 0, { RegionEnd = true })
	return k
end

-- buildings between the stops (each holds a chest) --------------------------------------------------------------

local function house(v)
	local k = Bd.house(v, 1500 + v)
	local c = k.chestAt or { 0, 3 }
	chest(k, c[1], 0.7, c[2], 180)
	return k
end

local function ruin(v)
	local k = Bd.ruin(v)
	chest(k, 3, 0.1, 3, 200)
	return k
end

local function tent(v)
	local k = Kit.prop("Tent")
	if v == 3 then
		roundTent(k, 0, 0, P.cobalt.m, P.cream, 14, 7)
		campfire(k, 0, -11, false)
		k:merge(C.crate(71), 6, 0, -6)
		chest(k, 0, 0.1, 2, 180)
		return k
	end
	k = Bd.tent(v)
	chest(k, 0, 0.1, 3, 180)
	return k
end

local function shed(v)
	return Bd.shed(v)
end

-- a hamlet, like the concept's ruin clusters: two small cubes of adobe, a striped awning, a well ring, a chest
local function hamlet(v)
	local k = Kit.prop("Hamlet")
	local rng = Rng.new(3500 + v)
	k:merge(Bd.house(1, 3510 + v, { w = 14, d = 12 }), -9, 0, 4)
	if v == 1 then
		k:merge(Bd.ruin(2), 12, 0, 6, 15)
	else
		k:merge(Bd.house(3, 3520 + v, { w = 14, d = 14 }), 11, 0, 7, -10)
	end
	stall(k, 2, -10, 0, if v == 1 then P.madder.m else P.cobalt.m, P.cream, if v == 1 then "pots" else "cloth", true)
	k:octo(P.stone.m, 1.6, 5, -14, 0, -10)
	k:octo(P.stone.l, 0.4, 5.6, -14, 1.6, -10)
	k:merge(C.barrel(), 16, 0, -6)
	k:merge(J.palm(rng:range(12, 16), rng:int(1, 999)), -20, 0, 12)
	chest(k, -9, 0.7, 6, 180)
	return k
end

-- roadside ------------------------------------------------------------------------------------------------------

local function bush(v)
	-- dry desert bush: twiggy, olive and straw (the green balls stay in the oases)
	local k = Kit.prop("Bush")
	local rng = Rng.new(100 + v)
	for _ = 1, 3 + v do
		local d = rng:range(1.4, 2.4)
		k:ball(if rng:next() < 0.5 then P.palm.d else P.camel.d, d, rng:range(-1, 1), d * 0.35, rng:range(-1, 1))
	end
	for _ = 1, 5 do
		local h = rng:range(1.2, 2.2)
		k:block(P.wood.m, 0.18, h, 0.18, rng:range(-1, 1), h / 2, rng:range(-1, 1), rng:range(0, 180), { roll = rng:range(-30, 30), smooth = true })
	end
	return k
end

local function thorns(v)
	-- thorn scrub (8d2): a low dark tangle of red-brown canes bristling with pale spikes, a few red berries.
	-- Nothing collides; a camel pushed through it is cut (the server knows where every one stands)
	local k = Kit.prop("Thorns")
	local rng = Rng.new(300 + v)
	local cane, caneD = P.madder.d, P.wood.d
	local spike = P.stone.l
	local w = 2.6 + v * 0.5
	for i = 1, 14 + v * 4 do
		local a = rng:range(0, 360)
		local r = rng:range(0, w * 0.45)
		local x, z = cos(rad(a)) * r, sin(rad(a)) * r
		local h = rng:range(1.5, 3.1)
		local lean = rng:range(20, 60)
		local col = if i % 3 == 0 then caneD else cane
		k:block(col, 0.16, h, 0.16, x, h * 0.42, z, a + 90, { pitch = lean * (if i % 2 == 0 then 1 else -1), smooth = true })
		for j = 1, 3 do
			local t = j / 4
			local sx = x + rng:range(-0.25, 0.25)
			local sz = z + rng:range(-0.25, 0.25)
			k:wedge(spike, 0.06, 0.38, 0.12, sx, h * 0.42 * (0.4 + t * 1.2), sz, rng:range(0, 360), { pitch = rng:range(-70, 70), smooth = true })
		end
	end
	for _ = 1, 3 + v do
		local a = rng:range(0, 360)
		local r = rng:range(0.3, w * 0.4)
		k:ball(P.madder.m, 0.3, cos(rad(a)) * r, rng:range(0.8, 1.8), sin(rad(a)) * r)
	end
	return k
end

local function rock(v)
	return J.rock(200 + v, 0.8 + v * 0.35)
end

local function saguaroArm(k, g, gl, s, y, out, up, d)
	k:cylX(g, out, d * 0.9, s * (d / 2 + out / 2 - 0.2), y, 0, 0)
	k:ball(g, d * 0.9, s * (d / 2 + out - 0.2), y, 0)
	k:cylV(g, up, d * 0.9, s * (d / 2 + out - 0.2), y, 0)
	k:ball(gl, d * 0.9, s * (d / 2 + out - 0.2), y + up, 0)
end

local function cactus(v)
	local k = Kit.prop("Cactus")
	local rng = Rng.new(600 + v)
	local g, gl, gd = P.palm.m, P.palm.l, P.palm.d
	if v == 3 then
		-- prickly pear: flat paddles stacked at angles, pink fruit on the rims; a barrel cactus beside it
		local pads = { { 0, 1.1, 0, 0, 0 }, { -0.9, 2.6, 0.1, 25, -30 }, { 0.9, 2.5, -0.1, -20, 30 }, { -1.6, 3.9, 0.2, 10, -50 }, { 0.3, 4.0, 0, -15, 10 }, { 1.7, 3.7, -0.2, 40, 55 } }
		for i, pd in pads do
			k:block(if i % 2 == 0 then gl else g, 1.8, 2.2, 0.45, pd[1], pd[2], pd[3], pd[4], { roll = pd[5], smooth = true })
		end
		for _, f in { { -2.1, 4.9 }, { 0.3, 5.1 }, { 2.4, 4.6 } } do
			k:ball(P.madder.l, 0.5, f[1], f[2], 0)
		end
		k:cylV(g, 1.6, 2.2, 3.4, 0, 1.4)
		k:ball(g, 2.2, 3.4, 1.6, 1.4)
		k:ball(P.saffron.l, 0.6, 3.4, 2.7, 1.4)
		for i = 0, 7 do
			local a = rad(i * 45)
			k:block(gd, 0.12, 1.8, 0.12, 3.4 + sin(a) * 1.1, 1.1, 1.4 + cos(a) * 1.1, 0, { smooth = true })
		end
		k:merge(J.rock(611, 0.6), -2.6, 0, 1.6)
		return k
	end
	-- saguaro: a round ribbed trunk, arms that bend up, a domed top with flowers
	local h = if v == 1 then 9 else 13
	local d = if v == 1 then 1.7 else 2.1
	k:cylV(g, h, d, 0, 0, 0)
	k:ball(gl, d, 0, h, 0)
	for i = 0, 5 do
		local a = rad(i * 60)
		k:block(gd, 0.18, h - 0.6, 0.18, sin(a) * d / 2, h / 2 - 0.2, cos(a) * d / 2, 0, { smooth = true, nc = true })
	end
	saguaroArm(k, g, gl, 1, h * 0.42, 1.4, h * 0.3, d)
	saguaroArm(k, g, gl, -1, h * (if v == 1 then 0.55 else 0.35), 1.2, h * 0.24, d)
	if v == 2 then
		local f = Kit.prop("Arm")
		saguaroArm(f, g, gl, 1, h * 0.6, 1.1, h * 0.18, d)
		k:merge(f, 0, 0, 0, 90)
	end
	for _, o in { { 0.4, 0.3 }, { -0.4, 0.2 }, { 0, -0.45 } } do
		k:ball(P.cream, 0.45, o[1], h + d * 0.4, o[2])
	end
	k:merge(J.rock(620 + v, 0.5), d + 1.2, 0, -1, rng:range(0, 90))
	return k
end

-- a cow skull and a few bones
local function skull(v)
	local k = Kit.prop("Skull")
	local bone = P.cream
	k:block(bone, 1.6, 1.2, 2.2, 0, 0.6, 0, v * 30, { smooth = true })
	k:block(bone, 1.2, 0.8, 1.2, 0, 0.4, -1.5, v * 30, { smooth = true })
	k:block(P.ink, 0.35, 0.35, 0.2, -0.45, 0.8, -1.05, v * 30, { smooth = true })
	k:block(P.ink, 0.35, 0.35, 0.2, 0.45, 0.8, -1.05, v * 30, { smooth = true })
	for _, s in { -1, 1 } do
		k:block(bone, 1.6, 0.45, 0.45, s * 1.4, 1.1, 0.3, v * 30, { roll = s * -25, smooth = true })
		k:block(bone, 0.45, 1, 0.45, s * 2.1, 1.7, 0.3, v * 30, { roll = s * 15, smooth = true })
	end
	for i = 0, 2 do
		k:block(bone, 0.4, 0.4, 2.4, 2.5 + i * 0.7, 0.2, 1.5 - i * 0.4, v * 30 + i * 40, { smooth = true })
	end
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

-- a broken cart: tilted bed, one wheel off, spilled crates and a sack (a Loot spot)
local function wreck(v)
	local k = Kit.prop("Wreck")
	k:block(P.wood.m, 4.4, 0.4, 8, 0, 1.1, 0, 0, { roll = 10 })
	for _, s in { -1, 1 } do
		k:block(P.wood.d, 0.3, 1.2, 8, s * 2.2, 1.7, 0, 0, { roll = 10 })
	end
	k:block(P.wood.d, 0.4, 0.4, 5, 0.4, 0.8, -6, 0, { pitch = -8 })
	k:raw("Cylinder", Vector3.new(0.5, 3.8, 3.8), CFrame.new(-2.6, 1.5, 2), P.wood.d)
	k:raw("Cylinder", Vector3.new(0.55, 2, 2), CFrame.new(-2.85, 1.5, 2), P.wood.m)
	k:raw("Cylinder", Vector3.new(0.5, 3.8, 3.8), CFrame.new(3.6, 0.25, -1.6) * CFrame.Angles(0, rad(30), rad(85)), P.wood.d)
	k:merge(C.crate(10 + v), 0.6, 1.4, 1.8, 15)
	k:merge(C.crate(20 + v), 3.8, 0, 3.4, 40)
	k:merge(C.sack(if v == 1 then P.saffron.m else P.cream), -3.8, 0, -2.6)
	if v == 2 then
		k:merge(C.barrel(), 3, 0, -4)
	end
	k:anchor("Loot", 0, 1.5, -4.8, 0, { Tier = 1 })
	return k
end

-- v22 a fallen caravan (Dead Rails roadside dead): a camel's bleached bones, its cart on its side, the load
-- spilled, a stone grave with a stick cross. Something worth taking is still there (a Loot spot).
local function fallen(v)
	local k = Kit.prop("Fallen")
	local rng = Rng.new(900 + v)
	local bone = P.cream
	local old = P.sand.ml
	local yaw = 20 + v * 25
	-- the camel: spine along the ground, ribs arching over it, the neck out to the skull
	for i = 0, 7 do
		k:block(if i % 2 == 0 then bone else old, 0.7, 0.6, 0.85, 0, 0.35, -3 + i * 0.9, yaw, { smooth = true })
	end
	for i = 0, 5 do
		local z = -2.4 + i * 0.85
		local h = 1.9 - math.abs(i - 2.5) * 0.22
		for _, sd in { -1, 1 } do
			k:block(bone, 0.22, h, 0.22, sd * 0.75, h / 2 + 0.1, z, yaw, { roll = sd * -22, smooth = true })
			k:block(bone, 0.2, 0.2, 0.2, sd * 0.42, h + 0.05, z, yaw, { smooth = true })
		end
	end
	for i = 1, 4 do
		k:block(bone, 0.45, 0.45, 0.8, 0.3 * i, 0.3 + i * 0.12, 4 + i * 0.7, yaw, { pitch = -12, smooth = true })
	end
	k:block(bone, 1.1, 0.9, 1.6, 1.4, 0.55, 7.2, yaw + 40, { smooth = true })
	k:block(bone, 0.8, 0.6, 1.2, 1.6, 0.4, 8.3, yaw + 40, { smooth = true })
	k:block(P.ink, 0.3, 0.3, 0.2, 1.05, 0.75, 7.0, yaw + 40, { smooth = true })
	for i = 1, 4 do
		k:block(bone, 0.3, 0.3, 2.6, rng:range(-3.5, 3.5), 0.18, rng:range(-4, 4), rng:range(0, 180), { smooth = true })
	end
	-- the cart, on its side, one wheel still turning in the wind
	k:block(P.wood.m, 0.4, 3.2, 6.5, -5.2, 1.6, -1, 8, { roll = 78 })
	k:block(P.wood.d, 3.2, 0.3, 6.5, -6.4, 0.2, -1, 8)
	k:raw("Cylinder", Vector3.new(0.45, 3.6, 3.6), CFrame.new(-4.6, 3.2, 1.2) * CFrame.Angles(rad(90), 0, 0), P.wood.d)
	k:raw("Cylinder", Vector3.new(0.45, 3.6, 3.6), CFrame.new(-8.6, 0.25, 3.8) * CFrame.Angles(0, rad(40), rad(88)), P.wood.d)
	k:merge(C.crate(30 + v), -2.6, 0, -4.4, 35)
	k:merge(C.sack(P.saffron.d), -3.4, 0, 2.6)
	k:block(P.madder.d, 2.6, 0.08, 1.8, -1.4, 0.05, 3.6, 25)
	-- the grave
	local gx, gz = 5.5, -3.5
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		k:chamfer(if i % 2 == 0 then P.stone.m else P.stone.d, 0.9, 0.5, 0.8, gx + cos(a) * 1.3, 0, gz + sin(a) * 0.8, 0.15, i * 40)
	end
	k:block(P.sand.md, 2.2, 0.5, 1.4, gx, 0.25, gz, 0)
	k:block(P.wood.d, 0.25, 2.8, 0.25, gx + 1.4, 1.4, gz, 0, { roll = 6 })
	k:block(P.wood.d, 1.3, 0.22, 0.22, gx + 1.45, 2.1, gz, 0, { roll = 6 })
	if v == 2 then
		-- the cold camp they made last: a ring of black stones and burnt sticks
		for i = 1, 7 do
			local a = i / 7 * math.pi * 2
			k:chamfer(P.ink, 0.6, 0.35, 0.6, 3 + cos(a) * 1.1, 0, 4.5 + sin(a) * 1.1, 0.1, i * 30)
		end
		k:cylX(P.ink, 2, 0.35, 3, 0.25, 4.5, 30)
		k:cylX(P.wood.d, 1.8, 0.3, 3.2, 0.3, 4.4, 110)
	end
	k:anchor("Loot", -1.5, 1.2, 0.5, 0, { Tier = 1 })
	return k
end

-- far out --------------------------------------------------------------------------------------------------------

-- low stepped stud dunes like the concept's: three or four flat terraces, each smaller and lighter
local function dune(v)
	local k = Kit.prop("Dune")
	local rng = Rng.new(700 + v)
	local L, Dp = 50 + v * 14, 26 + v * 6
	local steps = 3 + (v % 2)
	local cols = { P.sand.md, P.sand.m, P.sand.ml, P.sand.l }
	for i = 0, steps - 1 do
		local t = 1 - i / steps
		local w, d = L * t, Dp * (0.35 + 0.65 * t)
		k:block(cols[i + 1], w, 2.2, d, rng:range(-2, 2) * i, i * 2.2 + 1.1, rng:range(-1.5, 1.5) * i)
	end
	return k
end

local function grove(v)
	local k = Kit.prop("Grove")
	local rng = Rng.new(2300 + v)
	O.lawn(k, 0, 0, 20, 16, 2310 + v)
	if v == 3 then
		O.pond(k, 4, 2, 6, 4, 2320)
	end
	O.grove(k, -3, -2, 4 + v, 10, 2300 + v, 1.3)
	return k
end

-- kit ---------------------------------------------------------------------------------------------------------------

-- v36 more than houses along the road (Dead Rails' roadside variety): watchtowers, tombs, an abandoned nomad camp,
-- standing stones; and two easter eggs, rare and only once a run: the Sand King and a snowman in the desert ---------

-- an old watchtower: four stone legs, a timber deck with a parapet and a canopy, a ladder, a chest under the deck
local function watchtower(v)
	local k = Kit.prop("Watchtower")
	local h = if v == 1 then 13 else 16
	local stone, trim = P.stone.md, P.stone.l
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			k:chamfer(P.stone.d, 2.6, 1, 2.6, sx * 3.4, 0, sz * 3.4, 0.3)
			k:block(stone, 1.8, h - 1, 1.8, sx * 3.4, 1 + (h - 1) / 2, sz * 3.4)
		end
	end
	for _, y in { 4.5, h - 4 } do
		for _, sz in { -1, 1 } do
			k:block(P.wood.d, 6.4, 0.5, 0.5, 0, y, sz * 3.4, 0, { roll = if y < 6 then 18 else -18 })
		end
	end
	k:block(P.wood.m, 9.6, 0.6, 9.6, 0, h + 0.3, 0)
	for _, sz in { -1, 1 } do
		k:block(P.wood.d, 9.6, 1.6, 0.4, 0, h + 1.4, sz * 4.6)
		k:block(P.wood.d, 0.4, 1.6, 8.78, sz * 4.6, h + 1.4, 0)
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			k:block(P.wood.d, 0.5, 5, 0.5, sx * 4.3, h + 3.1, sz * 4.3)
		end
	end
	local cloth = if v == 1 then P.madder.m else P.cobalt.m
	k:block(cloth, 10.4, 0.4, 10.4, 0, h + 5.8, 0, 0, { smooth = true })
	k:block(P.cream, 10.6, 0.5, 1.2, 0, h + 5.5, -4.8, 0, { smooth = true })
	k:block(P.wood.d, 0.3, 4, 0.3, 0, h + 8, 0)
	k:block(cloth, 0.1, 1.4, 2.4, 0, h + 9.2, 1.2, 0, { smooth = true })
	-- the ladder up the front
	for _, sx in { -1, 1 } do
		k:block(P.wood.d, 0.3, h + 1, 0.3, sx * 1, (h + 1) / 2, -5.1)
	end
	for i = 1, math.floor(h / 1.6) do
		k:block(P.wood.m, 2.3, 0.22, 0.22, 0, i * 1.6, -5.1)
	end
	k:merge(C.crate(4100 + v), 1.8, 0, 1.5, 12)
	k:merge(C.barrel(), -2, 0, 2)
	k:merge(C.lantern(1, 1), 3.9, h - 1.2, -4.3)
	chest(k, 0, 0.7, -0.5, 180)
	return k
end

-- a saint's tomb (turbe): a square hall with a door, an octagonal drum and a tiled dome, a green-draped coffin
-- inside with a chest at its foot, a few headstones round it and a dead tree
local function tomb(v)
	local k = Kit.prop("Tomb")
	local wall = if v == 1 then P.stone.m else P.adobe.ml
	local trim = P.stone.l
	local W, H, T = 11, 8, 0.8
	k:chamfer(P.stone.d, W + 2, 0.8, W + 2, 0, 0, 0, 0.3)
	Bd.face(k, CFrame.new(0, 0.8, -W / 2 + T / 2), W, H, T, { { x = 0, w = 3.6, y0 = 0, y1 = 6 } }, wall)
	Bd.face(k, CFrame.new(0, 0.8, W / 2 - T / 2) * CFrame.Angles(0, rad(180), 0), W, H, T, {}, wall)
	for _, sx in { -1, 1 } do
		Bd.face(k, CFrame.new(sx * (W / 2 - T / 2), 0.8, 0) * CFrame.Angles(0, rad(-90 * sx), 0), W - 2 * T, H, T, {}, wall)
	end
	k:block(trim, W + 0.6, 0.8, W + 0.6, 0, H + 1.2, 0)
	k:block(P.teal.m, W + 0.7, 0.4, 0.3, 0, H - 0.6, -W / 2 - 0.12, 0, { smooth = true })
	k:octo(wall, 2.4, W - 1.6, 0, H + 1.6, 0)
	k:octo(trim, 0.6, W - 1, 0, H + 4, 0)
	local dome = if v == 1 then P.teal.m else P.cobalt.m
	k:ball(dome, W - 2.2, 0, H + 4.4, 0)
	k:cylV(P.brass.m, 1.6, 0.35, 0, H + 4.4 + (W - 2.2) / 2 - 0.3, 0)
	k:ball(P.brass.l, 0.8, 0, H + 4.4 + (W - 2.2) / 2 + 1.5, 0)
	k:block(P.cobalt.d, 4.4, 0.6, 0.4, 0, 7.2, -W / 2 - 0.1)
	-- inside: the coffin under a green cloth, a carpet, candles
	k:block(P.madder.m, 6, 0.1, 7, 0, 0.85, 0.6, 0, { smooth = true })
	k:block(P.stone.l, 2.4, 1.4, 5, 0, 1.5, 2, 0)
	k:block(P.palm.d, 2.6, 0.6, 5.2, 0, 2.5, 2, 0, { smooth = true })
	k:block(P.white, 0.8, 0.9, 0.8, 0, 3.25, 4.2, 0, { smooth = true })
	for _, sx in { -1, 1 } do
		k:cylV(P.cream, 0.9, 0.3, sx * 2.2, 0.9, 4.2)
		k:neon(P.flameHot, 0.18, 0.35, 0.18, sx * 2.2, 1.98, 4.2, 0, { nc = true })
	end
	chest(k, 0, 0.9, -1.6, 180)
	-- graves outside
	local rng = Rng.new(4200 + v)
	for i = 1, 4 do
		local x, z = rng:range(-13, 13), rng:range(-12, 10)
		if math.abs(x) > 8.5 or math.abs(z) > 8.5 then
			k:block(P.stone.l, 0.4, rng:range(1.4, 2.2), 1.2, x, 0.8, z, rng:range(-15, 15))
			k:block(P.sand.d, 1.3, 0.3, 2.6, x + 0.9, 0.15, z, rng:range(-15, 15), { smooth = true })
		end
	end
	local tx, tz = if v == 1 then 9 else -9, 7
	k:block(P.wood.d, 0.6, 6, 0.6, tx, 3, tz, 0, { roll = 6 })
	k:block(P.wood.d, 0.35, 3, 0.35, tx + 1, 5.6, tz, 0, { roll = -40 })
	k:block(P.wood.d, 0.3, 2.4, 0.3, tx - 0.9, 5.2, tz + 0.3, 30, { roll = 45 })
	return k
end

-- a nomad camp the people left in a hurry: two striped tents, a cold fire with its pot, a rug, crates and sacks,
-- a fallen pole; the loot lies in the tents
local function nomadCamp(v)
	local k = Kit.prop("NomadCamp")
	local rng = Rng.new(4300 + v)
	roundTent(k, -8, 4, P.madder.m, P.cream, 14, 4301)
	roundTent(k, 9, 6, P.cobalt.m, P.saffron.l, 12, 4302)
	for i = 0, 6 do
		local a = rad(i * 360 / 7)
		k:chamfer(P.stone.d, 1.1, 0.7, 0.9, 1 + cos(a) * 1.6, 0, -6 + sin(a) * 1.6, 0.25, -i * 51)
	end
	k:block(P.ink, 2.2, 0.15, 2.2, 1, 0.08, -6, 20, { smooth = true })
	for i = 0, 2 do
		k:cylX(P.wood.d, 2.4, 0.4, 1, 0.3 + i * 0.1, -6, i * 60)
	end
	for i = 0, 2 do
		local a = rad(i * 120)
		k:block(P.wood.d, 0.3, 5, 0.3, 1 + cos(a) * 1.4, 2.3, -6 + sin(a) * 1.4, -i * 120, { pitch = 16 })
	end
	k:merge(C.pot(P.bronze, P.brass.m, 1.1), 1, 1.6, -6)
	k:merge(C.carpet(P.madder.m, P.saffron.m, P.cream, 5, 3.4), -3, 0, -9)
	k:merge(C.crate(4310 + v), 14, 0, -2, 25)
	k:merge(C.sack(P.cream), 12.6, 0, -4.4)
	k:merge(C.sack(P.saffron.m), -14, 0, -3)
	k:merge(C.barrel(), -15.4, 0, 9)
	k:block(P.wood.d, 0.4, 0.4, 7, 5, 0.25, -11, rng:range(40, 70))
	k:block(P.cream, 3.4, 0.12, 4, 5.6, 0.12, -12, 30, { smooth = true })
	k:anchor("Loot", -8, 0.4, 5, 0, { Tier = 1 })
	k:anchor("Loot", 9, 0.4, 7, 0, { Tier = 1 })
	chest(k, -8, 0.15, 7.4, 180)
	return k
end

-- standing stones: a ring of grey menhirs round a flat altar stone (v1), or an old obelisk with carved bands and
-- its broken top lying beside it (v2)
local function stones(v)
	local k = Kit.prop("Stones")
	local rng = Rng.new(4400 + v)
	if v == 1 then
		for i = 0, 8 do
			local a = rad(i * 40 + rng:range(-6, 6))
			local h = rng:range(4.5, 7.5)
			if i ~= 4 then
				k:chamfer(if i % 2 == 0 then P.stone.d else P.stone.md, 1.8, h, 1.3, cos(a) * 9, 0, sin(a) * 9, 0.4, -math.deg(a) + 90)
			else
				k:block(P.stone.d, 1.8, 1.3, 5.5, cos(a) * 9, 0.65, sin(a) * 9, -math.deg(a) + 20)
			end
		end
		k:chamfer(P.stone.m, 5, 1.4, 3, 0, 0, 0, 0.3)
		k:block(P.madder.d, 1.2, 0.1, 1.2, 0.8, 1.45, 0.4, 25, { smooth = true })
		chest(k, 0, 1.4, 0, 180)
	else
		k:chamfer(P.stone.d, 6, 1.2, 6, 0, 0, 0, 0.4)
		k:chamfer(P.stone.m, 4.4, 1, 4.4, 0, 1.2, 0, 0.3)
		k:block(P.stone.l, 2.6, 12, 2.6, 0, 8.2, 0)
		for _, y in { 4, 7.5, 11 } do
			k:block(P.saffron.d, 2.7, 0.5, 2.7, 0, y, 0, 0, { smooth = true })
		end
		k:block(P.ink, 0.9, 1.4, 0.1, 0, 9.4, -1.36, 0, { smooth = true })
		k:block(P.ink, 0.5, 0.5, 0.1, 0, 5.8, -1.36, 0, { smooth = true, roll = 45 })
		k:wedge(P.stone.l, 2.2, 2.6, 1.1, 4.6, 1.1, 3.2, 70, { roll = 90 })
		k:wedge(P.stone.l, 2.2, 2.6, 1.1, 4.6, 1.1, 2.1, 250, { roll = 90 })
		k:block(P.stone.l, 2.2, 2.2, 3, 3.6, 1.1, -3.4, 35)
		chest(k, -3.6, 0, -1, 200)
	end
	return k
end

-- SECRET: the Sand King. A giant stone pharaoh's head buried to the lip far out in the dunes, his eyes burning gold.
-- His open mouth is the door: inside is a pillared hall lit by torches, jackal-headed guardians by a dais, a golden
-- coffin and three chests. Jackals and raiders have made it their den (SecretService wakes them as you come near).
-- LihFolk build: chunky sandstone, stepped and bevelled edges, cobalt and saffron stripes, big readable features.
local function sandKing(_v)
	local k = Kit.prop("SandKing")
	local face, shade, deep = P.stone.m, P.stone.md, P.stone.d
	local blue, gold, goldL = P.cobalt.m, P.saffron.m, P.brass.l
	local W, D, H, T = 56, 46, 34, 2.4
	local front = -D / 2
	-- the shell: the mouth (12 x 10) is the only way in
	Bd.face(k, CFrame.new(0, 0, front + T / 2), W, H, T, { { x = 0, w = 12, y0 = 0, y1 = 10 } }, face)
	Bd.face(k, CFrame.new(0, 0, D / 2 - T / 2) * CFrame.Angles(0, rad(180), 0), W, H, T, {}, face)
	for _, sx in { -1, 1 } do
		Bd.face(k, CFrame.new(sx * (W / 2 - T / 2), 0, 0) * CFrame.Angles(0, rad(-90 * sx), 0), D - 2 * T, H, T, {}, face)
	end
	k:block(deep, W - 2 * T, 2.4, D - 2 * T, 0, 21.2, 0)
	k:block(shade, W - 2 * T, 0.6, D - 2 * T, 0, 0.3, 0)
	-- the headcloth: a cobalt cap with saffron stripes, a gold band over the brow, the cobra
	k:block(P.stone.l, W + 1, 1.2, D + 1, 0, H + 0.6, 0)
	k:block(blue, W + 2, 5, D + 2, 0, H + 3.7, 0)
	for i = -6, 6 do
		k:block(gold, 1.8, 0.4, D + 2.4, i * 4, H + 6.4, 0, 0, { smooth = true })
	end
	k:bevelTop(blue, W - 4, D - 4, 0, H + 6.2, 0, 1.4)
	k:block(gold, W + 2.4, 2.2, 0.8, 0, H - 1.6, front - 0.4)
	for i = -5, 5 do
		k:block(goldL, 1, 1, 0.3, i * 4.6, H - 1.6, front - 0.9, 0, { smooth = true, roll = 45 })
	end
	k:block(gold, 2.4, 6, 1.8, 0, H + 2.8, front - 1.3)
	k:ball(goldL, 3, 0, H + 6.4, front - 1.3)
	k:block(P.madder.m, 1.2, 1.2, 0.4, 0, H + 1.6, front - 2.3, 0, { smooth = true })
	-- the lappets down both sides of the face, striped
	for _, sx in { -1, 1 } do
		for i = 0, 9 do
			k:block(if i % 2 == 0 then blue else gold, 3.4, 3, 14, sx * (W / 2 + 1.7), 6 + i * 3 + 1.5, front + 7)
		end
		k:block(gold, 3.8, 1, 14.4, sx * (W / 2 + 1.7), 5.5, front + 7)
	end
	-- the face: brows, painted eyes with burning pupils, a big nose, lips over the door, teeth
	for _, sx in { -1, 1 } do
		local ex = sx * 12
		k:block(deep, 14, 2.2, 1.6, ex, 30.4, front - 0.8, 0, { roll = sx * -5 })
		k:block(P.ink, 12, 6, 0.4, ex, 25.6, front - 0.2)
		k:block(P.cream, 9, 4.2, 0.4, ex, 25.6, front - 0.5, 0, { smooth = true })
		k:neon(P.gold, 3.6, 3.6, 0.3, ex, 25.6, front - 0.8, 0, { nc = true, name = "Eye" })
		k:block(P.ink, 5, 0.9, 0.5, ex + sx * 7.5, 23.6, front - 0.3, 0, { roll = sx * 14 })
	end
	k:block(face, 7, 6, 4, 0, 16, front - 2)
	k:wedge(face, 7, 8, 4, 0, 23, front - 2, 180)
	for _, sx in { -1, 1 } do
		k:block(P.ink, 1.6, 1, 0.3, sx * 1.8, 13.8, front - 4.1, 0, { smooth = true })
		k:block(shade, 6, 3, 1, sx * 13, 17, front - 0.5)
	end
	k:block(deep, 17, 1.8, 1.6, 0, 10.9, front - 0.8)
	k:block(shade, 14, 0.9, 1.2, 0, 12.2, front - 0.6)
	for i = -2, 2 do
		k:block(P.cream, 1.8, 1.4, 1, i * 2.3, 9.3, front + T / 2, 0, { smooth = true })
	end
	for _, c in { { -20, 14, 30 }, { 18, 8, -25 }, { -6, 31, 60 } } do
		k:block(deep, 0.4, 5, 0.3, c[1], c[2], front - 0.2, 0, { roll = c[3], smooth = true })
	end
	-- buried: sand heaped against the shell, a gap left before the mouth
	for _, sx in { -1, 1 } do
		k:wedge(P.sand.l, 20, 6, 10, sx * 18, 3, front - 5, 0)
		k:wedge(P.sand.l, D + 8, 8, 12, sx * (W / 2 + 9.6), 4, 0, if sx < 0 then 90 else -90)
	end
	k:wedge(P.sand.l, W + 8, 8, 12, 0, 4, D / 2 + 6, 180)
	-- inside: a carpet to the dais, four striped columns, torches, a glyph band round the walls
	k:block(P.madder.m, 6, 0.1, 30, 0, 0.65, -4, 0, { smooth = true })
	for _, sx in { -1, 1 } do
		k:block(gold, 0.5, 0.12, 30, sx * 3.25, 0.66, -4, 0, { smooth = true })
	end
	for _, sx in { -1, 1 } do
		for _, z in { -12, 1 } do
			local x = sx * 12
			k:chamfer(P.stone.l, 3.6, 1, 3.6, x, 0.6, z, 0.3)
			k:block(face, 3, 17.4, 3, x, 1.6 + 8.7, z)
			k:block(blue, 3.3, 1.2, 3.3, x, 5, z)
			k:block(gold, 3.3, 0.6, 3.3, x, 6, z)
			k:block(blue, 3.3, 1.2, 3.3, x, 15, z)
			k:block(gold, 3.8, 1, 3.8, x, 19.5, z)
		end
	end
	local inX, inZ = W / 2 - T, D / 2 - T
	for _, sx in { -1, 1 } do
		k:block(blue, 0.2, 1, D - 2 * T - 0.4, sx * (inX - 0.1), 11, 0, 0, { smooth = true })
		k:block(gold, 0.2, 0.4, D - 2 * T - 0.4, sx * (inX - 0.1), 12, 0, 0, { smooth = true })
		for i = 0, 7 do
			k:block(P.ink, 0.2, 1.2, 0.8, sx * (inX - 0.12), 13.6, -17 + i * 4.6, 0, { smooth = true, roll = (i % 3) * 30 })
		end
	end
	local function torch(x, z, yaw)
		k:block(P.ink, 0.6, 0.6, 1.4, x, 7.4, z, yaw)
		k:cylV(P.ink, 0.8, 1.1, x, 7.7, z)
		k:neon(P.flame, 0.8, 1, 0.8, x, 8.9, z, 30, { nc = true, name = "Torch" })
	end
	torch(-18, -inZ + 0.8, 0)
	torch(18, -inZ + 0.8, 0)
	for _, sx in { -1, 1 } do
		torch(sx * (inX - 0.8), -6, 90)
		torch(sx * (inX - 0.8), 10, 90)
	end
	-- the dais: two steps, the golden coffin, a jackal-headed guardian on each side
	k:block(P.stone.l, 32, 1, 10, 0, 1.1, inZ - 5)
	k:block(P.stone.l, 24, 1, 7, 0, 2.1, inZ - 3.5)
	k:block(gold, 4.4, 2.4, 9, 0, 3.8, inZ - 3.6)
	k:block(blue, 4.8, 0.6, 9.4, 0, 5.3, inZ - 3.6)
	k:block(goldL, 2.6, 0.6, 2.4, 0, 5.9, inZ - 7)
	for i = 0, 3 do
		k:block(if i % 2 == 0 then gold else blue, 4.9, 0.3, 0.6, 0, 5.75, inZ - 5.6 + i * 1.6, 0, { smooth = true })
	end
	for _, sx in { -1, 1 } do
		local x, z = sx * 9.5, inZ - 3
		k:chamfer(P.stone.l, 3, 1, 3, x, 2.6, z, 0.3)
		for _, lx in { -0.5, 0.5 } do
			k:block(P.ink, 0.8, 5, 1, x + lx, 6.1, z)
		end
		k:block(P.ink, 2.4, 3.6, 1.4, x, 10.4, z)
		k:block(gold, 2.6, 0.8, 1.6, x, 12, z)
		k:block(P.ink, 1.6, 1.8, 1.8, x, 13.3, z - 0.2)
		k:block(P.ink, 0.8, 0.8, 1.4, x, 13, z - 1.6)
		for _, ex in { -0.5, 0.5 } do
			k:wedge(P.ink, 0.4, 1.6, 0.6, x + ex, 15, z, 180)
		end
		k:neon(P.gold, 0.3, 0.2, 0.1, x - 0.4, 13.6, z - 1.15, 0, { nc = true })
		k:neon(P.gold, 0.3, 0.2, 0.1, x + 0.4, 13.6, z - 1.15, 0, { nc = true })
		k:block(gold, 0.3, 7, 0.3, x + sx * 1.6, 8.5, z - 0.6)
	end
	chest(k, 0, 2.6, inZ - 9, 180)
	-- side alcoves of treasure, a chest in each
	for _, sx in { -1, 1 } do
		local x = sx * (inX - 3)
		chest(k, x, 0.6, 4, sx * 90)
		for i = 0, 5 do
			k:block(if i % 2 == 0 then goldL else gold, 1.2, 0.5, 0.8, x - sx * 0.4 + (i % 3) * 0.7, 0.85 + (i // 3) * 0.5, 8 + (i % 2) * 0.6, i * 25, { smooth = true })
		end
		k:merge(C.pot(P.bronze, P.brass.m, 1.4), x, 0.6, 0.6)
		k:merge(C.pot(P.madder.d, P.saffron.m, 1), x - sx * 0.6, 0.6, -1.6)
	end
	k:merge(skull(1), -6, 0.6, -14, 40)
	k:merge(skull(2), 9, 0.6, -6, -70)
	-- where the den's jackals and raiders wait
	for _, g in { { -7, -8, "Jackal" }, { 7, -4, "Jackal" }, { 0, 6, "Jackal" }, { -16, 6, "Raider" }, { 16, -6, "Raider" }, { 0, 10, "Raider" } } do
		k:anchor("Guard", g[1], 1, g[2], 0, { Role = g[3] })
	end
	k:anchor("Loot", -inX + 2, 0.8, -14, 0, { Tier = 2 })
	k:anchor("Loot", inX - 2, 0.8, -14, 0, { Tier = 2 })
	-- outside: his hand reaching out of the sand, the crook half buried
	local hx, hz = -W / 2 - 18, -8
	k:block(face, 8, 7, 5, hx, 3.5, hz, 15, { roll = -8 })
	for i = 0, 3 do
		k:block(face, 1.7, 6, 1.9, hx - 2.7 + i * 1.8, 9.6 + (if i == 1 or i == 2 then 0.8 else 0), hz + 0.4, 15, { roll = -8 })
	end
	k:block(face, 1.8, 4, 1.9, hx + 5, 6, hz, 15, { roll = -55 })
	k:block(gold, 6, 0.8, 0.9, hx, 6, hz - 2.3, 15)
	for i = 0, 5 do
		k:cylX(if i % 2 == 0 then gold else blue, 2.4, 1, W / 2 + 14 + i * 2.3, 0.4, -14 - i * 0.6, -15)
	end
	k:block(gold, 1, 3.6, 1, W / 2 + 12.6, 1.4, -13, 0, { roll = 40 })
	return k
end

-- EASTER EGG: a snowman in the desert, half melted: hat, scarf, carrot, a puddle round him; a gift box at his feet
local function snowman(_v)
	local k = Kit.prop("Snowman")
	k:block(P.water, 7, 0.1, 6, 0.4, 0.05, 0.2, 10, { smooth = true })
	k:ball(P.white, 4.6, 0, 1.6, 0)
	k:ball(P.white, 3.4, 0.1, 4.6, 0)
	k:ball(P.white, 2.4, 0.15, 6.9, 0)
	k:cylV(P.ink, 0.25, 2.4, 0.15, 7.9, 0)
	k:cylV(P.ink, 1.8, 1.5, 0.15, 8.1, 0)
	k:cylV(P.madder.m, 0.3, 1.56, 0.15, 8.3, 0)
	k:block(P.madder.m, 2.8, 0.6, 2.8, 0.1, 5.9, 0, 0, { smooth = true })
	k:block(P.madder.m, 0.7, 2, 0.3, 0.8, 4.9, -1.45, 0, { smooth = true, roll = 8 })
	k:wedge(P.saffron.m, 0.4, 0.4, 1.4, 0.15, 6.9, -1.7, 0, { pitch = 90 })
	for _, sx in { -1, 1 } do
		k:ball(P.ink, 0.35, 0.15 + sx * 0.45, 7.3, -1.08)
		k:block(P.wood.d, 0.2, 0.2, 3, sx * 2.3, 5, 0, 90, { roll = sx * 30 })
	end
	for i = 0, 2 do
		k:ball(P.ink, 0.3, 0.1, 3.9 + i * 0.6, -1.62 + math.abs(i - 1) * 0.06)
	end
	k:block(P.cobalt.m, 2, 1.6, 2, 2.6, 0.8, -2, 20, { smooth = true })
	k:block(P.gold, 2.06, 0.35, 0.4, 2.6, 0.8, -2, 20, { smooth = true })
	k:anchor("Loot", 2.6, 1.8, -2, 0, { Tier = 2 })
	return k
end

local VARIANT = {
	Watchtower = watchtower,
	Tomb = tomb,
	NomadCamp = nomadCamp,
	Stones = stones,
	SandKing = sandKing,
	Snowman = snowman,
	House = house,
	Ruin = ruin,
	Tent = tent,
	Shed = shed,
	Hamlet = hamlet,
	Wreck = wreck,
	Fallen = fallen,
	Bush = bush,
	Thorns = thorns,
	Rock = rock,
	Cactus = cactus,
	Skull = skull,
	Cairn = cairn,
	Dune = dune,
	Grove = grove,
}
local VARIANTS = { Watchtower = 2, Tomb = 2, NomadCamp = 2, Stones = 2, SandKing = 1, Snowman = 1, House = 3, Ruin = 2, Tent = 3, Shed = 2, Hamlet = 2, Wreck = 2, Fallen = 2, Bush = 3, Thorns = 2, Rock = 3, Cactus = 3, Skull = 2, Cairn = 2, Dune = 3, Grove = 3 }
-- no collisions at all (soft clutter, far dunes)
local NO_COLLIDE = { Bush = true, Thorns = true, Skull = true, Dune = true }
-- camels walk through these whole (small roadside clutter) and through any low, small part of the others
local CAMEL_PASS = { Rock = true, Cairn = true, Wreck = true, Cactus = true, Fallen = true }
local PASS = "CamelPass"
local SIGNS = { WellOasis = "WELL OASIS", MarketOasis = "MARKET OASIS", MillOasis = "MILL OASIS" }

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
			if foot < 3 and d.Size.Y < 3 then
				d.CastShadow = false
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
	for _, kind in { "StartCamp", "WellOasis", "MarketOasis", "MillOasis", "City" } do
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
	folder:SetAttribute("Title", Region.TITLE)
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
