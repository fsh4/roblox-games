-- D2 / D3 / J2: the route of one journey, Dusty Trip style. A long, almost straight road (a smooth seeded curve with
-- gentle bends) across a flat stud desert. A seeded plan places fixed landmarks at set distances, dense random
-- lone buildings far apart beside the road (Dead Rails spacing), roadside props and a far row of dunes and groves. Every player rides
-- their own camel; the caravan's progress is how far down the road the players are. Lune (map previews, tests) and
-- the game run the same code, so a seed gives the same world everywhere.
local ok, lune = pcall(require, "@lune/roblox")
local CFrame = if ok then lune.CFrame else CFrame
local Vector3 = if ok then lune.Vector3 else Vector3

local Journey = {
	KM = 600,
	REGION_LEN = 36000, -- 60 km
	REGION_NAME = "The Sand Road",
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
	{ kind = "WellOasis", title = "WELL OASIS", km = 12, r = 92 },
	{ kind = "MarketOasis", title = "MARKET OASIS", km = 24, r = 96 },
	{ kind = "MillOasis", title = "MILL OASIS", km = 36, r = 114 },
	{ kind = "WellOasis", title = "OLD WELL", km = 48, r = 92 },
}
Journey.END = { kind = "City", title = "BLUE DOME CITY", r = 70 }
-- v36 the end (after Dead Rails' fort): the city gate is shut when the caravan arrives. Hold out against raider
-- waves while the guards open it, then the city celebrates, sells what you brought, and everyone goes home
Journey.SIEGE = {
	time = 210, -- the longest the gate can stay shut (waves that are not beaten still end)
	waves = 4, -- beat them all and the gate opens
	raiders = 3, -- raiders in the first wave, one more each wave after
	jackals = 2, -- jackals in the first wave, one more each wave after
	riders = 2, -- a band of riders joins the last wave
	breather = 9, -- seconds between a beaten wave and the next
	waveMax = 55, -- a wave not beaten in this long: the next comes anyway
	creak = 22, -- degrees the doors give with each beaten wave
	swing = 3.2, -- then swing wide in this many seconds
	party = 22, -- seconds of fireworks before the summary
	home = 70, -- everyone goes back to the Han this long after the gate opens
}

-- who comes in wave n (1-based)
function Journey.siegeWave(n: number): (number, number, number)
	local G = Journey.SIEGE
	return G.raiders + (n - 1), G.jackals + (n - 1), if n >= G.waves then G.riders else 0
end

-- random buildings beside the road (loot places, a chest inside), kind -> { weight, radius, variants }
Journey.BUILDINGS = {
	{ "House", 38, 30, 3 },
	{ "Hamlet", 16, 30, 2 },
	{ "Ruin", 16, 16, 2 },
	{ "Tent", 12, 14, 3 },
	{ "Wreck", 14, 7, 2 },
	{ "Shed", 10, 11, 2 },
	{ "Fallen", 9, 12, 2 },
	{ "Watchtower", 9, 9, 2 },
	{ "Tomb", 9, 14, 2 },
	{ "NomadCamp", 8, 18, 2 },
	{ "Stones", 7, 11, 2 },
	{ "Snowman", 1, 5, 1 },
} :: { { any } }
-- v40 kinds with their own spot: not before km (studs) and set further back from the road (extra studs)
Journey.BUILDING_SPOT = { Watchtower = { from = 2400, back = 55 } }
-- easter eggs: rare, and never twice on one road
Journey.ONCE = { Snowman = true }
-- the Sand King's den: on some roads only, far out in the dunes; his head over the dune is the beacon
Journey.SECRET = { kind = "SandKing", chance = 0.6, km = { 16, 52 }, r = 115, lat = { 150, 200 }, tries = 8 }
Journey.ROADSIDE = { { "Bush", 22 }, { "Thorns", 14 }, { "Rock", 20 }, { "Cactus", 16 }, { "Skull", 8 }, { "Cairn", 8 } }
Journey.THORN_RADIUS = { 2.6, 2.9 } -- by variant: a camel's centre this close is in the scrub
-- the second row, further out: low stepped dunes and now and then a palm grove
Journey.BACKDROP = { { "Dune", 60, 40 }, { "Grove", 8, 16 } }
Journey.VARIANTS = {
	Watchtower = 2, Tomb = 2, NomadCamp = 2, Stones = 2, SandKing = 1, Snowman = 1,
	House = 3, Hamlet = 2, Tent = 3, Ruin = 2, Wreck = 2, Fallen = 2, Shed = 2, Bush = 3, Thorns = 2, Rock = 3, Cactus = 3, Skull = 2, Cairn = 2, Dune = 3, Grove = 3,
}
Journey.BANDS = { building = { 40, 90 }, landmark = { 60, 110 }, roadside = { 18, 46 }, backdrop = { 160, 250 } }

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

-- every site of this run: kind, variant, s, lat, x, z, yaw (radians, model front -Z faces yaw), r, tier, title, backdrop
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

	-- a caravan camp behind the start (D1), the Blue Dome City at the end (D8)
	add({ kind = "StartCamp", s = -40, lat = 0, r = 64, tier = 3, face = "travel", title = "CARAVAN CAMP", layer = "solid" })
	add({ kind = Journey.END.kind, s = len + 50, lat = 0, r = Journey.END.r, tier = 3, face = "back", title = Journey.END.title, layer = "solid" })

	-- fixed landmarks, side random, a signpost at the turn-off
	for _, def in Journey.LANDMARKS do
		local s = def.km * Journey.KM
		local side = if r() < 0.5 then -1 else 1
		local lat = side * (def.r + 22 + r() * 12)
		local p = add({ kind = def.kind, title = def.title, s = s, lat = lat, r = def.r, tier = 2, face = "road", layer = "solid" })
		add({ kind = "Signpost", title = def.title, s = s - 16, lat = side * 12, r = 2, tier = 0, face = "travel", layer = "small" })
		table.insert(plan.landmarks, { name = def.title, kind = def.kind, s = s, place = p })
	end

	local sec = Journey.SECRET
	if r() < sec.chance then
		for _ = 1, sec.tries do
			local ss = (sec.km[1] + r() * (sec.km[2] - sec.km[1])) * Journey.KM
			local side = if r() < 0.5 then -1 else 1
			local lat = side * (sec.r + sec.lat[1] + r() * (sec.lat[2] - sec.lat[1]))
			local pos = Journey.at(sp, ss, lat)
			if ss < len - 600 and free(pos.X, pos.Z, sec.r, "solid") then
				plan.secret = add({ kind = sec.kind, s = ss, lat = lat, r = sec.r, tier = 2, face = "road", layer = "solid", secret = true })
				break
			end
		end
	end

	-- km stones on the right edge
	for km = 1, floor(len / Journey.KM) - 1 do
		add({ kind = "Milestone", s = km * Journey.KM, lat = 11.5, r = 1.5, tier = 0, face = "road", km = km, layer = "small" })
	end

	-- v51: a building every 420-1140 studs (was 650-1750: players found too few houses and too little food), sparser further on, either side, set back from the road (its wall 40-85 out)
	local s = 140 + r() * 60
	local used = {}
	while s < len - 120 do
		local e = pick(r, Journey.BUILDINGS)
		while used[e[1]] or (Journey.BUILDING_SPOT[e[1]] and s < Journey.BUILDING_SPOT[e[1]].from) do
			e = pick(r, Journey.BUILDINGS)
		end
		if Journey.ONCE[e[1]] then
			used[e[1]] = true
		end
		local kind, rr = e[1], e[3]
		local side = if r() < 0.5 then -1 else 1
		local spot = Journey.BUILDING_SPOT[kind]
		local lat = side * (rr + 40 + r() * 45 + (if spot then spot.back else 0))
		local pos = Journey.at(sp, s, lat)
		if free(pos.X, pos.Z, rr, "solid") then
			local p = add({ kind = kind, variant = 1 + floor(r() * e[4]), s = s, lat = lat, r = rr, tier = 1, face = "road", layer = "solid" })
			table.insert(plan.buildings, p)
		end
		s += 420 + 300 * (s / len) + r() * 420
	end

	-- roadside props in small clumps
	s = 30
	while s < len - 40 do
		local side = if r() < 0.5 then -1 else 1
		local kind = pick(r, Journey.ROADSIDE)[1]
		local lat0 = 19 + r() * 24
		for i = 1, 1 + floor(r() * 2.4) do
			local ss, ll = s + (i - 1) * (3 + r() * 4), side * clamp(lat0 + (r() * 2 - 1) * 4, 18, 46)
			local pos = Journey.at(sp, ss, ll)
			if free(pos.X, pos.Z, 3, "solid") and free(pos.X, pos.Z, 2, "small") then
				add({ kind = kind, variant = 1 + floor(r() * Journey.VARIANTS[kind]), s = ss, lat = ll, r = 3, tier = 0, layer = "small" })
			end
		end
		s += 40 + r() * 60
	end

	-- second row: dunes and groves 160-250 out, every 220-420 studs a side
	for _, side in { -1, 1 } do
		local bs = 60 + r() * 200
		while bs < len - 60 do
			local e = pick(r, Journey.BACKDROP)
			local kind, rr = e[1], e[3]
			local lat = side * (160 + r() * 90)
			local pos = Journey.at(sp, bs, lat)
			if free(pos.X, pos.Z, rr, "solid") then
				add({ kind = kind, variant = 1 + floor(r() * Journey.VARIANTS[kind]), s = bs, lat = lat, r = rr, tier = 0, face = "road", layer = "solid", backdrop = true })
			end
			bs += 220 + r() * 200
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

local SIGN_OF = { ["WELL OASIS"] = "WellOasis", ["OLD WELL"] = "OldWell", ["MARKET OASIS"] = "MarketOasis", ["MILL OASIS"] = "MillOasis" }
function Journey.modelName(p)
	if p.kind == "Signpost" then
		return "Signpost_" .. (SIGN_OF[p.title] or "WellOasis")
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
	return Journey.END.title, math.max(0, Journey.REGION_LEN - s)
end

-- heading back down the road: over the last couple of seconds the road distance fell faster than a stroll
Journey.WRONG_WAY = { window = 2, speed = 5, near = 400, from = 80 }
function Journey.wrongWay(sThen, sNow, dt, off)
	local W = Journey.WRONG_WAY
	if dt <= 0 or math.abs(off) > W.near or sNow < W.from then
		return false
	end
	return (sThen - sNow) / dt > W.speed
end

function Journey.km(s)
	return floor(s / Journey.KM * 10 + 0.5) / 10
end

Journey.Vector3 = Vector3
Journey.CFrame = CFrame
return Journey
