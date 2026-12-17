-- Ground pieces for the big stops, built the classic stud way: every lawn, yard and pond is a noisy oval cut
-- into rows of stud-topped blocks on a fixed grid, so its edge steps like a pixel island instead of a stack of
-- discs. Each layer has its own height, so nothing z-fights and the layers read as low terraces:
-- pond bed 0.1, wet sand 0.2, dry grass 0.35, grass 0.5, shore step 0.6, lush 0.65, path 0.7, pond rim 1.2.
-- A pond's water is real Terrain water: the pond leaves invisible "Water" markers (tagged Terrain) that the
-- server fills when the stop loads; the rim stands above the surface and hides the water's blocky edge.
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
O.RIM = rgb(196, 160, 112)
O.BED = rgb(92, 120, 96)

O.H = { bed = 0.1, wet = 0.2, dry = 0.35, grass = 0.5, shore = 0.6, lush = 0.65, path = 0.7, rim = 1.2, water = 1.0, plaza = 0.42 }

-- the grid step for a patch: coarse for big fields, fine for small ponds
function O.cell(rx, rz)
	local small = math.min(rx, rz)
	if small >= 24 then
		return 4
	elseif small >= 6 then
		return 2
	end
	return 1
end

-- the shape: an oval whose radius wobbles with a few slow waves (seeded, so a patch looks the same every build)
local function shape(seed, wob)
	local rng = Rng.new(seed)
	local p1, p2, p3 = rng:range(0, 6.28), rng:range(0, 6.28), rng:range(0, 6.28)
	return function(a)
		return 1 + wob * (0.55 * sin(2 * a + p1) + 0.3 * sin(3 * a + p2) + 0.15 * sin(5 * a + p3))
	end
end

-- the patch as row runs {x0, x1, z} of cells c wide; with hole = {rx, rz} the inner oval (same wobble) is left out
function O.runs(cx, cz, rx, rz, seed, c, wob, hole)
	local r = shape(seed, wob or 0.16)
	local out = {}
	local x0 = math.floor((cx - rx * 1.3) / c) * c
	local z0 = math.floor((cz - rz * 1.3) / c) * c
	local nx = math.ceil(rx * 2.6 / c) + 1
	local nz = math.ceil(rz * 2.6 / c) + 1
	local function inside(x, z, ex, ez)
		local dx, dz = (x - cx) / ex, (z - cz) / ez
		return math.sqrt(dx * dx + dz * dz) <= r(math.atan2(dz, dx))
	end
	for j = 0, nz do
		local z = z0 + (j + 0.5) * c
		local run = nil
		for i = 0, nx do
			local x = x0 + (i + 0.5) * c
			local on = inside(x, z, rx, rz) and not (hole and inside(x, z, hole[1], hole[2]))
			if on then
				if run then
					run[2] = x + c / 2
				else
					run = { x - c / 2, x + c / 2, z }
				end
			elseif run then
				table.insert(out, run)
				run = nil
			end
		end
		if run then
			table.insert(out, run)
		end
	end
	return out
end

local function lay(k, col, runs, c, y0, h, o)
	for _, q in runs do
		k:block(col, q[2] - q[1], h, c, (q[1] + q[2]) / 2, y0 + h / 2, q[3], 0, o)
	end
end

-- an irregular patch of stud blocks h tall standing on the ground
function O.blob(k, col, cx, cz, rx, rz, h, seed, o)
	o = o or {}
	local c = o.cell or O.cell(rx, rz)
	lay(k, col, O.runs(cx, cz, rx, rz, seed, c, if o.soft then 0.08 else 0.16, o.hole), c, 0, h, { name = o.name, smooth = o.smooth })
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
		O.blob(k, O.LUSH, cx + cos(a) * rx * f, cz + sin(a) * rz * f, rx * 0.2, rz * 0.16, H.lush, rng:int(1, 9999))
	end
end

-- a packed-sand yard under a house or a stall row: lighter sand, irregular
O.YARD = R.Color3.fromRGB(236, 204, 150)
function O.yard(k, cx, cz, rx, rz, seed)
	O.blob(k, O.YARD, cx, cz, rx, rz, O.H.wet, seed, { ring = 5, soft = true })
end

-- grass only round water: a green rim a little wider than the pond, then the pond on top
function O.waterGarden(k, cx, cz, rx, rz, seed)
	local hole = { rx + 1.5, rz + 1.5 }
	O.blob(k, O.DRY, cx, cz, rx + 12, rz + 9, O.H.dry, seed + 50, { hole = hole })
	O.blob(k, O.GRASS, cx, cz, rx + 8, rz + 6, O.H.grass, seed + 51, { hole = hole })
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
			k:block(col, w, h, len, (p[1] + q[1]) / 2, h / 2, (p[2] + q[2]) / 2, math.deg(math.atan2(dx, dz)))
		end
	end
end

-- a pond: a low sandy step, a raised rim, a green bed and real water inside it; reeds and stones round the rim
function O.pond(k, cx, cz, rx, rz, seed)
	local H = O.H
	local c = O.cell(rx, rz)
	lay(k, O.SHORE, O.runs(cx, cz, rx + 5, rz + 5, seed, c, 0.12, { rx + 1.5, rz + 1.5 }), c, 0, H.shore)
	lay(k, O.RIM, O.runs(cx, cz, rx + 2, rz + 2, seed, c, 0.12, { rx, rz }), c, 0, H.rim)
	local inner = O.runs(cx, cz, rx, rz, seed, c, 0.12)
	lay(k, O.BED, inner, c, 0, H.bed)
	-- the water's markers reach under the rim so the Terrain fill has no gap at the edge
	local wet = O.runs(cx, cz, rx + 1, rz + 1, seed, c, 0.12)
	lay(k, P.water, wet, c, 0, H.water, { name = "Water", smooth = true, tr = 1, nc = true, attrs = { Terrain = true, Pond = seed } })
	local rng = Rng.new(seed + 2)
	for i = 1, 9 do
		local a = rng:range(0, math.pi * 2)
		local f = rng:range(1.0, 1.15)
		if i % 3 == 0 then
			k:merge(J.rock(rng:int(1, 999), 0.7), cx + cos(a) * (rx + 3.5) * f, H.shore, cz + sin(a) * (rz + 3.5) * f)
		else
			k:merge(J.reeds(rng:int(1, 999)), cx + cos(a) * (rx + 1) * f, H.rim, cz + sin(a) * (rz + 1) * f)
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
