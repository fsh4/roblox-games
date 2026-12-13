-- Region 1 buildings at player scale (LihFolk worldbuilding numbers: storey 10-12, door 3.6-4 x 7.5-8, walls on a
-- 2-stud grid, pivot at the ground centre, front -Z). Hollow adobe shells you can walk into, with real door and window
-- openings, a flat roof with a parapet, beam ends, a painted band, corner buttresses and a furnished room.
local R = require("../lib/rbx")
local Kit = require("../lib/Kit")
local P = require("../lib/Pal")
local Rng = require("../lib/Rng")
local C = require("../props/Common")

local CFrame, Vector3 = R.CFrame, R.Vector3
local rad = math.rad

local Bd = {
	STOREY = 11,
	WALL = 1.2,
	DOOR_W = 4.4,
	DOOR_H = 8,
	WIN_W = 3,
	WIN_Y0 = 4,
	WIN_Y1 = 7.2,
	PLINTH = 0.6,
}

-- set by Props (its light ~20-part palm); Build cannot require Props, which requires Build
Bd.palm = nil

local function even(v)
	return math.max(2, math.floor(v / 2 + 0.5) * 2)
end
Bd.even = even

-- one wall face. f: CFrame of the face centre at its base (x along the wall, z through it); opens: { x, w, y0, y1 }.
-- o.broken: an rng that knocks every pier down to a random height (ruins)
local function face(k, f, L, H, T, opens, col, o)
	o = o or {}
	table.sort(opens, function(a, b)
		return a.x < b.x
	end)
	local function piece(x0, x1, y0, y1)
		if x1 - x0 < 0.05 or y1 - y0 < 0.05 then
			return
		end
		if o.broken then
			y1 = y0 + (y1 - y0) * o.broken:range(0.25, 1)
		end
		k:raw("Block", Vector3.new(x1 - x0, y1 - y0, T), f * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, 0), col)
	end
	local cur = -L / 2
	for _, op in opens do
		local a, b = op.x - op.w / 2, op.x + op.w / 2
		piece(cur, a, 0, H)
		piece(a, b, 0, op.y0)
		if not o.broken or o.broken:next() < 0.5 then
			piece(a, b, op.y1, H)
		end
		cur = b
	end
	piece(cur, L / 2, 0, H)
end
Bd.face = face

-- wooden door frame (posts and a proud lintel beam) around an opening in a face
local function doorFrame(k, f, x, w, h, T)
	for _, s in { -1, 1 } do
		k:raw("Block", Vector3.new(0.5, h, T + 0.3), f * CFrame.new(x + s * (w / 2 + 0.25), h / 2, 0), P.wood.d)
	end
	k:raw("Block", Vector3.new(w + 2.4, 0.9, T + 0.6), f * CFrame.new(x, h + 0.45, -0.1), P.wood.m)
	k:raw("Block", Vector3.new(w + 0.2, 0.25, T + 0.2), f * CFrame.new(x, 0.12, 0), P.stone.l, { smooth = true })
end

-- window: sill, lintel and a pair of open shutters on the outside (front = -Z of the face)
local function windowDress(k, f, x, w, y0, y1, T, col)
	k:raw("Block", Vector3.new(w + 0.8, 0.35, T + 0.5), f * CFrame.new(x, y0 - 0.18, -0.15), P.stone.l, { smooth = true })
	k:raw("Block", Vector3.new(w + 1.2, 0.5, T + 0.4), f * CFrame.new(x, y1 + 0.25, -0.1), P.wood.m)
	for _, s in { -1, 1 } do
		k:raw("Block", Vector3.new(w / 2, y1 - y0, 0.2), f * CFrame.new(x + s * (w / 2 + w / 4 + 0.15), (y0 + y1) / 2, -T / 2 - 0.15), col, { smooth = true })
	end
end

-- furnished room: rug, low table, crates and pots along the walls, a bed mat, a hanging lamp (all low clutter)
function Bd.furnish(k, w, d, y, rng, accent)
	local rw, rd = math.min(w - 6, 10), math.min(d - 6, 7)
	k:block(accent, rw, 0.1, rd, 0, y + 0.05, 0, 0, { smooth = true })
	k:block(P.saffron.m, rw - 1.4, 0.12, rd - 1.4, 0, y + 0.06, 0, 0, { smooth = true })
	k:block(P.cobalt.m, rw - 3.4, 0.14, rd - 3.4, 0, y + 0.07, 0, 0, { smooth = true })
	k:block(P.wood.m, 3.2, 0.3, 2, 0, y + 1.3, 0)
	k:anchor("Loot", 0, y + 1.6, 0, 0, { Tier = 1 })
	for _, s in { -1, 1 } do
		k:block(P.wood.d, 0.3, 1.2, 1.6, s * 1.3, y + 0.6, 0)
	end
	k:merge(C.crate(rng:int(1, 99)), -w / 2 + 2.6, y, d / 2 - 2.6, rng:range(-10, 10))
	k:merge(C.sack(P.cream), -w / 2 + 2.4, y, d / 2 - 5)
	k:merge(C.pot(P.adobe.l, accent, 0.8), w / 2 - 2.2, y, d / 2 - 2.2)
	k:block(P.cream, 3, 0.5, 6, w / 2 - 2.6, y + 0.25, -d / 2 + 5)
	k:block(accent, 3, 0.3, 1.4, w / 2 - 2.6, y + 0.6, -d / 2 + 2.6)
	k:block(P.wood.m, math.min(w - 6, 8), 0.4, 1.2, 0, y + 5, d / 2 - 1.4)
	k:merge(C.pot(P.adobe.m, P.teal.m, 0.5), -1.5, y + 5.2, d / 2 - 1.4)
	k:merge(C.pot(P.adobe.l, P.madder.m, 0.6), 1.5, y + 5.2, d / 2 - 1.4)
	k:neon(P.lamp, 0.8, 0.8, 0.8, 0, y + 8.6, 0, 45, { nc = true })
end

-- the shell: walls with openings, floor, roof slab with parapet and corner merlons, beam ends, painted band, buttresses.
-- o: w, d, h, y (base), wall, band, door (x on the front), backDoor, windows (per long side), roof (default true),
-- broken (rng), shutter colour
function Bd.shell(k, o)
	local w, d, h, y = o.w, o.d, o.h or Bd.STOREY, o.y or 0
	local T = Bd.WALL
	local wall = o.wall or P.adobe.m
	local band = o.band or P.teal.m
	local base = y + Bd.PLINTH
	if y == 0 then
		k:block(P.stone.md, w + 1.6, Bd.PLINTH, d + 1.6, 0, Bd.PLINTH / 2, 0)
	end
	k:block(P.wood.l, w - 2 * T, 0.2, d - 2 * T, 0, base + 0.1, 0, 0, { smooth = true })
	local dw, dh = Bd.DOOR_W, Bd.DOOR_H
	local nWin = o.windows or (if w >= 18 then 2 else 1)
	local function winXs(L, n, skip)
		local xs = {}
		for i = 1, n do
			local x = -L / 2 + L * i / (n + 1)
			if not skip or math.abs(x - skip) > dw / 2 + Bd.WIN_W / 2 + 1 then
				table.insert(xs, x)
			end
		end
		return xs
	end
	local sides = {
		{ f = CFrame.new(0, base, -d / 2 + T / 2), L = w, door = o.door or 0, wins = nWin + 1 },
		{ f = CFrame.new(0, base, d / 2 - T / 2) * CFrame.Angles(0, rad(180), 0), L = w, door = o.backDoor, wins = nWin },
		{ f = CFrame.new(-w / 2 + T / 2, base, 0) * CFrame.Angles(0, rad(90), 0), L = d - 2 * T, wins = if d >= 14 then 1 else 0 },
		{ f = CFrame.new(w / 2 - T / 2, base, 0) * CFrame.Angles(0, rad(-90), 0), L = d - 2 * T, wins = if d >= 14 then 1 else 0 },
	}
	local shutter = o.shutter or P.teal.m
	for _, s in sides do
		local opens = {}
		if s.door then
			table.insert(opens, { x = s.door, w = dw, y0 = 0, y1 = dh })
		end
		for _, x in winXs(s.L, s.wins, s.door) do
			table.insert(opens, { x = x, w = Bd.WIN_W, y0 = Bd.WIN_Y0, y1 = Bd.WIN_Y1, win = true })
		end
		face(k, s.f, s.L, h, T, table.clone(opens), wall, { broken = o.broken })
		if not o.broken then
			for _, op in opens do
				if op.win then
					windowDress(k, s.f, op.x, op.w, op.y0, op.y1, T, shutter)
				else
					doorFrame(k, s.f, op.x, op.w, op.y1, T)
				end
			end
			-- painted band under the roof
			k:raw("Block", Vector3.new(s.L + (if s.L == w then 0.3 else 0), 0.5, 0.2), s.f * CFrame.new(0, h - 1.4, -T / 2 - 0.1), band, { smooth = true })
		end
	end
	if o.broken then
		return
	end
	-- buttresses at the corners, a little proud and taller than the parapet
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			k:chamfer(wall, 1.8, h + 2.4, 1.8, sx * (w / 2 - 0.5), base, sz * (d / 2 - 0.5), 0.5, 0, P.adobe.l)
		end
	end
	if o.roof == false then
		return
	end
	local top = base + h
	k:block(P.adobe.l, w + 0.4, 0.8, d + 0.4, 0, top + 0.4, 0, 0, { name = "Roof" })
	for _, sz in { -1, 1 } do
		k:block(wall, w + 0.4, 1.4, 0.8, 0, top + 1.5, sz * (d / 2 - 0.2))
	end
	for _, sx in { -1, 1 } do
		k:block(wall, 0.8, 1.4, d - 1.2, sx * (w / 2 - 0.2), top + 1.5, 0)
	end
	-- vigas: round roof beams sticking out of the front and back walls
	local n = math.floor((w - 4) / 3)
	for i = 0, n - 1 do
		local x = -(n - 1) * 1.5 + i * 3
		for _, sz in { -1, 1 } do
			k:raw("Cylinder", Vector3.new(1.6, 0.6, 0.6), CFrame.new(x, top - 0.5, sz * (d / 2 + 0.6)) * CFrame.Angles(0, rad(90), 0), P.wood.m)
		end
	end
	-- spouts
	for _, sx in { -1, 1 } do
		k:block(P.wood.d, 0.6, 0.5, 1.6, sx * (w / 2 - 3), top + 0.9, -d / 2 - 0.7)
	end
end

-- outside stair to the roof along the +X wall, front to back (rises to y = top)
function Bd.stair(k, x, z0, top, col)
	local steps = math.floor(top / 1)
	local run = 1.1
	for i = 0, steps - 1 do
		local yTop = (i + 1) * top / steps
		k:block(col, 3.2, yTop, run, x, yTop / 2, z0 + i * run + run / 2)
	end
end

-- a player-scale house: v1 single room, v2 with a walled yard and roof stair, v3 two storeys with an upper room
function Bd.house(v, seed, o)
	o = o or {}
	local rng = Rng.new(seed or (1500 + v))
	local k = Kit.prop(o.name or "House")
	local w, d = o.w or (if v == 1 then 20 elseif v == 2 then 22 else 22), o.d or (if v == 3 then 18 else 16)
	local walls = { P.adobe.m, P.adobe.ml, P.stone.ml, P.adobe.l }
	local wall = o.wall or walls[rng:int(1, #walls)]
	local accent = ({ P.teal.m, P.cobalt.m, P.madder.m, P.saffron.m })[rng:int(1, 4)]
	Bd.shell(k, { w = w, d = d, wall = wall, band = accent, shutter = accent, door = if v == 2 then -w / 4 else 0, backDoor = if v == 3 then nil else nil })
	Bd.furnish(k, w, d, Bd.PLINTH, rng, accent)
	k:anchor("Loot", 0, 1.2, 2, 0, { Tier = 1 })
	local top = Bd.PLINTH + Bd.STOREY + 0.8
	if v == 2 or v == 3 then
		Bd.stair(k, w / 2 + 2, -d / 2 + 1, top, P.adobe.md)
	end
	if v == 2 then
		-- low yard wall on the left with a gap, a trough and a palm
		local yw = 14
		k:block(wall, 1.2, 3, d + 6, -w / 2 - yw, 1.5, 3)
		k:block(wall, yw, 3, 1.2, -w / 2 - yw / 2, 1.5, d / 2 + 6)
		k:block(wall, yw - 6, 3, 1.2, -w / 2 - yw / 2 - 3, 1.5, -d / 2)
		for _, z in { -d / 2, d / 2 + 6 } do
			k:chamfer(P.adobe.l, 1.8, 3.6, 1.8, -w / 2 - yw, 0, z, 0.4)
		end
		k:block(P.stone.m, 6, 1.4, 2, -w / 2 - yw / 2, 0.7, d / 2 + 4)
		k:block(P.water, 5.2, 0.2, 1.3, -w / 2 - yw / 2, 1.32, d / 2 + 4, 0, { smooth = true, name = "Water" })
		k:merge(Bd.palm(15, rng:int(1, 999)), -w / 2 - yw + 3, 0, -d / 2 + 4)
	end
	if v == 3 then
		local uw, ud = even(w * 0.55), even(d * 0.6)
		k:merge((function()
			local u = Kit.prop("Upper")
			Bd.shell(u, { w = uw, d = ud, y = top - Bd.PLINTH, h = 9, wall = wall, band = accent, shutter = accent, door = 0, windows = 1 })
			return u
		end)(), -w / 2 + uw / 2 + 1, 0, d / 2 - ud / 2 - 1)
	end
	-- awning over the door, striped cloth on two poles
	if v ~= 2 or rng:next() < 0.5 then
		local ax = if v == 2 then -w / 4 else 0
		for i = 0, 3 do
			k:block(i % 2 == 0 and accent or P.cream, 2.2, 0.25, 4, ax - 3.3 + i * 2.2, Bd.DOOR_H + 1.6, -d / 2 - 2, 0, { pitch = 14, smooth = true })
		end
		for _, s in { -1, 1 } do
			k:cylV(P.wood.m, Bd.DOOR_H + 1.4, 0.4, ax + s * 4.2, 0, -d / 2 - 3.8)
		end
	end
	k:merge(C.pot(P.adobe.l, accent, 0.9), w / 2 - 1.6, 0, -d / 2 - 1.6)
	k:merge(C.pot(P.adobe.m, P.saffron.m, 0.7), w / 2 - 3, 0, -d / 2 - 1.3)
	k:merge(C.crate(rng:int(1, 99)), -w / 2 + 1.6, 0, -d / 2 - 2, rng:range(-15, 15))
	return k
end

-- storeroom: one door, no windows at the back, a lean-to with firewood
function Bd.shed(v, seed)
	local rng = Rng.new(seed or (1700 + v))
	local k = Kit.prop("Shed")
	local w, d = 14, 12
	local wall = if v == 1 then P.adobe.ml else P.stone.ml
	Bd.shell(k, { w = w, d = d, h = 10, wall = wall, band = P.wood.m, shutter = P.wood.m, windows = 0 })
	k:merge(C.crate(rng:int(1, 99)), -3, Bd.PLINTH, 3)
	k:merge(C.crate(rng:int(1, 99)), -3, Bd.PLINTH + 2.2, 3, 20)
	k:merge(C.barrel(), 3.5, Bd.PLINTH, 3)
	k:merge(C.sack(P.saffron.m), 3, Bd.PLINTH, -2)
	k:block(P.wood.l, 8, 0.3, 5, w / 2 + 3, 7, 0, 90, { pitch = 12, smooth = true })
	for _, z in { -3.5, 3.5 } do
		k:cylV(P.wood.d, 6.8, 0.45, w / 2 + 5, 0, z)
	end
	for i = 0, 5 do
		k:cylX(P.wood.m, 4.5, 0.7, w / 2 + 2.6, 0.4 + (i % 3) * 0.65, -1.8 + math.floor(i / 3) * 0.7 + (i % 3) * 0.35, 0)
	end
	k:anchor("Loot", 0, 1.2, 0, 0, { Tier = 1 })
	return k
end

-- abandoned house: the same shell knocked down, no roof, rubble, sand drifted in
function Bd.ruin(v, seed)
	local rng = Rng.new(seed or (1900 + v))
	local k = Kit.prop("Ruin")
	local w, d = (if v == 1 then 22 else 18), (if v == 1 then 18 else 16)
	Bd.shell(k, { w = w, d = d, wall = P.adobe.ml, broken = rng, door = -3 })
	for _ = 1, 12 do
		k:chamfer(if rng:next() < 0.5 then P.adobe.md else P.adobe.ml, rng:range(1.5, 3.2), rng:range(0.8, 1.8), rng:range(1.5, 3.2), rng:range(-w / 2 - 3, w / 2 + 3), 0, rng:range(-d / 2 - 3, d / 2 + 3), 0.3, rng:range(0, 90))
	end
	for _, sx in { -1, 1 } do
		k:raw("Wedge", Vector3.new(6, 2.2, 5), CFrame.new(sx * (w / 2 - 4), 1.1, d / 2 - 3.4) * CFrame.Angles(0, rad(180), 0), P.sand.ml)
	end
	k:raw("Cylinder", Vector3.new(9, 0.7, 0.7), CFrame.new(2, 1.4, 1) * CFrame.Angles(0, rad(30), rad(14)), P.wood.d)
	k:merge(Bd.palm(14, rng:int(1, 999)), w / 2 + 3, 0, d / 2 + 2)
	k:anchor("Loot", 0, 1.2, 1, 0, { Tier = 1 })
	return k
end

-- nomad tent at player scale: dark striped wool roof on poles you can stand under, open front, rugs, fire
function Bd.tent(v, seed)
	local rng = Rng.new(seed or (2100 + v))
	local k = Kit.prop("Tent")
	local W, D, H = 20 + v * 2, 14, 9
	local cloth = if v == 1 then { P.ink, P.madder.d } else { P.wood.d, P.saffron.d }
	local n = 8
	for i = 0, n - 1 do
		local x = -W / 2 + W / n * (i + 0.5)
		for _, sz in { -1, 1 } do
			k:raw("Wedge", Vector3.new(W / n + 0.02, 3, D / 2), CFrame.new(x, H - 1.5, sz * D / 4) * CFrame.Angles(0, if sz > 0 then rad(180) else 0, 0), cloth[i % 2 + 1])
		end
	end
	k:block(cloth[1], W, H - 3, 0.3, 0, (H - 3) / 2, D / 2, 0, { smooth = true })
	for _, sx in { -1, 1 } do
		k:block(cloth[2], 0.3, H - 3, D * 0.6, sx * W / 2, (H - 3) / 2, D * 0.2, 0, { smooth = true })
	end
	for _, sx in { -1, -1 / 3, 1 / 3, 1 } do
		k:cylV(P.wood.m, H + 0.5, 0.45, sx * (W / 2 - 0.4), 0, 0)
		for _, sz in { -1, 1 } do
			k:cylV(P.wood.d, H - 3, 0.4, sx * (W / 2 - 0.4), 0, sz * (D / 2 - 0.3))
		end
	end
	k:block(P.madder.m, W - 4, 0.1, D - 4, 0, 0.05, 0, 0, { smooth = true })
	k:block(P.saffron.m, W - 6, 0.12, D - 6, 0, 0.06, 0, 0, { smooth = true })
	for i = -1, 1 do
		k:merge(C.cushion(if i == 0 then P.cobalt.m else P.madder.m, P.saffron.l), i * 4, 0.3, D / 2 - 2)
	end
	k:merge(C.pot(P.adobe.m, P.teal.m, 0.9), W / 2 - 1.8, 0, 3)
	k:merge(C.sack(P.cream), -W / 2 + 2, 0, 3)
	k:merge(C.crate(rng:int(1, 99)), -W / 2 + 2, 0, -1)
	k:anchor("Loot", 0, 1.2, 2, 0, { Tier = 1 })
	return k
end

return Bd
