-- Organic ground pieces for the big stops: lawns and ponds made of overlapping discs (never a square patch),
-- dirt paths with round joints, palm groves. All flat pieces stack in thin layers so nothing z-fights:
-- wet sand 0.12, dry grass 0.2, grass 0.26, lush 0.3, path 0.36, shore 0.38, water 0.46.
local R = require("../lib/rbx")
local P = require("../lib/Pal")
local Rng = require("../lib/Rng")
local J = require("./Props")

local rgb = R.Color3.fromRGB
local sin, cos, rad = math.sin, math.cos, math.rad

local O = {}

O.WET = rgb(216, 170, 110)
O.DRY = rgb(178, 170, 90)
O.GRASS = P.palm.m
O.LUSH = P.palm.l
O.PATH = rgb(178, 124, 78)
O.SHORE = P.sand.l

O.H = { wet = 0.12, dry = 0.2, grass = 0.26, lush = 0.3, path = 0.36, shore = 0.38, water = 0.46, plaza = 0.42 }

-- an irregular round patch: discs along the long axis plus a wobbly ring of discs round the edge
function O.blob(k, col, cx, cz, rx, rz, h, seed, o)
	o = o or {}
	local rng = Rng.new(seed)
	local small = math.min(rx, rz)
	local n = math.max(1, math.floor(rx / rz + 0.5))
	for i = 0, n - 1 do
		local t = if n == 1 then 0 else (i / (n - 1)) * 2 - 1
		k:cylV(col, h, small * 1.7, cx + t * (rx - small * 0.85), 0, cz, o)
	end
	local m = o.ring or 11
	for i = 0, m - 1 do
		local a = rad(i * 360 / m + rng:range(-12, 12))
		local f = if o.soft then rng:range(0.42, 0.55) else rng:range(0.62, 0.8)
		local d = small * (if o.soft then rng:range(0.85, 1.05) else rng:range(0.5, 0.78))
		k:cylV(col, h, d, cx + cos(a) * rx * f, 0, cz + sin(a) * rz * f, o)
	end
end

-- a whole oasis floor: wet sand edge, dry grass, grass, and a few lush spots
function O.lawn(k, cx, cz, rx, rz, seed)
	local H = O.H
	O.blob(k, O.WET, cx, cz, rx * 1.08, rz * 1.08, H.wet, seed)
	O.blob(k, O.DRY, cx, cz, rx, rz, H.dry, seed + 1)
	O.blob(k, O.GRASS, cx, cz, rx * 0.84, rz * 0.84, H.grass, seed + 2)
	local rng = Rng.new(seed + 3)
	for _ = 1, 4 do
		local a = rng:range(0, math.pi * 2)
		local f = rng:range(0.25, 0.6)
		O.blob(k, O.LUSH, cx + cos(a) * rx * f, cz + sin(a) * rz * f, rx * 0.2, rz * 0.16, H.lush, rng:int(1, 9999), { ring = 6 })
	end
end

-- a packed-sand yard under a house or a stall row: lighter sand, irregular
O.YARD = R.Color3.fromRGB(236, 204, 150)
function O.yard(k, cx, cz, rx, rz, seed)
	O.blob(k, O.YARD, cx, cz, rx, rz, O.H.wet, seed, { ring = 5, soft = true })
end

-- grass only round water: a green rim a little wider than the pond, then the pond on top
function O.waterGarden(k, cx, cz, rx, rz, seed)
	O.blob(k, O.DRY, cx, cz, rx + 12, rz + 9, O.H.dry, seed + 50)
	O.blob(k, O.GRASS, cx, cz, rx + 8, rz + 6, O.H.grass, seed + 51)
	O.pond(k, cx, cz, rx, rz, seed)
end

-- a dirt path through points {x, z}, w wide, round at every joint
function O.path(k, pts, w, col)
	col = col or O.PATH
	local h = O.H.path
	for i, p in pts do
		k:cylV(col, h, w, p[1], 0, p[2])
		local q = pts[i + 1]
		if q then
			local dx, dz = q[1] - p[1], q[2] - p[2]
			local len = math.sqrt(dx * dx + dz * dz)
			k:block(col, w, h, len, (p[1] + q[1]) / 2, h / 2, (p[2] + q[2]) / 2, math.deg(math.atan2(dx, dz)), { smooth = true })
		end
	end
end

-- a pond: a sandy shore, irregular water, reeds and stones round it
function O.pond(k, cx, cz, rx, rz, seed)
	local H = O.H
	O.blob(k, O.SHORE, cx, cz, rx + 3, rz + 3, H.shore, seed)
	O.blob(k, P.water, cx, cz, rx, rz, H.water, seed + 1, { name = "Water", smooth = true })
	local rng = Rng.new(seed + 2)
	for i = 1, 9 do
		local a = rng:range(0, math.pi * 2)
		local f = rng:range(0.95, 1.15)
		if i % 3 == 0 then
			k:merge(J.rock(rng:int(1, 999), 0.7), cx + cos(a) * (rx + 2) * f, 0, cz + sin(a) * (rz + 2) * f)
		else
			k:merge(J.reeds(rng:int(1, 999)), cx + cos(a) * rx * f, 0, cz + sin(a) * rz * f)
		end
	end
end

-- a palm grove: n palms round a point, big ones in the middle, a bush or two under them
function O.grove(k, cx, cz, n, spread, seed, scale)
	local rng = Rng.new(seed)
	scale = scale or 1.35
	for i = 0, n - 1 do
		local a = rad(i * 360 / n + rng:range(-20, 20))
		local d = if i == 0 then 0 else spread * rng:range(0.55, 1)
		local h = rng:range(14, 20)
		k:merge(J.palm(h, rng:int(1, 999)), cx + cos(a) * d, 0, cz + sin(a) * d, rng:range(0, 360), scale * rng:range(0.9, 1.1))
	end
	for _ = 1, math.max(1, n // 2) do
		local a = rng:range(0, math.pi * 2)
		k:merge(J.bush(rng:int(1, 999), 1.3), cx + cos(a) * spread * 0.6, 0, cz + sin(a) * spread * 0.6)
	end
end

-- yaw (degrees) that turns a model's front (-Z) at (x, z) towards (tx, tz)
function O.face(x, z, tx, tz)
	return math.deg(math.atan2(x - tx, z - tz))
end

-- a lamp post on a stone foot, lantern hanging from a short arm
function O.lamp(k, x, z, C)
	k:chamfer(P.stone.m, 1.6, 0.8, 1.6, x, 0, z, 0.3)
	k:block(P.wood.d, 0.6, 8, 0.6, x, 4.6, z)
	k:block(P.wood.d, 2, 0.4, 0.4, x + 0.9, 8.4, z)
	k:merge(C.lantern(1.2, 1), x + 1.7, 6.9, z)
end

return O
