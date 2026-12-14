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
	STOREY = 15,
	WALL = 1.8,
	CORNER = 4,
	DOOR_W = 6,
	DOOR_H = 10.5,
	WIN_W = 4,
	WIN_Y0 = 4.6,
	WIN_Y1 = 9,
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
	-- a stepped arch over the lintel and a plank door standing open inward
	k:raw("Block", Vector3.new(w * 0.7, 0.6, T + 0.3), f * CFrame.new(x, h + 1.2, -0.05), P.stone.l, { smooth = true })
	k:raw("Block", Vector3.new(w * 0.36, 0.5, T + 0.3), f * CFrame.new(x, h + 1.75, -0.05), P.stone.l, { smooth = true })
	local lw = w - 0.4
	local hinge = f * CFrame.new(x - w / 2 + 0.15, h / 2, T / 2 + 0.15) * CFrame.Angles(0, rad(-80), 0)
	k:raw("Block", Vector3.new(lw, h - 0.3, 0.25), hinge * CFrame.new(lw / 2, 0, 0), P.wood.m, { nc = true })
	k:raw("Block", Vector3.new(0.3, 0.3, 0.4), hinge * CFrame.new(lw - 0.5, -0.4, 0), P.brass.m, { nc = true })
end

-- window: sill, lintel and a pair of open shutters on the outside (front = -Z of the face)
local function windowDress(k, f, x, w, y0, y1, T, col)
	k:raw("Block", Vector3.new(w + 0.8, 0.35, T + 0.5), f * CFrame.new(x, y0 - 0.18, -0.15), P.stone.l, { smooth = true })
	k:raw("Block", Vector3.new(w + 1.2, 0.5, T + 0.4), f * CFrame.new(x, y1 + 0.25, -0.1), P.wood.m)
	for _, s in { -1, 1 } do
		k:raw("Block", Vector3.new(w / 2, y1 - y0, 0.2), f * CFrame.new(x + s * (w / 2 + w / 4 + 0.15), (y0 + y1) / 2, -T / 2 - 0.15), col, { smooth = true })
	end
end

-- furnished room (v8): a layered rug with a low table (tea tray, teapot, cups) and two floor cushions, a divan bed
-- along the right wall, a corner hearth with logs and embers, a kilim hanging, a wall shelf with jars, a water jar
-- and a brass lantern on a chain. About the same part count as the old room, every piece reads as what it is.
function Bd.furnish(k, w, d, y, rng, accent)
	local T = Bd.WALL
	local rw, rd = math.min(w - 6, 10), math.min(d - 6, 7)
	-- rug
	k:block(accent, rw, 0.1, rd, 0, y + 0.05, 0, 0, { smooth = true })
	k:block(P.saffron.m, rw - 1.4, 0.12, rd - 1.4, 0, y + 0.06, 0, 0, { smooth = true })
	k:block(P.cobalt.m, rw - 3.4, 0.14, rd - 3.4, 0, y + 0.07, 0, 0, { smooth = true })
	-- low table with a tea tray (the loot sits on its left half)
	k:block(P.wood.m, 3.4, 0.3, 2.0, 0, y + 1.25, 0)
	for _, s in { -1, 1 } do
		k:block(P.wood.d, 0.3, 1.1, 1.6, s * 1.35, y + 0.55, 0)
	end
	k:anchor("Loot", -0.8, y + 1.45, 0, 0, { Tier = 1 })
	k:cylV(P.brass.m, 0.08, 1.5, 0.85, y + 1.4, 0)
	k:cylV(P.bronze, 0.5, 0.6, 0.85, y + 1.48, 0)
	k:ball(P.bronze, 0.3, 0.85, y + 2.02, 0)
	k:block(P.bronze, 0.12, 0.12, 0.45, 0.85, y + 1.8, -0.38, 0, { pitch = 30 })
	for _, z in { -0.45, 0.45 } do
		k:cylV(P.white, 0.22, 0.22, 1.35, y + 1.48, z)
	end
	-- floor cushions either side of the table
	for _, s in { -1, 1 } do
		k:block(if s < 0 then P.madder.m else P.teal.m, 1.7, 0.5, 1.7, s * 2.6, y + 0.32, 0, 0, { smooth = true })
		k:block(P.saffron.m, 1.76, 0.1, 1.76, s * 2.6, y + 0.4, 0, 0, { smooth = true })
	end
	-- divan along the +X wall: wooden base, mattress, folded blanket, pillow, low back board
	local bl = math.min(6, d - 8)
	local bx, bz = w / 2 - T - 1.7, -0.5
	k:block(P.wood.d, 3.2, 0.7, bl, bx, y + 0.35, bz)
	k:block(P.cream, 2.9, 0.45, bl - 0.3, bx, y + 0.92, bz, 0, { smooth = true })
	k:block(accent, 2.95, 0.2, bl * 0.4, bx, y + 1.18, bz - bl * 0.22, 0, { smooth = true })
	k:block(P.white, 1.9, 0.4, 1.0, bx, y + 1.3, bz + bl / 2 - 0.75, 0, { smooth = true })
	k:block(P.wood.m, 0.35, 1.4, bl, bx + 1.45, y + 1.1, bz)
	-- corner hearth at the back left: stone ring, two logs and embers (lit)
	local hx, hz = -w / 2 + T + 1.6, d / 2 - T - 1.6
	k:cylV(P.stone.md, 0.35, 2.6, hx, y, hz)
	k:cylV(P.stone.l, 0.25, 2.2, hx, y + 0.35, hz)
	k:cylX(P.wood.d, 1.5, 0.35, hx, y + 0.72, hz, 40)
	k:cylX(P.wood.m, 1.5, 0.35, hx, y + 0.8, hz, -40)
	k:neon(P.flame, 0.8, 0.3, 0.8, hx, y + 0.75, hz, 20, { nc = true })
	-- kilim hanging on the left wall, beside its window
	local tz = math.max(d / 2 - T - 2.8, 2.6)
	k:block(accent, 0.12, 3.4, 2.6, -w / 2 + T + 0.07, y + 4.4, tz, 0, { smooth = true })
	k:block(P.saffron.m, 0.14, 2.6, 1.8, -w / 2 + T + 0.08, y + 4.4, tz, 0, { smooth = true })
	k:block(P.madder.d, 0.16, 1.0, 1.0, -w / 2 + T + 0.09, y + 4.4, tz, 0, { smooth = true, pitch = 45 })
	-- shelf on the back wall with two jars
	local sx = w / 2 - 3.2
	k:block(P.wood.m, 3.0, 0.3, 1.0, sx, y + 4.6, d / 2 - T - 0.5)
	for n, off in { -0.8, 0.7 } do
		k:cylV(if n == 1 then P.adobe.l else P.teal.m, 0.8, 0.7, sx + off, y + 4.75, d / 2 - T - 0.5)
		k:cylV(P.adobe.d, 0.25, 0.4, sx + off, y + 5.55, d / 2 - T - 0.5)
	end
	-- water jar in the back right corner
	local jx, jz = w / 2 - T - 1.2, d / 2 - T - 1.2
	k:cylV(P.adobe.l, 1.3, 1.3, jx, y, jz)
	k:cylV(accent, 0.2, 1.36, jx, y + 0.9, jz)
	k:cylV(P.adobe.md, 0.4, 0.7, jx, y + 1.3, jz)
	-- brass lantern on a chain from the ceiling
	local ly = y + Bd.STOREY - 4.6
	k:block(P.brass.d, 0.12, 3.6, 0.12, 0, ly + 2.6, 0)
	k:block(P.brass.d, 1.1, 0.3, 1.1, 0, ly + 0.7, 0)
	k:neon(P.lamp, 0.8, 1.1, 0.8, 0, ly, 0, 45, { nc = true })
	k:block(P.brass.m, 1.0, 0.25, 1.0, 0, ly - 0.65, 0)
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
			-- two worn plaster patches low on the wall, away from the openings
			for n, px in { -s.L / 2 + 3.2, s.L / 2 - 3.6 } do
				local clear = true
				for _, op in opens do
					if math.abs(px - op.x) < op.w / 2 + 1.4 then
						clear = false
					end
				end
				if clear and (o.corner or Bd.CORNER) >= 3 then
					k:raw("Block", Vector3.new(1.6 + n * 0.3, 1.2 + n * 0.2, 0.12), s.f * CFrame.new(px, 1.6 + n * 0.5, -T / 2 - 0.05), P.adobe.l, { smooth = true })
				end
			end
			if (o.corner or Bd.CORNER) >= 3 then
				local gaps = {}
				for _, op in opens do
					if not op.win then
						table.insert(gaps, { x = op.x, w = op.w + 1.2, y0 = 0, y1 = 3 })
					end
				end
				face(k, s.f * CFrame.new(0, 0, -T / 2 - 0.15), s.L + (if s.L == w then 0.3 else 0), 2.2, 0.3, gaps, P.adobe.d)
			end
			-- painted band under the roof
			k:raw("Block", Vector3.new(s.L + (if s.L == w then 0.3 else 0), 0.5, 0.2), s.f * CFrame.new(0, h - 1.4, -T / 2 - 0.1), band, { smooth = true })
		end
	end
	if o.broken then
		return
	end
	if (o.corner or Bd.CORNER) >= 3 then
		local top = base + h
		for _, sz in { -1, 1 } do
			k:block(P.adobe.l, w + 0.9, 0.7, 0.9, 0, top - 0.35, sz * (d / 2 + 0.05))
		end
		for _, sx in { -1, 1 } do
			k:block(P.adobe.l, 0.9, 0.7, d + 0.9, sx * (w / 2 + 0.05), top - 0.35, 0)
		end
		for i = 0, math.floor((d - 2 * T) / 2.4) - 1 do
			k:block(if i % 2 == 0 then P.wood.l else P.wood.m, w - 2 * T, 0.06, 2.3, 0, base + 0.23, -d / 2 + T + 1.2 + i * 2.4, 0, { smooth = true, nc = true })
		end
	end
	-- buttresses at the corners, a little proud and taller than the parapet
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local c = o.corner or Bd.CORNER
			local cx, cz = sx * (w / 2 - c / 2 + 0.6), sz * (d / 2 - c / 2 + 0.6)
			local ch = h + (if c >= 3 then 4.2 else 2.6)
			k:chamfer(wall, c, ch, c, cx, base - Bd.PLINTH, cz, 0.6, 0, P.adobe.l)
			if c >= 3 then
				k:block(P.adobe.d, c + 0.5, 2.2, c + 0.5, cx, base - Bd.PLINTH + 1.1, cz)
				k:block(P.adobe.d, c + 0.6, 0.9, c + 0.6, cx, base - Bd.PLINTH + ch - 0.2, cz)
				k:block(o.band or P.teal.m, c + 0.64, 0.4, c + 0.64, cx, base - Bd.PLINTH + ch - 1.3, cz, 0, { smooth = true })
			end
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

-- back bedroom: a wide divan against the back wall, a carved trunk at its foot, a rug, a low lamp table and a
-- hanging. cx, cz: room centre; rw, rd: inner size. Two Loot spots (the bed and the trunk).
function Bd.bedroom(k, cx, cz, rw, rd, y, accent)
	local back = cz + rd / 2
	k:block(accent, rw - 3, 0.1, rd - 3.4, cx, y + 0.05, cz - 0.4, 0, { smooth = true })
	k:block(P.cream, rw - 5, 0.12, rd - 5.4, cx, y + 0.06, cz - 0.4, 0, { smooth = true })
	local bw = math.min(7, rw - 4)
	k:block(P.wood.d, bw, 0.9, 3.6, cx, y + 0.45, back - 2)
	k:block(P.cream, bw - 0.4, 0.5, 3.3, cx, y + 1.15, back - 2, 0, { smooth = true })
	k:block(accent, bw - 0.3, 0.22, 1.6, cx, y + 1.45, back - 2.9, 0, { smooth = true })
	for _, s in { -1, 1 } do
		k:block(P.white, 1.6, 0.5, 0.9, cx + s * 1.5, y + 1.6, back - 0.8, 0, { smooth = true })
	end
	k:block(P.wood.m, bw + 0.4, 2.6, 0.4, cx, y + 1.3, back - 0.2)
	k:anchor("Loot", cx - 1, y + 1.5, back - 2.4, 0, { Tier = 1 })
	k:block(P.wood.m, 3, 1.4, 1.7, cx, y + 0.7, back - 5.2)
	k:block(P.brass.m, 3.1, 0.2, 1.8, cx, y + 1.45, back - 5.2)
	k:block(P.brass.d, 0.5, 0.5, 0.1, cx, y + 0.9, back - 6.08)
	k:anchor("Loot", cx, y + 1.6, back - 5.2, 0, { Tier = 1 })
	local tx = cx + rw / 2 - 1.2
	k:block(P.wood.m, 1.6, 1.6, 1.6, tx, y + 0.8, back - 1.2)
	k:cylV(P.adobe.l, 0.8, 0.9, tx, y + 1.6, back - 1.2)
	k:neon(P.lamp, 0.4, 0.5, 0.4, tx, y + 2.6, back - 1.2, 45, { nc = true })
	k:block(accent, 0.12, 3.2, 3, cx - rw / 2 + 0.07, y + 4.6, cz, 0, { smooth = true })
	k:block(P.saffron.m, 0.14, 2.4, 2.2, cx - rw / 2 + 0.08, y + 4.6, cz, 0, { smooth = true })
end

-- back storeroom: a tall shelf rack on the back wall with jars, stacked crates, barrels, sacks and a chest spot.
-- Three Loot spots (shelf, crate top, floor by the sacks).
function Bd.storeroom(k, cx, cz, rw, rd, y, rng)
	local back = cz + rd / 2
	local sw = math.min(8, rw - 3)
	for _, s in { -1, 1 } do
		k:block(P.wood.d, 0.4, 6, 1.4, cx + s * sw / 2, y + 3, back - 0.8)
	end
	for i, sy in { 1.6, 3.4, 5.2 } do
		k:block(P.wood.m, sw, 0.25, 1.4, cx, y + sy, back - 0.8)
		for j = 0, 2 do
			if (i + j) % 3 ~= 0 then
				local jx = cx - sw / 2 + 1.4 + j * (sw - 2.8) / 2
				k:cylV(({ P.adobe.l, P.teal.m, P.adobe.m })[j + 1], 1.0, 0.8, jx, y + sy + 0.12, back - 0.8)
				k:cylV(P.adobe.d, 0.3, 0.45, jx, y + sy + 1.12, back - 0.8)
			end
		end
	end
	k:anchor("Loot", cx + 0.2, y + 3.7, back - 0.9, 0, { Tier = 1 })
	local ex = cx - rw / 2 + 1.6
	k:merge(C.crate(rng:int(1, 99)), ex, y, cz - 1, rng:range(-10, 10))
	k:merge(C.crate(rng:int(1, 99)), ex, y + 2.2, cz - 1, rng:range(-20, 20))
	k:merge(C.crate(rng:int(1, 99)), ex, y, cz + 1.4, rng:range(-10, 10))
	k:anchor("Loot", ex, y + 2.4, cz + 1.4, 0, { Tier = 1 })
	local bx = cx + rw / 2 - 1.4
	k:merge(C.barrel(), bx, y, cz - 1.6)
	k:merge(C.barrel(), bx, y, cz + 0.4)
	k:merge(C.sack(P.saffron.m), bx - 0.4, y, cz - rd / 2 + 1.4)
	k:merge(C.sack(P.cream), bx - 2, y, cz - rd / 2 + 1.2)
	k:anchor("Loot", cx, y + 0.4, cz - rd / 2 + 1.6, 0, { Tier = 1 })
end

-- a front porch (Dead Rails' town houses): plank deck, posts, a lean-to plank roof over the whole front
function Bd.porch(k, w, d, depth, accent)
	local z = -d / 2 - depth / 2
	k:block(P.wood.m, w - 2, 0.5, depth, 0, 0.6, z)
	for i = 0, math.floor((w - 2) / 1.2) - 1 do
		k:block(P.wood.l, 0.1, 0.06, depth - 0.2, -w / 2 + 1.6 + i * 1.2, 0.88, z, 0, { smooth = true, nc = true })
	end
	local n = math.max(3, math.floor(w / 7))
	local hh = Bd.DOOR_H + 2.2
	for i = 0, n - 1 do
		local x = -w / 2 + 1.6 + i * (w - 3.2) / (n - 1)
		k:block(P.wood.d, 0.7, hh, 0.7, x, hh / 2 + 0.85, -d / 2 - depth + 0.5)
		k:block(P.wood.d, 0.25, 1.6, 0.25, x + 0.6, hh - 0.2, -d / 2 - depth + 1.1, 0, { roll = -45 })
	end
	k:block(P.wood.m, w - 1, 0.6, 0.7, 0, hh + 1.1, -d / 2 - depth + 0.5)
	k:block(P.wood.l, w, 0.35, depth + 1.4, 0, hh + 1.9, z - 0.3, 0, { pitch = -12 })
	k:block(accent, w + 0.1, 0.6, 0.2, 0, hh + 1.35, -d / 2 - depth - 0.35, 0, { smooth = true })
	for _, s in { -1, 1 } do
		k:block(P.wood.l, 0.4, 1.1, depth - 1, s * (w / 2 - 1.2), 1.4, z - 0.3)
	end
	k:merge(C.barrel(), w / 2 - 2.4, 0.85, z + 0.8)
	k:anchor("Loot", -w / 2 + 2.6, 1.2, z + 0.6, 0, { Tier = 1 })
end

-- a player-scale house (v12, Dead Rails sized): a big hall in front, a bedroom and a storeroom behind an inner wall
-- with two doorways; v1 with a porch, v2 with a walled yard and roof stair, v3 two storeys with an upper room.
-- o.w / o.d below 22 give the old one-room house (hamlets).
function Bd.house(v, seed, o)
	o = o or {}
	local rng = Rng.new(seed or (1500 + v))
	local k = Kit.prop(o.name or "House")
	local w = o.w or (if v == 3 then 36 else 34)
	local d = o.d or (if v == 3 then 30 else 28)
	local walls = { P.stone.m, P.stone.ml, P.adobe.l, P.sand.ml }
	local wall = o.wall or walls[rng:int(1, #walls)]
	local accent = ({ P.teal.m, P.cobalt.m, P.madder.m, P.saffron.m })[rng:int(1, 4)]
	local rooms = w >= 26 and d >= 22
	local T = Bd.WALL
	Bd.shell(k, { w = w, d = d, wall = wall, band = accent, shutter = accent, door = if v == 2 then -w / 4 else 0, corner = if rooms then Bd.CORNER else 2.2 })
	local y = Bd.PLINTH
	if rooms and o.inside ~= false then
		local zp = d * 0.06
		local iw = w - 2 * T
		local base = y
		local hall = zp - T / 2 - (-d / 2 + T)
		local dx = iw / 4
		Bd.face(k, CFrame.new(0, base, zp), iw, Bd.STOREY, T, { { x = -dx, w = Bd.DOOR_W, y0 = 0, y1 = Bd.DOOR_H }, { x = dx, w = Bd.DOOR_W, y0 = 0, y1 = Bd.DOOR_H } }, wall)
		for _, x in { -dx, dx } do
			doorFrame(k, CFrame.new(0, base, zp), x, Bd.DOOR_W, Bd.DOOR_H, T)
		end
		local backIn = d / 2 - T
		local rd = backIn - (zp + T / 2)
		local rz = (zp + T / 2 + backIn) / 2
		Bd.face(k, CFrame.new(0, base, rz) * CFrame.Angles(0, rad(90), 0), rd, Bd.STOREY, T, {}, wall)
		k:raw("Block", Vector3.new(T + 0.2, 0.5, rd), CFrame.new(0, base + Bd.STOREY - 1.4, rz), accent, { smooth = true })
		local sub = Kit.prop("Hall")
		Bd.furnish(sub, w, hall + 2 * T, y, rng, accent)
		k:merge(sub, 0, 0, -d / 2 + T + hall / 2)
		local rw = iw / 2 - T / 2
		Bd.bedroom(k, -iw / 4 - T / 4, rz, rw, rd, y, accent)
		Bd.storeroom(k, iw / 4 + T / 4, rz, rw, rd, y, rng)
		k.chestAt = { iw / 4 + T / 4, rz + 0.4 }
		k:anchor("Loot", -w / 2 + T + 2.2, y + 0.4, -d / 2 + T + 1.8, 0, { Tier = 1 })
	elseif o.inside ~= false then
		Bd.furnish(k, w, d, y, rng, accent)
		k:anchor("Loot", 0, 1.2, 2, 0, { Tier = 1 })
	else
		k:anchor("Loot", 0, 1.2, 2, 0, { Tier = 1 })
	end
	local top = Bd.PLINTH + Bd.STOREY + 0.8
	if v == 2 or v == 3 then
		Bd.stair(k, w / 2 + 2.2, -d / 2 + 1, top, P.adobe.md)
		if rooms then
			local ax, az = w / 2 - 7, d / 2 - 6
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					k:block(P.wood.d, 0.5, 6, 0.5, ax + sx * 4, top + 3, az + sz * 3)
				end
			end
			for i = 0, 3 do
				k:block(i % 2 == 0 and accent or P.cream, 2.2, 0.25, 7, ax - 3.3 + i * 2.2, top + 6.1, az, 0, { smooth = true })
			end
			k:block(P.madder.m, 7, 0.1, 5, ax, top + 0.05, az, 0, { smooth = true })
			k:merge(C.crate(rng:int(1, 99)), w / 2 - 4, top, d / 2 - 4, 20)
			k:anchor("Loot", w / 2 - 6.5, top + 0.4, d / 2 - 3.5, 0, { Tier = 1 })
		end
	end
	if v == 2 then
		local yw = 16
		k:block(wall, 1.4, 3.2, d + 6, -w / 2 - yw, 1.6, 3)
		k:block(wall, yw, 3.2, 1.4, -w / 2 - yw / 2, 1.6, d / 2 + 6)
		k:block(wall, yw - 6, 3.2, 1.4, -w / 2 - yw / 2 - 3, 1.6, -d / 2)
		for _, z in { -d / 2, d / 2 + 6 } do
			k:chamfer(P.adobe.l, 2.6, 4, 2.6, -w / 2 - yw, 0, z, 0.5)
		end
		k:block(P.stone.m, 6, 1.4, 2, -w / 2 - yw / 2, 0.7, d / 2 + 4)
		k:block(P.water, 5.2, 0.2, 1.3, -w / 2 - yw / 2, 1.32, d / 2 + 4, 0, { smooth = true, name = "Water" })
		k:merge(Bd.palm(15, rng:int(1, 999)), -w / 2 - yw + 3, 0, -d / 2 + 4)
		k:merge(C.sack(P.cream), -w / 2 - 4, 0, d / 2 + 2)
		k:anchor("Loot", -w / 2 - yw / 2, 0.4, 2, 0, { Tier = 1 })
	end
	if v == 3 then
		local uw, ud = even(w * 0.5), even(d * 0.55)
		k:merge((function()
			local u = Kit.prop("Upper")
			Bd.shell(u, { w = uw, d = ud, y = top - Bd.PLINTH, h = 13, wall = wall, band = accent, shutter = accent, door = 0, windows = 1, corner = 2.4 })
			u:block(P.madder.m, uw - 6, 0.1, ud - 6, 0, top + 0.25, 0, 0, { smooth = true })
			u:merge(C.crate(rng:int(1, 99)), uw / 2 - 3, top + 0.2, ud / 2 - 3)
			u:anchor("Loot", 0, top + 0.6, 1, 0, { Tier = 1 })
			return u
		end)(), -w / 2 + uw / 2 + 1, 0, d / 2 - ud / 2 - 1)
	end
	local porch = rooms and v ~= 2
	if porch then
		Bd.porch(k, w, d, 6, accent)
	else
		local ax = if v == 2 then -w / 4 else 0
		for i = 0, 3 do
			k:block(i % 2 == 0 and accent or P.cream, 2.2, 0.25, 4, ax - 3.3 + i * 2.2, Bd.DOOR_H + 1.6, -d / 2 - 2, 0, { pitch = 14, smooth = true })
		end
		for _, s in { -1, 1 } do
			k:cylV(P.wood.m, Bd.DOOR_H + 1.4, 0.4, ax + s * 4.2, 0, -d / 2 - 3.8)
		end
	end
	if rooms then
		local dx = if v == 2 then -w / 4 else 0
		for _, s in { -1, 1 } do
			k:merge(C.lantern(1, 1), dx + s * (Bd.DOOR_W / 2 + 1.4), Bd.DOOR_H - 0.6, -d / 2 - 0.5)
		end
	end
	local front = if porch then -d / 2 - 7.4 else -d / 2 - 1.6
	k:merge(C.pot(P.adobe.l, accent, 0.9), w / 2 - 1.6, 0, front)
	k:merge(C.pot(P.adobe.m, P.saffron.m, 0.7), w / 2 - 3, 0, front + 0.3)
	k:merge(C.crate(rng:int(1, 99)), -w / 2 + 1.6, 0, front - 0.4, rng:range(-15, 15))
	return k
end

-- storeroom: one door, no windows at the back, a lean-to with firewood
function Bd.shed(v, seed)
	local rng = Rng.new(seed or (1700 + v))
	local k = Kit.prop("Shed")
	local w, d = 14, 12
	local wall = if v == 1 then P.adobe.ml else P.stone.ml
	Bd.shell(k, { w = w, d = d, h = 12.5, wall = wall, band = P.wood.m, shutter = P.wood.m, windows = 0 })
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
	Bd.shell(k, { w = w, d = d, wall = P.stone.ml, broken = rng, door = -3 })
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
