-- 8c the camp's things, built from plain parts in the game's stud style (also runs in Lune for preview renders).
-- CampModels.fire(cf): a ring of stones round an ash bed with a teepee of logs; "Glow" is the ember ball the client
-- lights up, "Flame" the attachment its fire particles and light hang on.
-- CampModels.tent(cf): a low Bedouin tent of dark goat-hair cloth with cream stripes, open at the front (-Z), a rug
-- and two bedrolls inside ("Bed1", "Bed2"), "Door" an attachment just outside the opening.
local R = if script
	then { Instance = Instance, Vector3 = Vector3, CFrame = CFrame, Color3 = Color3, Enum = Enum }
	else require("@lune/roblox")

local V3, CF, rgb = R.Vector3.new, R.CFrame, R.Color3.fromRGB

local CampModels = {}

CampModels.STONE = { rgb(128, 116, 104), rgb(110, 100, 92), rgb(146, 134, 118) }
CampModels.WOOD = rgb(96, 64, 40)
CampModels.WOOD_END = rgb(176, 136, 92)
CampModels.ASH = rgb(58, 48, 42)
CampModels.CLOTH = rgb(92, 64, 46)
CampModels.STRIPE = rgb(214, 196, 160)
CampModels.RUG = rgb(150, 40, 38)
CampModels.RUG_EDGE = rgb(226, 170, 60)
CampModels.BED = { rgb(44, 79, 138), rgb(196, 120, 52) }

local function part(parent, name, size, cf, color, opts)
	opts = opts or {}
	local p = R.Instance.new(opts.class or "Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Anchored = true
	p.CanCollide = opts.collide == true
	p.CanQuery = opts.query ~= false
	p.CanTouch = false
	p.CastShadow = opts.shadow ~= false
	p.TopSurface = R.Enum.SurfaceType.Smooth
	p.BottomSurface = R.Enum.SurfaceType.Smooth
	p.Material = opts.material or R.Enum.Material.SmoothPlastic
	if opts.shape then
		p.Shape = opts.shape
	end
	p.Parent = parent
	return p
end

-- a cylinder from a to b (Roblox cylinders run along X)
local function rod(parent, name, a, b, d, color, opts)
	local o = table.clone(opts or {})
	o.shape = R.Enum.PartType.Cylinder
	return part(parent, name, V3((b - a).Magnitude, d, d), CF.lookAt((a + b) / 2, b) * CF.Angles(0, math.rad(90), 0), color, o)
end

-- a small seeded random (Lune has no Random)
local function rand(seed)
	local x = (seed or 1) % 2147483647
	if x <= 0 then
		x += 2147483646
	end
	return function(lo, hi)
		x = (x * 16807) % 2147483647
		return lo + (hi - lo) * (x / 2147483647)
	end
end

function CampModels.fire(cf, seed)
	local rng = rand(seed)
	local m = R.Instance.new("Model")
	m.Name = "Campfire"
	local ash = part(m, "Ash", V3(0.25, 3.4, 3.4), cf * CF.new(0, 0.1, 0) * CF.Angles(0, 0, math.rad(90)), CampModels.ASH, { shape = R.Enum.PartType.Cylinder, query = false, material = R.Enum.Material.Slate })
	m.PrimaryPart = ash
	local n = 11
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + rng(-0.12, 0.12)
		local r = 1.85 + rng(-0.1, 0.12)
		local s = V3(rng(0.55, 0.85), rng(0.35, 0.6), rng(0.5, 0.75))
		part(m, "Stone", s, cf * CF.new(math.cos(a) * r, s.Y / 2 - 0.05, math.sin(a) * r) * CF.Angles(rng(-0.25, 0.25), -a + rng(-0.5, 0.5), rng(-0.25, 0.25)), CampModels.STONE[(i % 3) + 1], { query = false, material = R.Enum.Material.Slate })
	end
	-- two logs lying across the bed, three leaning into a teepee
	for i, yaw in { 0.35, 1.95 } do
		local d = CF.Angles(0, yaw, 0).LookVector
		local base = cf.Position + V3(0, 0.32, 0)
		rod(m, "Log" .. i, base - d * 1.3, base + d * 1.3, 0.42, CampModels.WOOD, { query = false, material = R.Enum.Material.Wood })
	end
	for i = 0, 2 do
		local yaw = i * math.pi * 2 / 3 + 0.5
		local d = V3(math.cos(yaw), 0, math.sin(yaw))
		local foot = cf.Position + d * 1.05 + V3(0, 0.25, 0)
		local top = cf.Position + d * 0.12 + V3(0, 1.75, 0)
		rod(m, "Stick" .. i, foot, top, 0.32, CampModels.WOOD, { query = false, material = R.Enum.Material.Wood })
	end
	local glow = part(m, "Glow", V3(1.1, 1.1, 1.1), cf * CF.new(0, 0.45, 0), rgb(255, 120, 40), { shape = R.Enum.PartType.Ball, query = false, shadow = false, material = R.Enum.Material.Neon })
	glow.Transparency = 0.2
	local flame = R.Instance.new("Attachment")
	flame.Name = "Flame"
	flame.Position = V3(0, 0.6, 0)
	flame.Parent = ash
	return m
end

-- a plain cloth panel
local function cloth(parent, name, size, cf)
	return part(parent, name, size, cf, CampModels.CLOTH, { material = R.Enum.Material.Fabric })
end

CampModels.TENT = { w = 10, d = 8, eave = 3.6, ridge = 5, awning = 2.4 }

function CampModels.tent(cf)
	local t = CampModels.TENT
	local m = R.Instance.new("Model")
	m.Name = "Tent"
	local floor = part(m, "Floor", V3(t.w, 0.2, t.d), cf * CF.new(0, 0.1, 0), rgb(196, 164, 112), { collide = true, material = R.Enum.Material.Sand })
	m.PrimaryPart = floor
	local hw, hd = t.w / 2, t.d / 2
	-- the two roof halves from the eaves up to the ridge, running front to back and out over the opening
	local rise = t.ridge - t.eave
	local slope = math.sqrt(hw * hw + rise * rise)
	local ang = math.atan2(rise, hw)
	local depth = t.d + t.awning
	local zc = -t.awning / 2
	for side = -1, 1, 2 do
		local c = cf * CF.new(side * hw / 2, t.eave + rise / 2 + 0.12, zc) * CF.Angles(0, 0, side * -ang)
		local panel = part(m, "Roof", V3(slope + 0.5, 0.24, depth), c, CampModels.CLOTH, { material = R.Enum.Material.Fabric })
		for _, x in { -0.25, 0.25 } do
			part(m, "RoofStripe", V3(0.5, 0.26, depth + 0.02), c * CF.new(x * slope, 0, 0), CampModels.STRIPE, { material = R.Enum.Material.Fabric, query = false })
		end
		panel.CastShadow = true
	end
	-- side walls and the back wall, cloth hanging from the eaves
	for side = -1, 1, 2 do
		cloth(m, "Wall", V3(0.18, t.eave, t.d), cf * CF.new(side * hw, t.eave / 2, 0))
		part(m, "WallStripe", V3(0.2, 0.4, t.d + 0.02), cf * CF.new(side * hw, t.eave - 0.6, 0), CampModels.STRIPE, { material = R.Enum.Material.Fabric, query = false })
		part(m, "WallHem", V3(0.2, 0.25, t.d + 0.02), cf * CF.new(side * hw, 0.35, 0), CampModels.STRIPE, { material = R.Enum.Material.Fabric, query = false })
	end
	cloth(m, "Back", V3(t.w, t.eave, 0.18), cf * CF.new(0, t.eave / 2, hd))
	part(m, "BackStripe", V3(t.w + 0.02, 0.4, 0.2), cf * CF.new(0, t.eave - 0.6, hd), CampModels.STRIPE, { material = R.Enum.Material.Fabric, query = false })
	-- the gable over the back wall: two wedges, high at the middle
	for side = -1, 1, 2 do
		local w = part(m, "Gable", V3(0.18, rise, hw), cf * CF.new(side * hw / 2, t.eave + rise / 2, hd) * CF.Angles(0, math.rad(-90 * side), 0), CampModels.CLOTH, { class = "WedgePart", material = R.Enum.Material.Fabric })
		w.Name = "Gable"
	end
	-- poles: two at the front of the awning, the ridge pole, one at the back
	local poleColor = CampModels.WOOD
	for side = -1, 1, 2 do
		rod(m, "Pole", (cf * CF.new(side * (hw - 0.6), 0, -hd - t.awning + 0.3)).Position, (cf * CF.new(side * (hw - 0.6), t.eave + rise * 0.12, -hd - t.awning + 0.3)).Position, 0.28, poleColor, { material = R.Enum.Material.Wood, collide = true })
	end
	rod(m, "Ridge", (cf * CF.new(0, t.ridge - 0.05, -hd - t.awning + 0.2)).Position, (cf * CF.new(0, t.ridge - 0.05, hd)).Position, 0.3, poleColor, { material = R.Enum.Material.Wood, query = false })
	rod(m, "MidPole", (cf * CF.new(0, 0, 0.4)).Position, (cf * CF.new(0, t.ridge - 0.1, 0.4)).Position, 0.3, poleColor, { material = R.Enum.Material.Wood })
	-- guy ropes and pegs from the eaves out to the sand
	for side = -1, 1, 2 do
		for _, z in { -hd + 0.8, hd - 0.8 } do
			local a = (cf * CF.new(side * (hw + 0.1), t.eave - 0.1, z)).Position
			local b = (cf * CF.new(side * (hw + 2.4), 0.15, z)).Position
			rod(m, "Rope", a, b, 0.08, rgb(206, 176, 120), { query = false, shadow = false })
			part(m, "Peg", V3(0.25, 0.5, 0.25), CF.new(b + V3(0, 0.1, 0)), CampModels.WOOD, { query = false })
		end
	end
	-- inside: a red rug with a gold border and two bedrolls, heads to the back
	part(m, "Rug", V3(t.w - 1.4, 0.08, t.d - 1), cf * CF.new(0, 0.24, 0.2), CampModels.RUG_EDGE, { material = R.Enum.Material.Fabric, query = false })
	part(m, "RugMid", V3(t.w - 2, 0.1, t.d - 1.6), cf * CF.new(0, 0.25, 0.2), CampModels.RUG, { material = R.Enum.Material.Fabric, query = false })
	for i, x in { -2.2, 2.2 } do
		local bed = part(m, "Bed" .. i, V3(2, 0.35, 5), cf * CF.new(x, 0.42, 0.7), CampModels.BED[i], { material = R.Enum.Material.Fabric, query = false })
		part(m, "Pillow", V3(1.7, 0.45, 0.9), cf * CF.new(x, 0.6, 2.75), CampModels.STRIPE, { material = R.Enum.Material.Fabric, query = false })
		bed:SetAttribute("Bed", i)
	end
	local door = R.Instance.new("Attachment")
	door.Name = "Door"
	door.Position = V3(0, 1.6, -hd - 0.5)
	door.Parent = floor
	return m
end

return CampModels
