-- D2 / D3 / J2: the route of one journey, Dusty Trip style. A long, almost straight road (a smooth seeded curve with
-- gentle bends) across a flat stud desert. A seeded plan places fixed landmarks at set distances, dense random
-- buildings beside the road (they thin out further on), roadside props, part dunes and far mesas. Every player rides
-- their own camel; the caravan's progress is how far down the road the players are. Lune (map previews, tests) and
-- the game run the same code, so a seed gives the same world everywhere.
local ok, lune = pcall(require, "@lune/roblox")
local CFrame = if ok then lune.CFrame else CFrame
local Vector3 = if ok then lune.Vector3 else Vector3

local Journey = {
	KM = 275,
	REGION_LEN = 5500,
	REGION_NAME = "Oasis Shore",
	ROAD_W = 16,
	ROAD_TOP = 0.2,
	ORIGIN = CFrame.new(3000, 0, 0),
	STEP = 10, -- spine sample spacing
	PAD = 600, -- spine runs this far before 0 and past the end
	CELL = 96, -- spine lookup grid
	START_S = 40, -- where the camels wait at the start
}

local floor, sqrt, sin, cos, rad, clamp = math.floor, math.sqrt, math.sin, math.cos, math.rad, math.clamp

local function lcg(seed)
	local state = math.max(1, floor(seed) % 2147483647)
	return function()
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end
Journey.rng = lcg

-- spine ------------------------------------------------------------------------------------------------

-- an almost straight road: heading = two slow, small sine swings, integrated every STEP studs
function Journey.spine(seed, origin)
	local r = lcg(seed * 7 + 3)
	local a1, w1, p1 = rad(6 + r() * 4), 1600 + r() * 600, r() * math.pi * 2
	local a2, w2, p2 = rad(2 + r() * 2), 600 + r() * 200, r() * math.pi * 2
	local len = Journey.REGION_LEN
	local t0 = a1 * sin(p1) + a2 * sin(p2)
	local function heading(s)
		return a1 * sin(2 * math.pi * s / w1 + p1) + a2 * sin(2 * math.pi * s / w2 + p2) - t0
	end
	local o = (origin or Journey.ORIGIN).Position
	local step, pad = Journey.STEP, Journey.PAD
	local n = (len + 2 * pad) / step + 1
	local i0 = pad / step + 1
	local xs, zs, hx, hz = {}, {}, {}, {}
	xs[i0], zs[i0] = o.X, o.Z
	for i = 1, n do
		local th = heading((i - 1) * step - pad)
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
	local f = clamp((s + Journey.PAD) / Journey.STEP + 1, 1, sp.n - 0.0001)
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
	local ex, ez = sp.xs[i + 1] - ax, sp.zs[i + 1] - az
	local t = clamp(((x - ax) * ex + (z - az) * ez) / (ex * ex + ez * ez), 0, 1)
	local dx, dz = x - (ax + ex * t), z - (az + ez * t)
	return dx * dx + dz * dz, t, ex, ez
end

-- nearest road point: s, signed lateral (+ right of travel), flat distance. Grid first, full scan if far.
function Journey.project(sp, pos)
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
	return s, ((x - px) * -bez + (z - pz) * bex) / m, sqrt(best)
end

-- plan -------------------------------------------------------------------------------------------------

-- J2 fixed backbone: landmarks at set distances (like Dusty Trip's bridge / canyon / ghost town)
Journey.LANDMARKS = {
	{ kind = "DateGarden", title = "DATE GARDEN", km = 3.5, r = 34 },
	{ kind = "Market", title = "VILLAGE MARKET", km = 7, r = 36 },
	{ kind = "OasisVillage", title = "ABANDONED VILLAGE", km = 11, r = 70 },
	{ kind = "WaterMill", title = "WATER MILL", km = 15, r = 32 },
	{ kind = "Well", title = "OLD WELL", km = 18.5, r = 22 },
}
-- random buildings beside the road (loot places), kind -> { weight, radius, variants }
Journey.BUILDINGS = {
	{ "House", 34, 12, 3 },
	{ "Tent", 18, 11, 2 },
	{ "Ruin", 14, 16, 2 },
	{ "Wreck", 14, 6, 2 },
	{ "ShepherdHut", 8, 26, 1 },
	{ "Shed", 12, 9, 2 },
}
Journey.ROADSIDE = { { "Bush", 26 }, { "Rock", 24 }, { "PalmPair", 14 }, { "Bones", 8 }, { "Cairn", 8 }, { "Shrub", 14 } }
Journey.FAR = { { "Mesa", 40 }, { "Spire", 25 }, { "PalmOasis", 20 }, { "RockGroup", 15 } }
Journey.FAR_R = { Mesa = 46, Spire = 16, PalmOasis = 36, RockGroup = 22 }
Journey.VARIANTS = {
	House = 3, Tent = 2, Ruin = 2, Wreck = 2, Shed = 2, Bush = 3, Rock = 3, PalmPair = 3, Bones = 2, Cairn = 2, Shrub = 3,
	Dune = 4, Mesa = 4, Spire = 3, PalmOasis = 2, RockGroup = 3,
}
Journey.BANDS = { building = { 22, 70 }, landmark = { 60, 130 }, roadside = { 12, 40 }, dune = { 90, 360 }, far = { 260, 520 } }

local function pick(r, list)
	local total = 0
	for _, e in list do
		total += e[2]
	end
	local x = r() * total
	for _, e in list do
		x -= e[2]
		if x <= 0 then
			return e
		end
	end
	return list[#list]
end

local function yawTo(fx, fz)
	return math.atan2(-fx, -fz)
end

-- every site of this run: kind, variant, s, lat, x, z, yaw (radians, model front -Z faces yaw), r, tier, title
function Journey.plan(sp, seed)
	local r = lcg(seed * 13 + 5)
	local len = sp.length
	local plan = { places = {}, landmarks = {}, buildings = {} }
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
		elseif p.face == "along" then
			p.yaw = yawTo(dir.X, dir.Z) + (r() * 2 - 1) * 0.5
		else
			p.yaw = r() * math.pi * 2
		end
		p.variant = p.variant or 1
		table.insert(plan.places, p)
		return p
	end
	local function free(x, z, rad0, layer)
		for _, q in plan.places do
			if q.layer == layer or layer == "any" or q.layer == "solid" then
				local need = rad0 + q.r + 4
				if (q.x - x) ^ 2 + (q.z - z) ^ 2 < need * need then
					return false
				end
			end
		end
		return true
	end

	-- the Han behind the start (D1), the caravanserai at the end (D8)
	add({ kind = "HanGate", s = -34, lat = 0, r = 64, tier = 3, face = "travel", title = "THE HAN", layer = "solid" })
	add({ kind = "Caravanserai", s = len + 30, lat = 0, r = 64, tier = 3, face = "back", title = "CARAVANSERAI", layer = "solid" })

	-- fixed landmarks, side random, a signpost at the turn-off
	for _, def in Journey.LANDMARKS do
		local s = def.km * Journey.KM
		local side = if r() < 0.5 then -1 else 1
		local lat = side * (def.r + 30 + r() * 25)
		local p = add({ kind = def.kind, title = def.title, s = s, lat = lat, r = def.r, tier = 2, face = "road", layer = "solid" })
		add({ kind = "Signpost", title = def.title, s = s - 16, lat = side * 12, r = 2, tier = 0, face = "travel", layer = "small" })
		table.insert(plan.landmarks, { name = def.title, kind = def.kind, s = s, place = p })
	end

	-- km stones on the right edge
	for km = 1, floor(len / Journey.KM) - 1 do
		add({ kind = "Milestone", s = km * Journey.KM, lat = 11.5, r = 1.5, tier = 0, face = "road", km = km, layer = "small" })
	end

	-- Dusty Trip density: a building every 90-160 studs early, sparser further on, either side, 22-70 from the road
	local s = 140 + r() * 60
	while s < len - 120 do
		local e = pick(r, Journey.BUILDINGS)
		local kind, rr = e[1], e[3]
		local side = if r() < 0.5 then -1 else 1
		local lat = side * (22 + rr * 0.6 + r() * (48 - rr * 0.6))
		local pos = Journey.at(sp, s, lat)
		if free(pos.X, pos.Z, rr, "solid") then
			local p = add({ kind = kind, variant = 1 + floor(r() * e[4]), s = s, lat = lat, r = rr, tier = 1, face = "road", layer = "solid" })
			table.insert(plan.buildings, p)
		end
		s += 90 + 130 * (s / len) + r() * 70
	end

	-- roadside props in small clumps
	s = 30
	while s < len - 40 do
		local side = if r() < 0.5 then -1 else 1
		local kind = pick(r, Journey.ROADSIDE)[1]
		local lat0 = 14 + r() * 24
		for i = 1, 1 + floor(r() * 2.4) do
			local ss, ll = s + (i - 1) * (3 + r() * 4), side * clamp(lat0 + (r() * 2 - 1) * 4, 12, 40)
			local pos = Journey.at(sp, ss, ll)
			if free(pos.X, pos.Z, 3, "solid") and free(pos.X, pos.Z, 2, "small") then
				add({ kind = kind, variant = 1 + floor(r() * Journey.VARIANTS[kind]), s = ss, lat = ll, r = 3, tier = 0, layer = "small" })
			end
		end
		s += 40 + r() * 60
	end

	-- part dunes: long low ridges both sides, beyond the buildings
	for _, side in { -1, 1 } do
		local ds = -250 + r() * 60
		while ds < len + 250 do
			local lat = side * (90 + r() * 270)
			local pos = Journey.at(sp, ds, lat)
			if free(pos.X, pos.Z, 40, "solid") then
				add({ kind = "Dune", variant = 1 + floor(r() * 4), s = ds, lat = lat, r = 40, tier = 0, face = "along", layer = "dune" })
			end
			ds += 70 + r() * 90
		end
	end

	-- horizon: mesas, spires, palm oases (J1: few but big)
	for _, side in { -1, 1 } do
		local fs = -300 + r() * 150
		while fs < len + 300 do
			local e = pick(r, Journey.FAR)
			local kind = e[1]
			local rr = Journey.FAR_R[kind]
			local lat = side * (260 + r() * 260)
			local pos = Journey.at(sp, fs, lat)
			local _, plat = Journey.project(sp, pos)
			if math.abs(plat) > 200 and free(pos.X, pos.Z, rr, "solid") then
				add({ kind = kind, variant = 1 + floor(r() * Journey.VARIANTS[kind]), s = fs, lat = lat, r = rr, tier = 0, layer = "solid" })
			end
			fs += 260 + r() * 240
		end
	end
	table.sort(plan.places, function(a, b)
		return a.s < b.s
	end)
	return plan
end

function Journey.placeCF(p)
	return CFrame.new(p.x, 0, p.z) * CFrame.Angles(0, p.yaw, 0)
end

local SIGN_OF = { ["OLD WELL"] = "Well", ["DATE GARDEN"] = "DateGarden", ["VILLAGE MARKET"] = "Market", ["WATER MILL"] = "WaterMill", ["ABANDONED VILLAGE"] = "OasisVillage" }
function Journey.modelName(p)
	if p.kind == "Signpost" then
		return "Signpost_" .. (SIGN_OF[p.title] or "Well")
	end
	if Journey.VARIANTS[p.kind] then
		return p.kind .. "_" .. p.variant
	end
	return p.kind
end

-- the next landmark ahead of distance s (HUD): name, studs to go
function Journey.nextLandmark(plan, s)
	for _, l in plan.landmarks do
		if l.s > s + 5 then
			return l.name, l.s - s
		end
	end
	return "CARAVANSERAI", math.max(0, Journey.REGION_LEN - s)
end

function Journey.km(s)
	return floor(s / Journey.KM * 10 + 0.5) / 10
end

Journey.Vector3 = Vector3
Journey.CFrame = CFrame
return Journey
