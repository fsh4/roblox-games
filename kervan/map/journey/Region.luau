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

-- MILL OASIS (v49, after the norias of Hama): a stream runs from a spring pond past a stone weir to a great wooden
-- noria. The wheel lifts the water in boxes on its rim and pours it into a stone aqueduct on tall arches that carries
-- it to a cistern tower beside the domed mill. A village square with a well and the trader's stall lies across a
-- footbridge, four houses round it, a dovecote tower and walled date gardens behind. Front -Z faces the road.
local function noria(k, x, y, z, r)
	local hub = CFrame.new(x, y, z) * CFrame.Angles(0, rad(90), 0)
	local n = 16
	local seg = 2 * r * math.sin(math.pi / n) * 1.08
	k:raw("Cylinder", Vector3.new(4.4, 2.2, 2.2), hub, P.wood.d)
	k:raw("Cylinder", Vector3.new(5.6, 1.1, 1.1), hub, P.stone.d)
	for _, side in { -1.3, 1.3 } do
		local plane = CFrame.new(x, y, z + side)
		for i = 0, n - 1 do
			local a = rad(i * 360 / n)
			k:raw("Block", Vector3.new(seg, 0.7, 0.5), plane * CFrame.Angles(0, 0, a) * CFrame.new(0, r, 0), P.wood.m)
		end
		for i = 0, 5 do
			k:raw("Block", Vector3.new(0.45, 2 * r, 0.45), plane * CFrame.Angles(0, 0, rad(i * 30)), P.wood.d)
		end
	end
	for i = 0, n - 1 do
		local a = rad(i * 360 / n + 180 / n)
		local at = CFrame.new(x, y, z) * CFrame.Angles(0, 0, a)
		k:raw("Block", Vector3.new(1.3, 1.1, 3.0), at * CFrame.new(0, r + 0.5, 0), if i % 2 == 0 then P.wood.l else P.wood.ml)
	end
end

local function aqueduct(k, x, z0, z1, top)
	local bay = 8
	local n = math.floor((z1 - z0) / bay)
	for i = 0, n do
		local z = z0 + i * bay
		k:chamfer(P.stone.md, 3.6, 1.2, 3.2, x, 0, z, 0.3)
		k:block(P.stone.m, 3, top - 3, 2.4, x, (top - 3) / 2, z)
		k:block(P.stone.ml, 3.3, 0.5, 2.7, x, top * 0.45, z)
		if i < n then
			local mid = z + bay / 2
			k:block(P.stone.m, 3, 2.2, bay - 2.4, x, top - 1.9, mid)
			for _, s in { -1, 1 } do
				k:wedge(P.stone.m, 3, 1.6, 1.6, x, top - 3.8, mid + s * (bay / 2 - 2), if s < 0 then 180 else 0)
			end
		end
	end
	local len = n * bay
	local mz = z0 + len / 2
	k:block(P.stone.ml, 4, 0.8, len + 2.4, x, top - 0.4, mz)
	for _, s in { -1, 1 } do
		k:block(P.stone.l, 0.6, 1, len + 2.4, x + s * 1.7, top + 0.5, mz)
	end
	k:block(P.water, 2.6, 0.3, len + 2.4, x, top + 0.15, mz, 0, { smooth = true, name = "Water" })
end

local function dovecote(k, x, z)
	k:cylV(P.stone.md, 1, 14, x, 0, z)
	k:cylV(P.adobe.l, 15, 12, x, 1, z)
	k:cylV(P.cream, 1.2, 12.6, x, 9, z)
	k:cylV(P.adobe.ml, 1.4, 13, x, 16, z)
	for ring = 0, 1 do
		local y = 5 + ring * 4.4
		for i = 0, 9 do
			local a = rad(i * 36 + ring * 18)
			k:block(P.ink, 0.9, 1.1, 0.3, x + sin(a) * 6.02, y, z + cos(a) * 6.02, math.deg(a))
		end
	end
	for i = 0, 9 do
		local a = rad(i * 36)
		k:block(P.adobe.ml, 1.6, 1.6, 1.6, x + sin(a) * 5.8, 18.2, z + cos(a) * 5.8, math.deg(a))
	end
	k:ball(P.teal.m, 7, x, 17.4, z)
	k:block(P.wood.d, 2.8, 4.6, 0.6, x, 3.3, z - 5.9)
	k:block(P.adobe.ml, 3.6, 0.6, 0.8, x, 5.9, z - 6)
end

function B.MillOasis()
	local k = Kit.prop("MillOasis")
	local rng = Rng.new(3301)
	-- the stream: spring pond in the west, green banks, the canal east past the weir and the wheel
	O.waterGarden(k, -78, 0, 17, 12, 3310)
	O.blob(k, O.GRASS, 8, 0, 74, 13, O.H.grass, 3311, { ring = 7 })
	k:merge(J.canal(132, 9), 6, O.H.grass, 0, 90)
	k:block(P.stone.md, 1.8, 1.4, 12, 18, O.H.grass + 0.7, 0)
	k:block(P.water, 1.2, 0.3, 9, 19.4, O.H.grass + 0.55, 0, 0, { smooth = true, name = "Water", tr = 0.3 })
	-- the noria and its stone piers, the aqueduct from its top to the cistern tower by the mill
	local wx, wr = 34, 11
	noria(k, wx, wr + 0.4, 0, wr)
	for _, s in { -1, 1 } do
		k:block(P.stone.m, 2.6, wr + 2, 2.6, wx, (wr + 2) / 2, s * 4.2)
		k:block(P.stone.ml, 3.2, 0.8, 3.2, wx, wr + 2.4, s * 4.2)
	end
	local top = 2 * wr + 1
	k:block(P.stone.m, 6, top, 4, wx + 0.5, top / 2, 7.6)
	k:block(P.stone.ml, 6.6, 0.8, 4.6, wx + 0.5, top + 0.4, 7.6)
	k:block(P.wood.m, 3, 0.4, 3.4, wx, top - 0.2, 4.4)
	aqueduct(k, wx + 0.5, 12, 68, top)
	local cx, cz = wx + 0.5, 74
	k:block(P.stone.m, 9, top + 2, 9, cx, (top + 2) / 2, cz)
	k:block(P.teal.m, 9.4, 1, 9.4, cx, top - 2, cz)
	k:block(P.stone.ml, 10, 0.8, 10, cx, top + 2.4, cz)
	for _, a in { 0, 90, 180, 270 } do
		local ar = rad(a)
		k:block(P.stone.ml, 2, 1.6, 2, cx + sin(ar) * 4, top + 3.6, cz + cos(ar) * 4)
	end
	k:block(P.water, 7.4, 0.3, 7.4, cx, top + 2.9, cz, 0, { smooth = true, name = "Water" })
	k:block(P.stone.ml, 1.2, 0.6, 5, cx + 5.4, 6, cz - 1, 0)
	k:block(P.water, 0.8, 5.8, 0.8, cx + 6, 3, cz - 2.8, 0, { smooth = true, tr = 0.35 })
	k:cylV(P.stone.md, 1, 6, cx + 6, 0, cz - 2.8)
	-- the mill: two storeys with a teal band and a dome, grain sacks and millstones at its door
	local mx, mz = 60, 76
	local mill = Kit.prop("Mill")
	Bd.shell(mill, { w = 20, d = 18, h = 13, wall = P.adobe.ml, band = P.teal.m, shutter = P.teal.m, door = 0, windows = 1 })
	local roof = Bd.PLINTH + 13 + 0.8
	mill:octo(P.adobe.l, 3, 12, 0, roof, 0)
	mill:octo(P.teal.d, 0.8, 12.4, 0, roof + 2.2, 0)
	mill:ball(P.teal.m, 11, 0, roof + 3, 0)
	mill:cylV(P.brass.m, 1.8, 0.6, 0, roof + 8.2, 0)
	mill:ball(P.brass.l, 1.2, 0, roof + 10.2, 0)
	Bd.furnish(mill, 20, 18, Bd.PLINTH, rng, P.teal.m)
	chest(mill, 0, 0.7, 4, 180)
	k:merge(mill, mx, 0, mz, 0)
	for i, at in { { mx - 8, mz - 13 }, { mx + 7, mz - 13 } } do
		k:cylV(P.stone.l, 0.9, 4.2, at[1], 0, at[2])
		k:cylV(P.stone.m, 0.5, 1, at[1], 0.9, at[2])
		k:merge(C.sack(if i == 1 then P.saffron.m else P.cream), at[1] + 2.6, 0, at[2] - 1)
	end
	k:merge(C.barrel(), mx + 11, 0, mz - 8)
	k:anchor("Loot", mx - 4, 0.6, mz - 14, 0, { Tier = 1 })
	-- haystacks of camel fodder under a lean-to by the mill
	for _, p in { { 82, 60 }, { 88, 70 }, { 80, 80 } } do
		k:cylV(P.saffron.l, 2.8, 5, p[1], 0, p[2])
		k:cylV(P.saffron.m, 1.4, 3.4, p[1], 2.8, p[2])
		k:ball(P.saffron.l, 2.6, p[1], 4.3, p[2])
	end
	k:anchor("Loot", 84, 0.6, 66, 0, { Tier = 1 })
	-- the way in: from the road over the footbridge to the square
	O.path(k, { { 6, -114 }, { 6, -9 } }, 6)
	k:merge(J.bridge(14, 6), 6, O.H.grass, 0, 90)
	O.path(k, { { 6, 9 }, { -6, 26 }, { -22, 34 } }, 6)
	O.path(k, { { -6, 26 }, { 26, 30 }, { 48, 64 } }, 4.5)
	-- the square: paving, the well, the trader's stall facing the way in, benches and lamps
	local qx, qz = -30, 48
	k:cylV(P.stone.m, O.H.plaza, 34, qx, 0, qz)
	k:cylV(P.stone.l, O.H.plaza + 0.02, 27, qx, 0, qz)
	k:merge(J.well(), qx, O.H.plaza, qz + 4)
	k:anchor("RestPoint", qx + 6, 0.5, qz + 4, 0, {})
	stall(k, qx, qz - 11, 0, P.teal.m, P.cream, "fruit", true)
	k:anchor("TraderPoint", qx, O.H.plaza, qz - 9.8, 0, { Trader = "MillOasis" })
	stall(k, qx - 13, qz - 6, 30, P.saffron.m, P.cream, "pots", false)
	O.lamp(k, qx + 12, qz - 10, C)
	O.lamp(k, qx - 14, qz + 12, C)
	k:merge(C.crate(31), qx + 10, O.H.plaza, qz + 6)
	k:merge(C.sack(P.saffron.m), qx + 12, O.H.plaza, qz + 8)
	k:anchor("Loot", qx + 11, O.H.plaza + 0.6, qz + 2, 0, { Tier = 1 })
	trough(k, qx - 9, qz + 12, 90)
	O.grove(k, qx + 14, qz + 16, 1, 2, 3390)
	O.grove(k, qx - 16, qz - 2, 1, 2, 3391)
	-- three houses round the square, each on a yard with a path to its door
	local houses = { { -68, 40, 1, true }, { -62, 86, 1, false }, { -20, 92, 1, true } }
	for i, h in houses do
		O.yard(k, h[1], h[2], 16, 14, 3350 + i)
		local door = placeHouse(k, h[3], 3360 + i, h[1], h[2], qx, qz, h[4], { w = 18, d = 16 })
		O.path(k, { door, { qx + (door[1] - qx) * 0.45, qz + (door[2] - qz) * 0.45 } }, 4)
	end
	k:anchor("Loot", -52, 0.6, 62, 0, { Tier = 1 })
	-- the dovecote across the stream, a walled date garden behind the mill
	dovecote(k, 74, 26)
	k:anchor("Loot", 74, 0.6, 18, 0, { Tier = 1 })
	O.blob(k, O.GRASS, 74, 100, 24, 10, O.H.grass, 3370, { ring = 6 })
	O.grove(k, 74, 100, 2, 8, 3371)
	k:merge(J.wall(30, 2, 3374), 74, 0, 88)
	-- palms along the water and round the pond
	O.grove(k, -58, -20, 1, 4, 3380)
	O.grove(k, 52, -18, 2, 6, 3382)
	k:merge(J.well(), 26, 0, -48)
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

-- v49 cacti, chunky LihFolk style: a thick trunk with darker ribs and cream spine dots, arms that elbow out and
-- up, a flowering crown, and pebbles round the foot. Variant 3 is a prickly pear beside a barrel cactus.
local function spines(k, x, y0, y1, z, step)
	local y = y0
	while y <= y1 do
		k:block(P.cream, 0.16, 0.16, 0.16, x, y, z, 0, { nc = true })
		y += step
	end
end

local function ribbedTrunk(k, h, d, x, y, z)
	local gl, gd = P.palm.l, P.palm.m
	k:cylV(gl, h, d, x, y, z)
	k:ball(gl, d, x, y + h, z)
	for i = 0, 7 do
		local a = rad(i * 45 + 22.5)
		local rx, rz = sin(a) * d / 2, cos(a) * d / 2
		k:block(gd, 0.22, h - 0.4, 0.22, x + rx, y + h / 2, z + rz, 0, { smooth = true, nc = true })
		if i % 2 == 0 then
			spines(k, x + sin(a) * (d / 2 + 0.1), y + 0.8, y + h - 0.6, z + cos(a) * (d / 2 + 0.1), 1.3)
		end
	end
end

local function saguaroArm(k, side, y, out, up, d)
	local g, gl = P.palm.l, P.palm.l
	local ad = d * 0.7
	local x0 = side * (d / 2 + out / 2 - 0.1)
	k:cylX(g, out, ad, x0, y, 0, 0)
	local xe = side * (d / 2 + out - 0.1)
	k:ball(g, ad * 1.05, xe, y, 0)
	k:cylV(g, up, ad, xe, y, 0)
	k:ball(gl, ad, xe, y + up, 0)
	spines(k, xe + side * (ad / 2 + 0.08), y + 0.6, y + up - 0.3, 0, 1.1)
	k:ball(P.madder.l, 0.42, xe, y + up + ad * 0.45, 0)
end

-- a few half-buried pebbles at the foot
local function sandMound(k, r)
	for i = 0, 3 do
		local a = rad(i * 95 + 20)
		k:ball(P.sand.d, 0.6 + (i % 2) * 0.3, sin(a) * r, 0.05, cos(a) * r)
	end
end

local function cactus(v)
	local k = Kit.prop("Cactus")
	local rng = Rng.new(600 + v)
	local g, gl, gd = P.palm.m, P.palm.l, P.palm.d
	if v == 3 then
		-- prickly pear: round paddles stacked at angles with spine dots and pink fruit; a barrel cactus beside it
		sandMound(k, 3.2)
		local pads = { { 0, 1.2, 0, 0, 0 }, { -1.0, 2.8, 0.1, 25, -30 }, { 1.0, 2.7, -0.1, -20, 30 }, { -1.7, 4.1, 0.2, 10, -50 }, { 0.3, 4.3, 0, -15, 10 }, { 1.8, 3.9, -0.2, 40, 55 } }
		for i, pd in pads do
			local cf = Kit.cf(pd[1], pd[2], pd[3], pd[4], 0, pd[5]) * CFrame.Angles(0, rad(90), 0)
			k:raw("Cylinder", Vector3.new(0.6, 2.3, 2.3), cf, if i % 2 == 0 then gl else g)
			k:block(P.cream, 0.16, 0.16, 0.8, pd[1] + 0.4, pd[2] + 0.4, pd[3], pd[4], { nc = true })
			k:block(P.cream, 0.16, 0.16, 0.8, pd[1] - 0.4, pd[2] - 0.3, pd[3], pd[4], { nc = true })
		end
		for _, f in { { -2.2, 5.2 }, { 0.3, 5.5 }, { 2.5, 4.9 } } do
			k:ball(P.madder.l, 0.6, f[1], f[2], 0)
		end
		-- barrel cactus: squat and ribbed, a ring of yellow flowers on top
		k:cylV(g, 2.0, 2.6, 3.6, 0, 1.4)
		k:ball(gl, 2.6, 3.6, 2.0, 1.4)
		for i = 0, 9 do
			local a = rad(i * 36)
			k:block(gd, 0.16, 1.9, 0.16, 3.6 + sin(a) * 1.3, 1.1, 1.4 + cos(a) * 1.3, 0, { smooth = true, nc = true })
			if i % 2 == 0 then
				k:ball(P.saffron.l, 0.55, 3.6 + sin(a) * 0.6, 3.15, 1.4 + cos(a) * 0.6)
			end
		end
		k:merge(J.rock(611, 0.6), -2.8, 0, 1.8)
		return k
	end
	-- saguaro: a thick ribbed trunk, two or three arms, a flowering crown
	local h = if v == 1 then 8 else 11
	local d = if v == 1 then 2.4 else 2.8
	sandMound(k, d + 0.6)
	ribbedTrunk(k, h, d, 0, 0, 0)
	saguaroArm(k, 1, h * 0.42, 1.5, h * 0.28, d)
	saguaroArm(k, -1, h * (if v == 1 then 0.58 else 0.36), 1.3, h * 0.22, d)
	if v == 2 then
		local f = Kit.prop("Arm")
		saguaroArm(f, 1, h * 0.62, 1.1, h * 0.17, d)
		k:merge(f, 0, 0, 0, 90)
	end
	for _, o in { { 0.5, 0.3, P.cream }, { -0.5, 0.2, P.madder.l }, { 0, -0.55, P.saffron.l } } do
		k:ball(o[3], 0.55, o[1], h + d * 0.4, o[2])
	end
	k:merge(J.rock(620 + v, 0.5), d + 1.4, 0, -1, rng:range(0, 90))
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

-- v40 an old watchtower, set far out from the road: stone footings and four timber legs braced with crosses, a
-- wide plank deck with a parapet (a gap at the ladder), a tall striped canopy on posts with room to stand under it,
-- a pitched cloth roof and a pennant; a climbable ladder up the front, a chest, crates and a barrel under the deck
local function watchtower(v)
	local k = Kit.prop("Watchtower")
	local h = if v == 1 then 14 else 17
	local L, D = 4.6, 6.4
	local cloth = if v == 1 then P.madder.m else P.cobalt.m
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			k:chamfer(P.stone.d, 3, 1.2, 3, sx * L, 0, sz * L, 0.35)
			k:block(P.stone.md, 2.2, 1.4, 2.2, sx * L, 1.9, sz * L)
			k:block(P.wood.d, 1.3, h - 2.6, 1.3, sx * L, 2.6 + (h - 2.6) / 2, sz * L)
			k:block(P.wood.m, 1.5, 0.4, 1.5, sx * L, h - 0.6, sz * L)
		end
	end
	-- X braces on every side, two storeys
	local span = 2 * L
	for _, y0 in { 3, 3 + (h - 3) / 2 } do
		local hh = (h - 3) / 2
		local len = math.sqrt(span * span + hh * hh)
		local ang = math.deg(math.atan2(hh, span))
		for _, sz in { -1, 1 } do
			k:block(P.wood.m, len, 0.4, 0.4, 0, y0 + hh / 2, sz * L, 0, { roll = ang })
			k:block(P.wood.m, len, 0.4, 0.4, 0, y0 + hh / 2, sz * L, 0, { roll = -ang })
		end
		for _, sx in { -1, 1 } do
			k:block(P.wood.m, len, 0.4, 0.4, sx * L, y0 + hh / 2, 0, 90, { roll = ang })
			k:block(P.wood.m, len, 0.4, 0.4, sx * L, y0 + hh / 2, 0, 90, { roll = -ang })
		end
		k:block(P.wood.d, span + 1.3, 0.5, 0.5, 0, y0 + hh, -L)
		k:block(P.wood.d, span + 1.3, 0.5, 0.5, 0, y0 + hh, L)
	end
	-- the deck: planks with darker seams and a beam round the edge
	k:block(P.wood.m, 2 * D, 0.7, 2 * D, 0, h + 0.05, 0)
	for i = -2, 2 do
		k:block(P.wood.d, 2 * D - 0.2, 0.06, 0.12, 0, h + 0.42, i * 2.4, 0, { smooth = true })
	end
	k:block(P.wood.d, 2 * D + 0.4, 0.5, 0.5, 0, h - 0.4, -D)
	k:block(P.wood.d, 2 * D + 0.4, 0.5, 0.5, 0, h - 0.4, D)
	-- the parapet: three closed sides, the front open where the ladder comes up
	local rail = h + 0.4
	k:block(P.wood.d, 2 * D, 1.8, 0.4, 0, rail + 0.9, D - 0.2)
	for _, sx in { -1, 1 } do
		k:block(P.wood.d, 0.4, 1.8, 2 * D - 0.4, sx * (D - 0.2), rail + 0.9, 0)
		k:block(P.wood.d, D - 1.6, 1.8, 0.4, sx * (D + 1.6) / 2, rail + 0.9, -D + 0.2)
	end
	k:block(P.wood.l, 2 * D + 0.3, 0.25, 0.6, 0, rail + 1.9, D - 0.2)
	for _, sx in { -1, 1 } do
		k:block(P.wood.l, 0.6, 0.25, 2 * D + 0.3, sx * (D - 0.2), rail + 1.9, 0)
		k:block(P.wood.l, D - 1.6, 0.25, 0.6, sx * (D + 1.6) / 2, rail + 1.9, -D + 0.2)
	end
	-- the canopy: four posts, a striped valance and a pitched cloth roof high enough to stand under
	local top = rail + 8.5
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			k:block(P.wood.d, 0.55, top - rail, 0.55, sx * (D - 0.5), rail + (top - rail) / 2, sz * (D - 0.5))
		end
	end
	for _, sz in { -1, 1 } do
		k:block(P.wood.d, 2 * D, 0.45, 0.45, 0, top, sz * (D - 0.5))
	end
	for i = 0, 5 do
		local col = if i % 2 == 0 then cloth else P.cream
		local w = (2 * D + 0.6) / 6
		for _, sz in { -1, 1 } do
			k:block(col, w, 1.0, 0.12, -D - 0.3 + w * (i + 0.5), top - 0.6, sz * (D + 0.05), 0, { smooth = true })
		end
	end
	k:gable(cloth, 2 * D + 0.8, 2 * D + 0.8, 3, 0, top + 0.25, 0, 90, P.wood.d)
	k:block(P.wood.d, 0.3, 4.2, 0.3, 0, top + 3.2, 0)
	k:wedge(cloth, 0.1, 1.2, 2.6, 0, top + 4.6, 1.3, 0, { smooth = true })
	-- the ladder up the front, rungs on two rails, a truss behind them to climb
	local lz = -D - 0.9
	for _, sx in { -1, 1 } do
		k:block(P.wood.d, 0.35, h + 2.2, 0.35, sx * 1.15, (h + 2.2) / 2, lz)
	end
	for i = 1, math.floor((h + 1) / 1.2) do
		k:block(P.wood.m, 2.3, 0.22, 0.26, 0, i * 1.2, lz)
	end
	k:raw("Truss", Vector3.new(2, h + 1, 2), CFrame.new(0, (h + 1) / 2, lz + 0.2), P.wood.d, { tr = 1, name = "Ladder" })
	k:merge(C.crate(4100 + v), 2.4, 0, 2.2, 12)
	k:merge(C.crate(4200 + v), 2.6, 1.5, 2.1, -8)
	k:merge(C.barrel(), -2.6, 0, 2.4)
	k:merge(C.lantern(1, 1), D - 0.6, rail + 6, -D + 0.6)
	chest(k, 0, 0.7, -1.2, 180)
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

-- SECRET: the Sand King. After the old photographs of the Great Sphinx buried to the neck (Frith, 1858): a giant
-- stone pharaoh's head in a nemes headcloth rises out of a great dune far from the road, his nose broken off, the
-- paint of the headcloth faded, sand drifting over his crown. The dune is his buried body. Looters dug a tunnel into
-- its side, shored with timber; it winds through the sand to his tomb hall: painted columns, a starry ceiling, the
-- gilded coffin on its dais between two jackal statues, gold and three chests. Jackals and raiders now keep it
-- (SecretService wakes them as you come near). LihFolk build: chunky stepped blocks, muted weathered stone.
local function sandKing(_v)
	local k = Kit.prop("SandKing")
	local stone, shade, deep, fresh = P.sand.m, P.stone.m, P.stone.d, P.sand.l
	local nemesA, nemesB, gold = P.cobalt.md, P.sand.l, P.brass.m
	local dune, duneL = P.sand.m, P.sand.l
	local timber, timberD = P.wood.m, P.wood.d

	-- the dune: three stepped rings round a hollow (x +-58, z -63..58), sand slopes on every step
	local IX, IF, IB = 58, -63, 58
	local tiers = { { 0, 10, 80, -85, 80 }, { 10, 18, 72, -77, 72 }, { 18, 24.5, 64, -69, 64 } }
	local gap = { -35, -25 }
	for ti, t in tiers do
		local y0, y1, ox, of, ob = t[1], t[2], t[3], t[4], t[5]
		local h, yc = y1 - y0, (y0 + y1) / 2
		if ti == 1 then
			k:box(dune, -ox, y0, of, gap[1], y1, IF)
			k:box(dune, gap[2], y0, of, ox, y1, IF)
		else
			k:box(dune, -ox, y0, of, ox, y1, IF)
		end
		k:box(dune, -ox, y0, IB, ox, y1, ob)
		k:box(dune, -ox, y0, IF, -IX, y1, IB)
		k:box(dune, IX, y0, IF, ox, y1, IB)
		-- the slope in front of this ring's face: run 8-10, as high as the ring
		local run = if ti == 1 then 10 else 8
		local function skirt(x0, x1)
			k:wedge(duneL, x1 - x0, h, run, (x0 + x1) / 2, yc, of - run / 2, 0)
		end
		if ti == 1 then
			skirt(-ox, gap[1])
			skirt(gap[2], ox)
		else
			skirt(-ox, ox)
		end
		k:wedge(duneL, ox * 2, h, run, 0, yc, ob + run / 2, 180)
		k:wedge(duneL, ob - of, h, run, -ox - run / 2, yc, (of + ob) / 2, 90)
		k:wedge(duneL, ob - of, h, run, ox + run / 2, yc, (of + ob) / 2, -90)
	end
	k:box(dune, -IX, 22, IF, IX, 24.5, IB)
	-- low ripples of sand over the top of the buried body
	for _, d in { { -38, -30, 30, 16, 2.2, 0 }, { 40, -20, 26, 14, 1.8, 180 }, { -30, 30, 34, 18, 2.4, 180 }, { 36, 40, 30, 14, 2, 0 } } do
		k:wedge(duneL, d[3], d[5], d[4], d[1], 24.5 + d[5] / 2, d[2], d[6])
	end

	-- the head: face front at z = F, sitting on the dune top (y 24.5), facing the road
	local F, B = -60, 24.5
	k:box(stone, -17, B, F, 17, 64.5, -24)
	for _, sx in { -1, 1 } do
		k:block(shade, 4.2, 38, 4.2, sx * 16.4, B + 19.5, F + 1.6, 45)
		-- jaw lines down to the chin
		k:block(stone, 4, 9, 10, sx * 12.8, B + 7.5, F + 4.5, sx * 32)
	end
	-- the nemes: a brow band, a crown in two steps with a bevel, the striped wings flaring to the shoulders
	k:block(nemesB, 37, 4, 1.6, 0, 60.5, F - 0.7)
	k:block(nemesA, 37.4, 0.8, 1.7, 0, 58.7, F - 0.75)
	k:box(nemesB, -22, 64.5, F - 1, 22, 72.5, -22)
	for i = -5, 5 do
		k:block(nemesA, 2, 8.1, 0.5, i * 4, 68.5, F - 1.2)
	end
	k:box(nemesB, -19, 72.5, F + 2, 19, 77.5, -24)
	k:bevelTop(nemesB, 34, 28, 0, 77.5, (F + 2 - 24) / 2, 2)
	for _, sx in { -1, 1 } do
		for i = 0, 7 do
			local w = 13 - i * 1.0
			k:block(if i % 2 == 0 then nemesA else nemesB, w, 4.3, 28, sx * (17 + w / 2), 30 + i * 4.3 + 2.15, -42)
		end
		-- the lappets falling in front of the shoulders
		for i = 0, 4 do
			k:block(if i % 2 == 0 then nemesB else nemesA, 7, 4.3, 3, sx * 21.5, B + i * 4.3 + 2.15, -57.5)
		end
		k:block(nemesB, 7.4, 1.4, 3.4, sx * 21.5, B + 22.2, -57.5)
		-- ears in front of the wings
		k:block(stone, 2.4, 8, 4.4, sx * 18.2, 49, -53)
		k:block(shade, 1, 5, 2.4, sx * 19, 49, -53.2)
	end
	-- the queue of the headcloth down the back, the buried back running off into the dune
	k:box(nemesB, -5, 38, -24, 5, 64.5, -19)
	k:box(stone, -15, B, -24, 15, 30.5, 46)
	k:bevelTop(stone, 30, 70, 0, 30.5, 11, 2.2)
	-- brows, eyes painted in kohl (dark, no glow), the nose broken off, lips, chin and the stump of the beard
	for _, sx in { -1, 1 } do
		local ex = sx * 8.2
		k:block(shade, 11.5, 1.8, 2.2, ex, 56, F - 0.9, 0, { roll = sx * -4 })
		k:block(shade, 10, 4.6, 0.6, ex, 52, F - 0.25)
		k:block(fresh, 7.4, 2.4, 0.5, ex, 51.9, F - 0.55)
		k:block(P.wood.d, 2.3, 2.3, 0.4, ex + sx * 0.4, 51.9, F - 0.85)
		k:block(stone, 8.6, 1.3, 0.9, ex, 53.6, F - 0.6)
		k:block(P.wood.d, 8.8, 0.45, 0.35, ex, 53, F - 1.12)
		k:block(P.wood.d, 4.6, 0.5, 0.35, ex + sx * 5.6, 51.2, F - 0.62, 0, { roll = sx * 12 })
		k:block(stone, 6.2, 1.2, 0.8, ex, 50.3, F - 0.5)
		-- the nostril wings either side of the broken nose
		k:block(stone, 2.2, 2.4, 1.6, sx * 3.2, 41.4, F - 0.8)
	end
	-- the nose: a narrow bridge widening down to a stump, its front a rough fresh break (lost long ago)
	k:block(stone, 3.4, 5.4, 1.6, 0, 48.4, F - 0.8)
	k:block(stone, 4.8, 5, 2.4, 0, 43.4, F - 1.2)
	k:block(fresh, 2.6, 2.4, 0.4, -0.6, 44.2, F - 2.45, 0, { pitch = -10, roll = 14 })
	k:block(fresh, 2.2, 2, 0.4, 0.9, 42.6, F - 2.45, 0, { pitch = 8, roll = -9 })
	k:block(deep, 1.1, 0.6, 0.3, -1.2, 41.1, F - 2.2)
	k:block(deep, 1.1, 0.6, 0.3, 1.2, 41.1, F - 2.2)
	-- calm lips with a faint smile, a rounded chin, the stump of the royal beard
	k:block(stone, 10, 1.4, 1.2, 0, 37.8, F - 0.6)
	k:block(shade, 10.6, 0.35, 0.9, 0, 36.9, F - 0.5)
	k:block(stone, 8.6, 1.6, 1.4, 0, 35.9, F - 0.7)
	for _, sx in { -1, 1 } do
		k:block(shade, 1.2, 0.35, 0.9, sx * 5.6, 37.3, F - 0.5, 0, { roll = sx * 25 })
	end
	k:block(stone, 10, 4, 1.2, 0, 31.8, F - 0.6)
	k:block(stone, 7, 2, 1.2, 0, 29.4, F - 0.6)
	k:block(fresh, 4.6, 3.6, 2.2, 0, 26.6, F - 1.1, 0, { roll = -6 })
	-- the cobra on the brow, its hood worn away
	k:block(nemesB, 2.4, 5.5, 1.8, 0, 61, F - 2.1)
	k:ball(gold, 2.2, 0, 64, F - 2.1)
	-- weathering: erosion grooves, chips out of the crown and wings
	for _, c in { { -12, 40, 8, 0.3 }, { 13, 46, -12, 0.3 }, { -4, 33, 20, 0.25 }, { 24, 40, 0, 0.35 }, { -25, 48, 5, 0.35 }, { 6, 57, -25, 0.25 } } do
		k:block(deep, c[4], 7, 0.3, c[1], c[2], if math.abs(c[1]) > 17 then -56.2 else F - 0.2, 0, { roll = c[3] })
	end
	for _, c in { { -20, 71, -0.5 }, { 15, 76, 1.5 }, { -26, 37, -14 } } do
		k:block(deep, 3, 2.4, 3, c[1], c[2], F + c[3])
	end
	-- sand drifting over the crown and banked against the neck
	k:wedge(duneL, 22, 3, 12, -4, B + 1.5, F - 6, 0)
	k:wedge(duneL, 14, 2.4, 10, 8, B + 1.2, F - 4, 0)
	k:wedge(duneL, 18, 2.4, 9, -3, 80.7, -36, 180)
	k:wedge(duneL, 12, 1.6, 8, 5, 80.3, -45, 0)

	-- the looters' tunnel: timber-shored cells, 8 wide, 9 high, winding from the dune's foot to the hall door
	local cells = { { -30, -80 }, { -30, -70 }, { -30, -60 }, { -30, -50 }, { -20, -50 }, { -10, -50 }, { 0, -50 }, { 0, -40 } }
	local has = {}
	for _, c in cells do
		has[c[1] .. "," .. c[2]] = true
	end
	local function open(x, z)
		return has[x .. "," .. z] or (x == -30 and z == -90) or (x == 0 and z == -30)
	end
	for i, c in cells do
		local x, z = c[1], c[2]
		k:block(P.sand.d, 10, 0.2, 10, x, 0.1, z)
		k:block(timberD, 10, 1, 10, x, 9.5, z)
		local alongZ = open(x, z - 10) or open(x, z + 10)
		for _, s in { { -10, 0 }, { 10, 0 }, { 0, -10 }, { 0, 10 } } do
			if not open(x + s[1], z + s[2]) then
				local sx, sz = if s[1] ~= 0 then 1 else 10, if s[2] ~= 0 then 1 else 10
				k:block(P.sand.d, sx, 9, sz, x + s[1] * 0.45, 4.5, z + s[2] * 0.45)
			end
		end
		-- a frame across the way: two props and a cap beam
		local yaw = if alongZ and not (open(x - 10, z) or open(x + 10, z)) then 0 else 90
		if alongZ and (open(x - 10, z) or open(x + 10, z)) then
			yaw = 45
		end
		if yaw ~= 45 then
			local f = CFrame.new(x, 0, z) * CFrame.Angles(0, rad(yaw), 0)
			for _, sx in { -1, 1 } do
				local p = f * CFrame.new(sx * 3.5, 0, 0)
				k:block(timber, 0.9, 8.2, 0.9, p.X, 4.1, p.Z, yaw)
			end
			k:block(timber, 8.2, 0.9, 1, x, 8.55, z, yaw)
		end
		if i % 2 == 0 then
			k:block(P.ink, 0.2, 1.4, 0.2, x, 8.3, z)
			k:block(P.ink, 0.8, 1, 0.8, x, 7.2, z)
			k:neon(P.flame, 0.5, 0.6, 0.5, x, 7.2, z, 0, { nc = true, name = "Torch" })
		end
	end
	-- the portal at the dune's foot: heavy posts, a lintel, braces, a warning skull
	for _, sx in { -1, 1 } do
		k:block(timber, 1.3, 11, 1.3, -30 + sx * 5.3, 5.5, -85.6)
		k:block(timber, 0.7, 5, 0.7, -30 + sx * 3.6, 9, -85.6, 0, { roll = sx * 45 })
	end
	k:block(timberD, 13, 1.4, 1.6, -30, 11.4, -85.6)
	k:merge(skull(1), -30, 12.1, -86.2)
	-- the looters' camp before it: a tent, a cold fire, crates, a barrow and a pick in the sand
	roundTent(k, -54, -104, P.sand.l, P.madder.d, 12, 3)
	for i = 0, 6 do
		local a = rad(i * 360 / 7)
		k:chamfer(P.stone.m, 1.1, 0.7, 0.9, -32 + cos(a) * 1.6, 0, -104 + sin(a) * 1.6, 0.25, -i * 51)
	end
	for i = 0, 2 do
		k:cylX(P.ink, 2.6, 0.45, -32, 0.35 + i * 0.1, -104, i * 60)
	end
	k:block(timber, 3, 3, 3, -16, 1.5, -98, 20)
	k:block(timberD, 2.4, 2.4, 2.4, -15.6, 4.2, -98.3, 50)
	k:block(timber, 3, 2.4, 3, -12.4, 1.2, -101, -10)
	k:block(timberD, 2.2, 1.2, 4.2, -40, 1.4, -94, 15)
	k:cylX(P.ink, 0.6, 1.6, -40, 0.8, -96.1, 105)
	k:block(timber, 0.3, 4.6, 0.3, -21, 2, -92, 0, { roll = 25 })
	k:block(P.stone.d, 2.6, 0.4, 0.4, -21.9, 4.1, -92, 0, { roll = 25 })

	-- the hall under his head: x +-28, z -35..25, a starry blue ceiling
	local HW, HZ0, HZ1, HH, HT = 56, -35, 25, 21.6, 2
	local wall = P.stone.m
	local hz = (HZ0 + HZ1) / 2
	Bd.face(k, CFrame.new(0, 0, HZ0 + HT / 2), HW, HH, HT, { { x = 0, w = 8, y0 = 0, y1 = 9 } }, wall)
	Bd.face(k, CFrame.new(0, 0, HZ1 - HT / 2) * CFrame.Angles(0, rad(180), 0), HW, HH, HT, {}, wall)
	for _, sx in { -1, 1 } do
		Bd.face(k, CFrame.new(sx * (HW / 2 - HT / 2), 0, hz) * CFrame.Angles(0, rad(-90 * sx), 0), HZ1 - HZ0 - 2 * HT, HH, HT, {}, wall)
	end
	k:block(P.cobalt.d, HW - 2 * HT, 0.4, HZ1 - HZ0 - 2 * HT, 0, HH + 0.2, hz)
	for i = 0, 13 do
		local sx, sz = ((i * 37) % 48) - 24, ((i * 53) % 52) - 30
		k:block(P.saffron.l, 0.9, 0.12, 0.9, sx, HH - 0.06, sz, 45, { smooth = true })
	end
	k:block(P.stone.l, HW - 2 * HT, 0.3, HZ1 - HZ0 - 2 * HT, 0, 0.15, hz)
	for i = -2, 2 do
		k:block(P.stone.m, 0.2, 0.32, HZ1 - HZ0 - 2 * HT, i * 10, 0.16, hz, 0, { smooth = true })
	end
	-- a painted frieze round the walls, a row of faded glyphs under it
	local ix, iz0, iz1 = HW / 2 - HT, HZ0 + HT, HZ1 - HT
	for _, sx in { -1, 1 } do
		local x = sx * (ix - 0.2)
		k:block(P.cobalt.md, 0.4, 1.2, iz1 - iz0, x, 15.5, hz)
		k:block(P.madder.d, 0.4, 0.6, iz1 - iz0, x, 14.6, hz)
		for j = 0, 9 do
			local z = iz0 + 4 + j * 5.2
			local col = ({ P.wood.d, P.teal.d, P.madder.d })[j % 3 + 1]
			k:block(col, 0.3, 1.6 + (j % 2) * 0.8, 0.9 + (j % 3) * 0.4, x - sx * 0.05, 12 + (j % 2) * 0.4, z, 0, { smooth = true })
		end
	end
	k:block(P.cobalt.md, ix * 2, 1.2, 0.4, 0, 15.5, iz1 - 0.2)
	k:block(P.madder.d, ix * 2, 0.6, 0.4, 0, 14.6, iz1 - 0.2)
	-- two rows of papyrus columns, an architrave over each row
	for _, sx in { -1, 1 } do
		for _, z in { -24, -12, 0, 12 } do
			local x = sx * 13
			k:chamfer(P.stone.l, 4.4, 1.2, 4.4, x, 0.3, z, 0.35)
			k:octo(stone, 16.4, 3.4, x, 1.5, z)
			k:block(nemesA, 3.6, 1, 3.6, x, 4, z, 0, { smooth = true })
			k:block(P.madder.d, 3.6, 0.5, 3.6, x, 4.9, z, 0, { smooth = true })
			k:block(P.teal.d, 4.6, 1.6, 4.6, x, 18.7, z)
			k:block(stone, 5.4, 1.2, 5.4, x, 20.1, z)
		end
		k:block(shade, 5, 0.9, 42, sx * 13, 21.1, -6)
	end
	-- wall torches in iron cradles
	for _, t in { { -1, -26 }, { -1, -6 }, { -1, 14 }, { 1, -26 }, { 1, -6 }, { 1, 14 } } do
		local x = t[1] * (ix - 0.8)
		k:block(P.ink, 1.2, 0.3, 0.9, x, 8.2, t[2])
		k:block(P.ink, 0.8, 0.8, 0.8, x + -t[1] * 0.2, 8.8, t[2])
		k:neon(P.flame, 0.6, 0.9, 0.6, x + -t[1] * 0.2, 9.5, t[2], 20, { nc = true, name = "Torch" })
	end
	-- the dais, the gilded coffin, jackal statues on either side
	k:box(P.stone.l, -11, 0.3, 11, 11, 1.5, 23)
	k:box(P.stone.m, -8, 1.5, 14, 8, 2.7, 23)
	k:block(deep, 4.6, 2.2, 10, 0, 3.8, 18.5)
	k:block(gold, 4, 1.4, 9.4, 0, 5.6, 18.5)
	k:block(gold, 3, 1.2, 2.6, 0, 6.6, 15)
	k:block(nemesA, 3.2, 0.5, 2.8, 0, 7.4, 15, 0, { smooth = true })
	k:block(nemesA, 4.1, 0.4, 0.6, 0, 6.2, 17, 0, { smooth = true })
	k:block(P.madder.m, 3.2, 0.3, 4, 0, 6.4, 20, 0, { smooth = true })
	for _, sx in { -1, 1 } do
		local x = sx * 9
		k:box(P.stone.l, x - 2.4, 0.3, 12, x + 2.4, 3.3, 20)
		local jk = P.ink
		k:block(jk, 3, 2.2, 6, x, 4.4, 16.5)
		k:block(jk, 2.6, 3.4, 2.8, x, 6.2, 14.6, 0, { pitch = -15 })
		for _, lx in { -0.8, 0.8 } do
			k:block(jk, 0.7, 3, 0.7, x + lx, 4.8, 13.4)
		end
		k:block(jk, 1.8, 1.8, 2.2, x, 8.6, 13.8)
		k:block(jk, 1, 1, 2.4, x, 8.3, 12)
		for _, ex in { -0.55, 0.55 } do
			k:block(jk, 0.5, 2.4, 0.6, x + ex, 10.6, 14.2, 0, { roll = ex * 10 })
			k:block(gold, 0.3, 0.3, 0.2, x + ex * 0.9, 8.9, 12.68, 0, { smooth = true })
		end
		k:block(gold, 2.9, 0.5, 2.5, x, 7.7, 14.4, 0, { smooth = true })
		k:block(jk, 0.6, 0.8, 4, x, 3.8, 20.2, 0, { pitch = 40 })
	end
	-- the gold, the chests, pots, a broken column, a looter who never left
	chest(k, 0, 0.3, 8, 180)
	chest(k, -21, 0.3, 19, 140)
	chest(k, 21, 0.3, 19, 220)
	for _, g in { { -18, 14 }, { 18, 13 }, { -6, 10 }, { 6, 9 } } do
		for i = 0, 4 do
			k:block(if i % 2 == 0 then gold else P.brass.l, 1.2, 0.5, 0.8, g[1] + (i % 3) * 0.7 - 0.7, 0.55 + (i // 3) * 0.5, g[2] + (i % 2) * 0.6, i * 25, { smooth = true })
		end
	end
	k:merge(C.pot(P.adobe.m, P.teal.m, 1.4), -22, 0.3, 8)
	k:merge(C.pot(P.madder.d, P.saffron.m, 1.1), -20, 0.3, 4)
	k:merge(C.pot(P.adobe.m, P.cobalt.m, 1.2), 22, 0.3, 6)
	k:block(stone, 3.4, 3.4, 9, -20, 1.7, -16, 30)
	k:octo(stone, 4, 3.4, -18, 0.3, -24)
	k:block(P.cream, 1.4, 0.4, 2.4, 6, 0.5, -28, 70, { smooth = true })
	k:block(P.cream, 0.9, 0.9, 0.9, 7.4, 0.75, -27.4, 0, { smooth = true })
	k:block(P.cream, 2.2, 0.25, 0.25, 4.9, 0.45, -27, 20, { smooth = true })
	-- sand that has run in: drifts along the walls and a cone under a crack in the ceiling
	k:wedge(duneL, 10, 2.4, 5, -20, 1.5, -31, 180)
	k:wedge(duneL, 5, 3, 14, 23.5, 1.8, -22, -90)
	k:octo(duneL, 1.2, 6, 14, 0.3, 2)
	k:octo(duneL, 1, 3.6, 14, 1.5, 2)

	-- where the den's jackals and raiders wait, and loose loot
	for _, g in { { -30, -62, "Jackal" }, { -8, -20, "Jackal" }, { 8, -14, "Jackal" }, { 0, -2, "Jackal" }, { -16, 4, "Raider" }, { 16, -6, "Raider" }, { 0, 10, "Raider" }, { -20, -50, "Raider" } } do
		k:anchor("Guard", g[1], 1, g[2], 0, { Role = g[3] })
	end
	k:anchor("Loot", -22, 0.8, -28, 0, { Tier = 2 })
	k:anchor("Loot", 22, 0.8, -28, 0, { Tier = 2 })
	k:anchor("Loot", -30, 0.6, -72, 0, { Tier = 2 })
	return k
end

-- EASTER EGG: a snowman in the desert, half melted: hat, scarf, carrot, a puddle round him; a gift box at his feet
local function snowman(_v)
	local k = Kit.prop("Snowman")
	local snow, slush, shade = P.white, P.cream, P.sand.l
	local function tilt(x, y, z, yaw, pitch, roll)
		return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(pitch), 0, math.rad(roll))
	end

	k:cylV(P.water, 0.06, 13, 0.6, 0, 0.4)
	k:block(P.water, 4, 0.06, 3, 5.6, 0.03, 3.2, 25, { smooth = true })
	k:block(P.water, 3, 0.06, 2.4, -4.6, 0.03, -3.4, -15, { smooth = true })
	k:cylV(shade, 0.04, 14.4, 0.6, -0.02, 0.4)
	k:cylV(slush, 0.35, 8.6, 0.2, 0.06, 0.2)
	k:cylV(snow, 0.55, 7, 0.1, 0.3, 0.1)

	k:ball(snow, 5.6, 0, 1.5, 0)
	k:ball(snow, 3.8, 0.35, 4.55, 0.1)
	k:ball(snow, 2.7, 0.85, 6.6, -0.25)

	k:cylV(snow, 0.5, 4.4, 0.3, 3.0, 0.05)
	k:cylV(snow, 0.35, 3.0, 0.8, 5.55, -0.2)
	for _, d in { { 2.9, 0.2, -2.6 }, { -2.7, 0.2, -2.4 }, { 3.6, 0.15, 1.9 } } do
		k:ball(snow, 0.9, d[1], d[2], d[3])
	end

	k:raw("Cylinder", Vector3.new(0.3, 3.4, 3.4), tilt(1.05, 7.75, -0.25, 0, 0, 90 + 16), P.ink)
	k:raw("Cylinder", Vector3.new(2.1, 2.1, 2.1), tilt(1.35, 8.75, -0.25, 0, 0, 90 + 16), P.ink)
	k:raw("Cylinder", Vector3.new(0.42, 2.16, 2.16), tilt(1.17, 8.12, -0.25, 0, 0, 90 + 16), P.madder.m)

	k:raw("Cylinder", Vector3.new(0.9, 0.55, 0.55), tilt(0.8, 6.45, -1.75, 90, 0, -18), P.saffron.m)
	k:raw("Cylinder", Vector3.new(0.7, 0.36, 0.36), tilt(0.75, 6.22, -2.5, 90, 0, -28), P.saffron.m)
	k:wedge(P.saffron.d, 0.26, 0.26, 0.5, 0.72, 5.98, -2.95, 0, { pitch = -120 })
	k:block(P.palm.m, 0.12, 0.35, 0.12, 0.85, 6.7, -1.5, 0, { roll = 20 })

	k:ball(P.ink, 0.42, 0.35, 7.05, -1.32)
	k:ball(P.ink, 0.42, 1.35, 6.95, -1.32)
	for i = 0, 4 do
		local t = (i - 2) / 2
		k:ball(P.ink, 0.26, 0.85 + t * 0.75, 5.85 - (1 - t * t) * 0.28 + t * 0.12, -1.18 + math.abs(t) * 0.12)
	end

	k:cylV(P.madder.m, 0.7, 3.15, 0.55, 5.35, 0)
	for i = 0, 2 do
		k:cylV(P.cream, 0.12, 3.2, 0.55, 5.45 + i * 0.22, 0)
	end
	k:block(P.madder.m, 0.75, 2.6, 0.3, -0.4, 4.4, -1.6, 0, { smooth = true, roll = -10, pitch = 14 })
	k:block(P.madder.m, 0.75, 2.1, 0.3, 0.45, 4.6, -1.72, 0, { smooth = true, roll = 6, pitch = 12 })
	for _, x in { -0.62, -0.4, -0.18 } do
		k:block(P.cream, 0.1, 0.45, 0.32, x - 0.2, 3.0, -1.95, 0, { roll = -10 })
	end

	k:raw("Cylinder", Vector3.new(3.2, 0.24, 0.24), tilt(2.85, 5.2, 0.2, 0, 0, 28), P.wood.d)
	k:raw("Cylinder", Vector3.new(0.9, 0.14, 0.14), tilt(3.9, 6.15, 0.2, 0, 0, 75), P.wood.d)
	k:raw("Cylinder", Vector3.new(0.8, 0.14, 0.14), tilt(4.15, 5.45, 0.25, 0, 0, -15), P.wood.d)
	k:raw("Cylinder", Vector3.new(3.2, 0.24, 0.24), tilt(-3.7, 0.18, -1.6, 35, 0, 0), P.wood.d)
	k:raw("Cylinder", Vector3.new(0.8, 0.14, 0.14), tilt(-4.6, 0.25, -2.4, 80, 0, 4), P.wood.d)
	k:ball(P.cobalt.m, 0.8, -5.0, 0.35, -2.75)
	k:block(P.cobalt.l, 0.3, 0.28, 0.5, -4.7, 0.3, -2.95, 35)

	k:ball(P.ink, 0.36, 2.2, 0.12, -3.1)
	k:ball(P.ink, 0.36, -1.4, 0.12, -3.6)
	k:ball(P.ink, 0.36, 0.5, 0.12, -4.2)

	local ux, uz = -4.4, 3.2
	k:raw("Cylinder", Vector3.new(9.4, 0.22, 0.22), tilt(ux + 0.4, 4.6, uz, 0, 0, 90 - 6), P.wood.l)
	local top = Vector3.new(ux + 0.88, 9.2, uz)
	for i = 0, 7 do
		local yaw = i * 45
		local col = i % 2 == 0 and P.madder.m or P.cream
		local r = math.rad(yaw)
		local dir = Vector3.new(math.sin(r), 0, math.cos(r))
		local c = top + dir * 2.1 - Vector3.new(0, 0.55 + (i % 2) * 0.03, 0)
		k:raw("Wedge", Vector3.new(3.4, 0.16, 4.2), CFrame.lookAt(c, c + dir) * CFrame.Angles(math.rad(-15), 0, 0) * CFrame.Angles(0, math.rad(180), 0), col)
	end
	k:ball(P.gold, 0.45, top.X, top.Y + 0.1, top.Z)
	k:block(P.sand.m, 1.6, 0.3, 1.6, ux, 0.1, uz, 20, { smooth = true })

	k:block(P.cobalt.m, 2, 1.6, 2, 3.4, 0.8, -3.4, 20, { smooth = true })
	k:block(P.gold, 2.06, 0.35, 0.4, 3.4, 0.8, -3.4, 20, { smooth = true })
	k:block(P.gold, 0.4, 0.35, 2.06, 3.4, 1.0, -3.4, 20, { smooth = true })
	k:ball(P.gold, 0.6, 3.4, 1.75, -3.4)
	k:anchor("Loot", 3.4, 1.8, -3.4, 0, { Tier = 2 })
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
local SIGNS = { WellOasis = "WELL OASIS", OldWell = "OLD WELL", MarketOasis = "MARKET OASIS", MillOasis = "MILL OASIS" }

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
