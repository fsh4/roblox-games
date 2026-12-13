-- D2 / D3 / D4 / J2: the route of one journey. The road spine is a smooth seeded curve (no kinks); the desert around it
-- is a seeded dune height field (terrain), flattened along the road and under every placed site. Sites (stops, the big
-- place, roadside props, far landmarks) are placed by a seeded plan in the D4 distance bands. Lune (map previews,
-- tests) and the game run the same code, so a seed gives the same world everywhere.
local ok, lune = pcall(require, "@lune/roblox")
local CFrame = if ok then lune.CFrame else CFrame
local Vector3 = if ok then lune.Vector3 else Vector3

local Journey = {
	KM = 275,
	REGION_LEN = 5500,
	REGION_NAME = "Oasis Shore",
	ROAD_W = 16,
	GAP = 10, -- studs between camels in the katar
	WAIT_SLOW = 120, -- D4: a player this far from the caravan slows it ...
	WAIT_STOP = 200, -- ... and this far stops it
	NOWAIT_TIME = 90, -- "go on without waiting" lasts this long
	DEPART_TIME = 20,
	REST_TIME = 25,
	HEAD_ACCEL = 6,
	ORIGIN = CFrame.new(3000, 0, 0),
	STEP = 10, -- spine sample spacing
	PAD = 600, -- spine runs this far before 0 and past the end
	CELL = 96, -- spine lookup grid
	ROAD_FLAT = 14, -- dunes start this far from the road centre ...
	ROAD_RAMP = 90, -- ... and reach full height here
	VOX = 4,
	TILE = 256,
	Y0 = -8,
	Y1 = 80,
}

local floor, abs, sqrt, sin, cos, rad, clamp = math.floor, math.abs, math.sqrt, math.sin, math.cos, math.rad, math.clamp

local function lcg(seed)
	local state = math.max(1, floor(seed) % 2147483647)
	return function()
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end
Journey.rng = lcg

local function smooth(e0, e1, x)
	local t = clamp((x - e0) / (e1 - e0), 0, 1)
	return t * t * (3 - 2 * t)
end
Journey.smoothstep = smooth

-- Perlin noise (2D), own permutation so Lune and the engine agree --------------------------------------
local perm = {}
do
	local r = lcg(1337)
	local p = {}
	for i = 0, 255 do
		p[i] = i
	end
	for i = 255, 1, -1 do
		local j = floor(r() * (i + 1))
		p[i], p[j] = p[j], p[i]
	end
	for i = 0, 511 do
		perm[i] = p[i % 256]
	end
end
local GX = { 1, -1, 1, -1, 1, -1, 0, 0 }
local GZ = { 1, 1, -1, -1, 0, 0, 1, -1 }

local function grad(h, x, z)
	local k = h % 8 + 1
	return GX[k] * x + GZ[k] * z
end

local function fade(t)
	return t * t * t * (t * (t * 6 - 15) + 10)
end

function Journey.noise(x, z)
	local xi, zi = floor(x), floor(z)
	local xf, zf = x - xi, z - zi
	xi, zi = xi % 256, zi % 256
	local u, v = fade(xf), fade(zf)
	local aa = perm[perm[xi] + zi]
	local ab = perm[perm[xi] + zi + 1]
	local ba = perm[perm[xi + 1] + zi]
	local bb = perm[perm[xi + 1] + zi + 1]
	local x1 = grad(aa, xf, zf) + u * (grad(ba, xf - 1, zf) - grad(aa, xf, zf))
	local x2 = grad(ab, xf, zf - 1) + u * (grad(bb, xf - 1, zf - 1) - grad(ab, xf, zf - 1))
	return (x1 + v * (x2 - x1)) * 1.1
end
local noise = Journey.noise

-- spine ------------------------------------------------------------------------------------------------

-- a smooth road: heading = two slow sine swings, integrated every STEP studs. s = studs from the start (0)
function Journey.spine(seed, origin)
	local r = lcg(seed * 7 + 3)
	local a1, w1, p1 = rad(15 + r() * 8), 1300 + r() * 500, r() * math.pi * 2
	local a2, w2, p2 = rad(6 + r() * 4), 520 + r() * 160, r() * math.pi * 2
	local len = Journey.REGION_LEN
	local function heading(s)
		local t = a1 * sin(2 * math.pi * s / w1 + p1) + a2 * sin(2 * math.pi * s / w2 + p2)
		local t0 = a1 * sin(p1) + a2 * sin(p2)
		return t - t0
	end
	local o = (origin or Journey.ORIGIN).Position
	local step, pad = Journey.STEP, Journey.PAD
	local n0 = pad / step
	local n = (len + 2 * pad) / step + 1
	local xs, zs, hx, hz = {}, {}, {}, {}
	local i0 = n0 + 1
	xs[i0], zs[i0] = o.X, o.Z
	for i = 1, n do
		local s = (i - 1) * step - pad
		local th = heading(s)
		hx[i], hz[i] = -sin(th), -cos(th)
	end
	for i = i0 + 1, n do
		local th = heading((i - 1.5) * step - pad)
		xs[i], zs[i] = xs[i - 1] - sin(th) * step, zs[i - 1] - cos(th) * step
	end
	for i = i0 - 1, 1, -1 do
		local th = heading((i - 0.5) * step - pad)
		xs[i], zs[i] = xs[i + 1] + sin(th) * step, zs[i + 1] + cos(th) * step
	end
	local sp = { xs = xs, zs = zs, hx = hx, hz = hz, n = n, length = len, seed = seed, grid = {} }
	local cell = Journey.CELL
	for i = 1, n - 1 do
		local key = floor((xs[i] + xs[i + 1]) / 2 / cell) .. "," .. floor((zs[i] + zs[i + 1]) / 2 / cell)
		local list = sp.grid[key]
		if not list then
			list = {}
			sp.grid[key] = list
		end
		table.insert(list, i)
	end
	return sp
end

-- point and heading on the road centre at distance s
function Journey.pointAt(sp, s)
	local f = (s + Journey.PAD) / Journey.STEP + 1
	f = clamp(f, 1, sp.n - 0.0001)
	local i = floor(f)
	local t = f - i
	local x = sp.xs[i] + (sp.xs[i + 1] - sp.xs[i]) * t
	local z = sp.zs[i] + (sp.zs[i + 1] - sp.zs[i]) * t
	local dx = sp.hx[i] + (sp.hx[i + 1] - sp.hx[i]) * t
	local dz = sp.hz[i] + (sp.hz[i + 1] - sp.hz[i]) * t
	local m = sqrt(dx * dx + dz * dz)
	return Vector3.new(x, 0, z), Vector3.new(dx / m, 0, dz / m)
end

-- world position of (s, lateral); +lat = right of travel
function Journey.at(sp, s, lat)
	local p, d = Journey.pointAt(sp, s)
	return Vector3.new(p.X - d.Z * lat, 0, p.Z + d.X * lat), d
end

local function segTest(sp, i, x, z)
	local ax, az = sp.xs[i], sp.zs[i]
	local bx, bz = sp.xs[i + 1], sp.zs[i + 1]
	local ex, ez = bx - ax, bz - az
	local t = clamp(((x - ax) * ex + (z - az) * ez) / (ex * ex + ez * ez), 0, 1)
	local px, pz = ax + ex * t, az + ez * t
	local dx, dz = x - px, z - pz
	return dx * dx + dz * dz, t, ex, ez
end

-- nearest road point: s, signed lateral (+ right of travel), flat distance. Grid first, full scan if far.
function Journey.project(sp, pos, nearOnly)
	local x, z = pos.X, pos.Z
	local cell = Journey.CELL
	local cx, cz = floor(x / cell), floor(z / cell)
	local best, bi, bt, bex, bez = math.huge, nil, 0, 0, 0
	for ix = cx - 1, cx + 1 do
		for iz = cz - 1, cz + 1 do
			local list = sp.grid[ix .. "," .. iz]
			if list then
				for _, i in list do
					local d2, t, ex, ez = segTest(sp, i, x, z)
					if d2 < best then
						best, bi, bt, bex, bez = d2, i, t, ex, ez
					end
				end
			end
		end
	end
	if not bi then
		if nearOnly then
			return nil, nil, math.huge
		end
		for i = 1, sp.n - 1 do
			local d2, t, ex, ez = segTest(sp, i, x, z)
			if d2 < best then
				best, bi, bt, bex, bez = d2, i, t, ex, ez
			end
		end
	end
	local s = (bi - 1 + bt) * Journey.STEP - Journey.PAD
	local px, pz = sp.xs[bi] + bex * bt, sp.zs[bi] + bez * bt
	local m = sqrt(bex * bex + bez * bez)
	local lat = ((x - px) * -bez + (z - pz) * bex) / m
	return s, lat, sqrt(best)
end

-- terrain ----------------------------------------------------------------------------------------------

-- raw dune field: long wind-aligned ridges (sharp crests from |noise|) on a slow swell, never below 0
function Journey.dune(x, z)
	local u = x * 0.906 + z * 0.423
	local v = -x * 0.423 + z * 0.906
	local n1 = noise(u / 150 + 11.3, v / 430 - 4.1)
	local ridge = 1 - abs(n1)
	ridge = ridge * ridge * ridge
	local big = noise(x / 1100 + 3.7, z / 1100 + 9.2) * 0.5 + 0.5
	local n2 = noise(u / 62 - 2.2, v / 150 + 6.6)
	local ripple = 1 - abs(n2)
	local h = (10 + 34 * big) * ridge + 2.5 * ripple * ripple + 3 * big
	return math.max(h, 0)
end

-- terrain height and material at (x, z). plan.flats flattens sites and side trails; nil plan = road only.
-- materials: "Road" (packed ground), "Trail", "Grass" (oasis), "Sand"
function Journey.column(sp, plan, x, z)
	local s, lat, d = Journey.project(sp, Vector3.new(x, 0, z), true)
	local alat = if s then abs(lat) else math.huge
	local edge = 9 + 1.6 * noise(x / 23, z / 23)
	local mask = smooth(Journey.ROAD_FLAT, Journey.ROAD_RAMP, alat)
	local mat = if alat < edge then "Road" else "Sand"
	if s and (s < -40 or s > sp.length + 40) then
		mask = math.max(mask, smooth(40, 160, if s < 0 then -s else s - sp.length))
		if mat == "Road" and (s < -60 or s > sp.length + 60) then
			mat = "Sand"
		end
	end
	if plan then
		for _, f in plan.flats do
			local dd
			if f.bx then
				local ex, ez = f.bx - f.x, f.bz - f.z
				local t = clamp(((x - f.x) * ex + (z - f.z) * ez) / (ex * ex + ez * ez), 0, 1)
				local px, pz = f.x + ex * t, f.z + ez * t
				dd = sqrt((x - px) ^ 2 + (z - pz) ^ 2)
			else
				dd = sqrt((x - f.x) ^ 2 + (z - f.z) ^ 2)
			end
			if dd < f.r + f.ramp then
				mask = math.min(mask, smooth(f.r, f.r + f.ramp, dd))
				if f.mat and dd < f.matR + 2 * noise(x / 17, z / 17) and mat ~= "Road" then
					mat = f.mat
				end
			end
		end
	end
	local h = 0
	if mask > 0 then
		h = Journey.dune(x, z) * mask
	end
	return h, mat
end

-- plan -------------------------------------------------------------------------------------------------

-- D3 stops of Region 1 and their sizes. Title is what the trail signpost says.
Journey.STOP_KINDS = {
	{ kind = "Well", title = "OLD WELL", r = 22 },
	{ kind = "DateGarden", title = "DATE GARDEN", r = 34, mat = "Grass" },
	{ kind = "Market", title = "VILLAGE MARKET", r = 36 },
	{ kind = "WaterMill", title = "WATER MILL", r = 32, mat = "Grass" },
	{ kind = "ShepherdHut", title = "SHEPHERD'S HUT", r = 28 },
}
Journey.BIG_KIND = { kind = "OasisVillage", title = "ABANDONED VILLAGE", r = 70, mat = "Grass" }
Journey.ROADSIDE = { { "Bush", 30 }, { "Rock", 24 }, { "PalmPair", 12 }, { "Bones", 9 }, { "Cairn", 8 }, { "Shrub", 12 }, { "Wreck", 5 } }
Journey.FAR = { { "Mesa", 34 }, { "Spire", 18 }, { "PalmOasis", 20 }, { "Ruin", 12 }, { "RockGroup", 16 } }
Journey.FAR_R = { Mesa = 46, Spire = 16, PalmOasis = 36, Ruin = 26, RockGroup = 22 }
Journey.VARIANTS = { Bush = 3, Rock = 3, PalmPair = 3, Bones = 2, Cairn = 2, Shrub = 3, Wreck = 2, Mesa = 4, Spire = 3, PalmOasis = 2, Ruin = 2, RockGroup = 3 }
Journey.BANDS = { roadside = { 10, 40 }, stop = { 60, 150 }, big = { 200, 400 } }

local function pick(r, list)
	local total = 0
	for _, e in list do
		total += e[2]
	end
	local x = r() * total
	for _, e in list do
		x -= e[2]
		if x <= 0 then
			return e[1]
		end
	end
	return list[#list][1]
end

local function yawTo(fx, fz)
	return math.atan2(-fx, -fz)
end

-- every site of this run. Each: kind, variant, s, lat, x, z, yaw (radians, model front -Z faces yaw), r, tier, title
function Journey.plan(sp, seed)
	local r = lcg(seed * 13 + 5)
	local len = sp.length
	local plan = { places = {}, flats = {}, stops = {} }
	local function add(p)
		local pos, dir = Journey.at(sp, p.s, p.lat)
		p.x, p.z = pos.X, pos.Z
		if p.face == "road" then
			local road = Journey.pointAt(sp, p.s)
			p.yaw = yawTo(road.X - p.x, road.Z - p.z)
		elseif p.face == "travel" then
			p.yaw = yawTo(dir.X, dir.Z)
		elseif p.face == "back" then
			p.yaw = yawTo(-dir.X, -dir.Z)
		else
			p.yaw = r() * math.pi * 2
		end
		p.variant = p.variant or 1
		table.insert(plan.places, p)
		return p
	end
	local function free(x, z, rad0, ignoreTiny)
		for _, q in plan.places do
			if not (ignoreTiny and q.tier == 0) then
				local need = rad0 + q.r + 6
				if (q.x - x) ^ 2 + (q.z - z) ^ 2 < need * need then
					return false
				end
			end
		end
		for _, f in plan.flats do
			if f.bx then
				local ex, ez = f.bx - f.x, f.bz - f.z
				local t = clamp(((x - f.x) * ex + (z - f.z) * ez) / (ex * ex + ez * ez), 0, 1)
				local px, pz = f.x + ex * t, f.z + ez * t
				if (x - px) ^ 2 + (z - pz) ^ 2 < (rad0 + f.r + 4) ^ 2 then
					return false
				end
			end
		end
		return true
	end
	local function site(def, s, lat, tier)
		local p = add({ kind = def.kind, title = def.title, s = s, lat = lat, r = def.r, tier = tier, face = "road" })
		table.insert(plan.flats, { x = p.x, z = p.z, r = def.r + 6, ramp = 50, mat = def.mat, matR = def.r * 0.9 })
		local side = if lat > 0 then 1 else -1
		local from = Journey.at(sp, s, side * 6)
		local to = Journey.at(sp, s, lat - side * def.r * 0.6)
		table.insert(plan.flats, { x = from.X, z = from.Z, bx = to.X, bz = to.Z, r = 4, ramp = 26, mat = "Trail", matR = 3.2 })
		add({ kind = "Signpost", title = def.title, s = s - 14, lat = side * 13, r = 2, tier = 0, face = "travel" })
		return p
	end

	-- the Han behind the start, the caravanserai at the end (J2: fixed backbone)
	add({ kind = "HanGate", s = -34, lat = 0, r = 60, tier = 3, face = "travel", title = "THE HAN" })
	table.insert(plan.flats, { x = plan.places[1].x, z = plan.places[1].z, r = 70, ramp = 60 })
	local seray = add({ kind = "Caravanserai", s = len + 30, lat = 0, r = 60, tier = 3, face = "back", title = "CARAVANSERAI" })
	table.insert(plan.flats, { x = seray.x, z = seray.z, r = 75, ramp = 60 })

	-- D3/D4/D5: five stops every 3-4 km in a seeded order, side and distance random in the stop band
	local kinds = table.clone(Journey.STOP_KINDS)
	for i = #kinds, 2, -1 do
		local j = floor(r() * i) + 1
		kinds[i], kinds[j] = kinds[j], kinds[i]
	end
	local lastSide = 0
	for k, def in kinds do
		local s = len * k / 6 + (r() * 2 - 1) * 150
		local side = if r() < 0.5 then -1 else 1
		if side == lastSide and r() < 0.6 then
			side = -side
		end
		lastSide = side
		local lat = side * (70 + r() * 45)
		local p = site(def, s, lat, 1)
		table.insert(plan.stops, { name = def.title, kind = def.kind, s = s, place = p })
	end

	-- one big place (D4 band 200-400) between two stops, on the side with room
	do
		local a, b = plan.stops[2].s, plan.stops[4].s
		local s = a + (b - a) * (0.35 + r() * 0.3)
		local near, nd = plan.stops[1], math.huge
		for _, st in plan.stops do
			if math.abs(st.s - s) < nd then
				near, nd = st, math.abs(st.s - s)
			end
		end
		local side = if near.place.lat > 0 then -1 else 1
		local lat = side * (230 + r() * 60)
		local def = Journey.BIG_KIND
		local p = add({ kind = def.kind, title = def.title, s = s, lat = lat, r = def.r, tier = 2, face = "road" })
		table.insert(plan.flats, { x = p.x, z = p.z, r = def.r + 8, ramp = 60, mat = def.mat, matR = def.r * 0.75 })
		local from = Journey.at(sp, s, side * 6)
		local to = Journey.at(sp, s, lat - side * def.r * 0.7)
		table.insert(plan.flats, { x = from.X, z = from.Z, bx = to.X, bz = to.Z, r = 4, ramp = 30, mat = "Trail", matR = 3.2 })
		add({ kind = "Signpost", title = def.title, s = s - 14, lat = side * 13, r = 2, tier = 0, face = "travel" })
		plan.big = p
	end

	-- km stones on the right edge
	for km = 1, floor(len / Journey.KM) - 1 do
		add({ kind = "Milestone", s = km * Journey.KM, lat = 11.5, r = 1.5, tier = 0, face = "road", km = km })
	end

	-- D4 roadside band (10-40): small props in clumps of 1-3, gaps between
	local s = 30
	while s < len - 40 do
		local side = if r() < 0.5 then -1 else 1
		local kind = pick(r, Journey.ROADSIDE)
		local n = if kind == "Wreck" then 1 else 1 + floor(r() * 2.4)
		local lat0 = side * (15 + r() * 22)
		for i = 1, n do
			local ss, ll = s + (i - 1) * (3 + r() * 4), side * clamp(math.abs(lat0) + (r() * 2 - 1) * 4, 12, 38)
			local pos = Journey.at(sp, ss, ll)
			if free(pos.X, pos.Z, 3, true) then
				add({ kind = kind, variant = 1 + floor(r() * Journey.VARIANTS[kind]), s = ss, lat = ll, r = 3, tier = if kind == "Wreck" then 1 else 0 })
			end
		end
		s += 28 + r() * 55
	end

	-- horizon (J1 "few but big"): mesas, spires, palm oases, ruins far out on both sides
	for _, side in { -1, 1 } do
		local fs = -300 + r() * 120
		while fs < len + 300 do
			local kind = pick(r, Journey.FAR)
			local rr = Journey.FAR_R[kind]
			local lat = side * (170 + r() * 260)
			local pos = Journey.at(sp, fs, lat)
			local _, plat = Journey.project(sp, pos)
			if abs(plat) > 140 and free(pos.X, pos.Z, rr) then
				local p = add({ kind = kind, variant = 1 + floor(r() * Journey.VARIANTS[kind]), s = fs, lat = lat, r = rr, tier = 0 })
				if kind == "PalmOasis" then
					table.insert(plan.flats, { x = p.x, z = p.z, r = rr * 0.7, ramp = 40, mat = "Grass", matR = rr * 0.8 })
				elseif kind == "Ruin" then
					table.insert(plan.flats, { x = p.x, z = p.z, r = rr * 0.8, ramp = 40 })
				end
			end
			fs += 120 + r() * 170
		end
	end
	table.sort(plan.places, function(a, b)
		return a.s < b.s
	end)
	return plan
end

-- ground height a placed site sits at: sites with a flat pad sit at 0, others on the lowest dune point they cover
function Journey.placeY(sp, plan, p)
	if p.tier >= 1 or p.kind == "Signpost" or p.kind == "Milestone" then
		local h = Journey.column(sp, plan, p.x, p.z)
		return math.min(h, 0.6)
	end
	local lo = math.huge
	local rr = p.r * 0.6
	for _, o in { { 0, 0 }, { rr, 0 }, { -rr, 0 }, { 0, rr }, { 0, -rr } } do
		lo = math.min(lo, (Journey.column(sp, plan, p.x + o[1], p.z + o[2])))
	end
	return lo - 0.3
end

function Journey.placeCF(sp, plan, p)
	return CFrame.new(p.x, Journey.placeY(sp, plan, p), p.z) * CFrame.Angles(0, p.yaw, 0)
end

function Journey.modelName(p)
	if p.kind == "Signpost" then
		local map = { ["OLD WELL"] = "Well", ["DATE GARDEN"] = "DateGarden", ["VILLAGE MARKET"] = "Market", ["WATER MILL"] = "WaterMill", ["SHEPHERD'S HUT"] = "ShepherdHut", ["ABANDONED VILLAGE"] = "OasisVillage" }
		return "Signpost_" .. (map[p.title] or "Well")
	end
	if Journey.VARIANTS[p.kind] then
		return p.kind .. "_" .. p.variant
	end
	return p.kind
end

-- E1: the katar walks on the road behind the head; slot 1 is the lead camel
function Journey.slotS(headS, index)
	return headS - (index - 1) * Journey.GAP
end

-- D4: caravan speed factor from the worst player distance (1 = full speed, 0 = stopped)
function Journey.waitFactor(dist)
	if dist <= Journey.WAIT_SLOW then
		return 1
	end
	return 1 - math.clamp((dist - Journey.WAIT_SLOW) / (Journey.WAIT_STOP - Journey.WAIT_SLOW), 0, 1)
end

function Journey.km(s)
	return floor(s / Journey.KM * 10 + 0.5) / 10
end

Journey.Vector3 = Vector3
Journey.CFrame = CFrame
return Journey
