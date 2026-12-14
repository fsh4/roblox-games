-- The journey floor and road as parts (stud style, like the lobby): flat sand tiles with studs, top at y = 0, and a
-- packed-earth road strip along the spine with edge stones. Built the same way by the game (JourneyService) and by the
-- Lune map preview (pass @lune/roblox as lib).
local Journey = require(script and script.Parent and script.Parent:FindFirstChild("Journey") or "./Journey")

local Road = {
	TILE = 256, -- floor tile size
	BLOCK = 200, -- studs of road built at a time
	SEG = 20,
	FROM = -16, -- road runs from the start camp ...
	TO_PAST = 30, -- ... into the city gate
	PASS = "CamelPass", -- collision group camels walk over or through (road lips, small clutter); players still collide
}

local SAND = { 230, 186, 120 }
local ROAD = { 150, 96, 60 }
local ROAD_EDGE = { 118, 74, 46 }
local POST = { 214, 172, 124 }
local POST_CAP = { 238, 206, 160 }
Road.POST_EVERY = 48 -- stone posts line the road on both sides (the concept's milestone row)
local STONE = { { 222, 178, 130 }, { 200, 156, 112 } }

local function env(lib)
	if lib then
		return lib.Instance, lib.Vector3, lib.CFrame, lib.Color3, lib.Enum
	end
	return Instance, Vector3, CFrame, Color3, Enum
end

local function part(lib, parent, name, size, cf, rgb, studs, decor)
	local Inst, _, _, Color3_, Enum_ = env(lib)
	local p = Inst.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = Color3_.fromRGB(rgb[1], rgb[2], rgb[3])
	p.Material = Enum_.Material.Plastic
	for _, f in { "FrontSurface", "BackSurface", "LeftSurface", "RightSurface", "BottomSurface" } do
		p[f] = Enum_.SurfaceType.Smooth
	end
	p.TopSurface = if studs then Enum_.SurfaceType.Studs else Enum_.SurfaceType.Smooth
	if decor then
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
	end
	p.Parent = parent
	return p
end

-- one floor tile (tx, tz); returns the model
function Road.tile(tx, tz, _seed, parent, lib)
	local Inst, V3, CF = env(lib)
	local T = Road.TILE
	local m = Inst.new("Model")
	m.Name = "Floor_" .. tx .. "_" .. tz
	part(lib, m, "Sand", V3.new(T, 4, T), CF.new((tx + 0.5) * T, -2, (tz + 0.5) * T), SAND, true)
	m.Parent = parent
	return m
end

-- road block b (s from b * BLOCK): road segments, darker edges, edge stones; returns the parts and the model
function Road.build(sp, b, parent, lib)
	local Inst, V3, CF = env(lib)
	local list = {}
	local s0 = math.max(b * Road.BLOCK, Road.FROM)
	local s1 = math.min((b + 1) * Road.BLOCK, sp.length + Road.TO_PAST)
	if s1 <= s0 then
		return list
	end
	local m = Inst.new("Model")
	m.Name = "Road_" .. b
	local W, top = Journey.ROAD_W, Journey.ROAD_TOP
	local s = s0
	while s < s1 - 0.01 do
		local len = math.min(Road.SEG, s1 - s)
		local mid = s + len / 2
		local p, d = Journey.pointAt(sp, mid)
		local cf = CF.lookAt(V3.new(p.X, top - 0.2, p.Z), V3.new(p.X + d.X, top - 0.2, p.Z + d.Z))
		local road = part(lib, m, "Road", V3.new(W, 0.4, len + 0.6), cf, ROAD, true)
		road.CollisionGroup = Road.PASS
		table.insert(list, road)
		for _, sx in { -1, 1 } do
			local edge = part(lib, m, "RoadEdge", V3.new(1.2, 0.36, len + 0.6), cf * CF.new(sx * (W / 2 + 0.6), -0.02, 0), ROAD_EDGE, false)
			edge.CollisionGroup = Road.PASS
			table.insert(list, edge)
		end
		s += len
	end
	local r = Journey.rng(b * 7919 + sp.seed % 100000 + 11)
	s = s0 + r() * 8
	while s < s1 do
		local p, d = Journey.pointAt(sp, s)
		local sx = if r() < 0.5 then -1 else 1
		local right = V3.new(-d.Z, 0, d.X)
		local c = p + right * sx * (W / 2 + 1.6 + r() * 1.2)
		local h = 0.5 + r() * 0.4
		table.insert(list, part(lib, m, "EdgeStone", V3.new(1.4 + r(), h, 1.2 + r()), CF.new(c.X, h / 2, c.Z) * CF.Angles(0, r() * math.pi, 0), STONE[1 + math.floor(r() * 2)], false, true))
		s += 6 + r() * 10
	end
	-- the posts: one each side every POST_EVERY studs, on a fixed grid of s so blocks join up
	local first = math.ceil(math.max(s0, 8) / Road.POST_EVERY) * Road.POST_EVERY
	for ps = first, s1 - 0.01, Road.POST_EVERY do
		local p, d = Journey.pointAt(sp, ps)
		local right = V3.new(-d.Z, 0, d.X)
		for _, sx in { -1, 1 } do
			local c = p + right * sx * (W / 2 + 3)
			local yaw = math.atan2(-d.X, -d.Z)
			local post = part(lib, m, "Post", V3.new(1.4, 3.2, 1.4), CF.new(c.X, 1.6, c.Z) * CF.Angles(0, yaw, 0), POST, false)
			post.CollisionGroup = Road.PASS
			local cap = part(lib, m, "PostCap", V3.new(1.8, 0.5, 1.8), CF.new(c.X, 3.45, c.Z) * CF.Angles(0, yaw, 0), POST_CAP, true, true)
			table.insert(list, post)
			table.insert(list, cap)
		end
	end
	m.Parent = parent
	return list, m
end

return Road
