-- Yusuf's showroom: a small closed stage built far above the lobby, where the CAMELS and CLASSES tabs show
-- their goods. Local space: x to the right, y up from the floor, z toward the camera; the back wall stands at
-- z = -15. A brass turntable in the middle carries the camel or the traveller; Yusuf stands to its left.
-- Uses only Instance / CFrame / Vector3 / Color3 / Enum so the same code builds in Lune for previews.
local Stage = {}

Stage.TOP = 1.34 -- turntable surface
Stage.RUG = 0.28 -- rug surface, where Yusuf stands
Stage.ORIGIN = CFrame.new(0, 2000, 0)

-- what the camera has to fit for each tab: centre and half sizes in local space
Stage.FRAME = {
	Camels = { centre = Vector3.new(-3, 6, 0), halfW = 9.8, halfH = 6.8, yusuf = Vector3.new(-9.2, 0, 3.4), look = Vector3.new(0.45, 0, 1) },
	Classes = { centre = Vector3.new(-4.6, 3.9, 1.6), halfW = 7.6, halfH = 4.6, yusuf = Vector3.new(-9.2, 0, 3.4), look = Vector3.new(0.75, 0, 1) },
}

local V = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local UP = A(0, 0, math.pi / 2) -- a cylinder standing up
local ALONG_Z = A(0, math.pi / 2, 0) -- a cylinder lying front to back

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local SAND, SAND2 = rgb(206, 172, 124), rgb(190, 154, 106)
local PLASTER = rgb(224, 198, 156)
local CREAM = rgb(236, 220, 190)
local GOLD = rgb(204, 160, 80)
local BRASS = rgb(176, 128, 58)
local TEAL, TEAL2, DEEP = rgb(44, 124, 134), rgb(64, 150, 156), rgb(30, 82, 96)
local WHITE = rgb(236, 228, 210)
local RED, RED2, WINE = rgb(168, 56, 44), rgb(150, 32, 42), rgb(124, 24, 34)
local WOOD, WOOD2 = rgb(120, 74, 42), rgb(96, 58, 32)
local LEAF, LEAF2 = rgb(82, 138, 66), rgb(64, 116, 54)

function Stage.build(origin: CFrame?)
	local o = origin or Stage.ORIGIN
	local model = Instance.new("Model")
	model.Name = "KervanShowroom"
	local spin = {}

	local function part(size: Vector3, at: CFrame, color: Color3, mat, shape, name: string?)
		local p = Instance.new("Part")
		p.Name = name or "Piece"
		p.Size = size
		p.CFrame = o * at
		p.Color = color
		p.Material = mat or Enum.Material.SmoothPlastic
		if shape then
			p.Shape = shape
		end
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		return p
	end
	local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
	local FAB, METAL, NEON, WOODM = Enum.Material.Fabric, Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Wood

	-- floor: big sandstone tiles
	part(V(72, 1, 48), CF(0, -0.5, -4), rgb(176, 140, 96))
	for i = 0, 7 do
		for j = 0, 4 do
			local x, z = -28 + i * 8, -20 + j * 8
			part(V(7.7, 0.1, 7.7), CF(x, 0.05, z), if (i + j) % 2 == 0 then SAND else SAND2)
		end
	end

	-- the rug the turntable stands on
	part(V(25, 0.12, 18), CF(0, 0.16, 1), WINE, FAB)
	part(V(22.6, 0.14, 15.6), CF(0, 0.18, 1), RED, FAB)
	part(V(20.4, 0.15, 13.4), CF(0, 0.2, 1), rgb(140, 40, 38), FAB)
	part(V(19.6, 0.16, 12.6), CF(0, 0.22, 1), RED, FAB)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			part(V(1.4, 0.18, 1.4), CF(sx * 9.2, 0.24, 1 + sz * 5.8) * A(0, math.pi / 4, 0), GOLD, FAB)
		end
		for k = -3, 3 do
			part(V(0.5, 0.08, 0.9), CF(sx * 12.75, 0.06, 1 + k * 2.4), CREAM, FAB)
		end
	end

	-- turntable: brass drum, teal top, cream inner disc, gold studs (top pieces turn)
	local top = Stage.TOP
	part(V(1.0, 16.2, 16.2), CF(0, 0.75, 0) * UP, BRASS, METAL, CYL)
	part(V(0.3, 16.6, 16.6), CF(0, 0.38, 0) * UP, rgb(120, 84, 40), METAL, CYL)
	local function spinner(size, at, color, mat, shape)
		local p = part(size, at, color, mat, shape, "Spin")
		table.insert(spin, { part = p, off = CF(0, -top, 0) * at })
	end
	spinner(V(0.16, 15.2, 15.2), CF(0, top - 0.1, 0) * UP, TEAL, nil, CYL)
	spinner(V(0.18, 11.6, 11.6), CF(0, top - 0.08, 0) * UP, CREAM, nil, CYL)
	spinner(V(0.2, 4, 4), CF(0, top - 0.07, 0) * UP, GOLD, METAL, CYL)
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		spinner(V(0.55, 0.55, 0.55), CF(math.cos(a) * 6.75, top + 0.02, math.sin(a) * 6.75), rgb(226, 176, 84), METAL, BALL)
		if k % 2 == 0 then
			spinner(V(1.6, 0.2, 0.5), CF(math.cos(a) * 4.2, top - 0.04, math.sin(a) * 4.2) * A(0, -a, 0), TEAL2)
		end
	end

	-- back wall, wainscot, gold trim
	part(V(72, 34, 2), CF(0, 17, -15), PLASTER)
	part(V(72, 3.2, 0.4), CF(0, 1.6, -13.8), rgb(150, 96, 62))
	part(V(72, 0.4, 0.6), CF(0, 3.3, -13.7), GOLD, METAL)
	part(V(72, 0.8, 1), CF(0, 20.4, -13.8), GOLD, METAL)
	part(V(72, 2.4, 0.2), CF(0, 5.2, -13.9), DEEP)
	local n = 0
	for x = -35, 35, 2.2 do
		if math.abs(x) > 12 then
			n += 1
			part(V(1.3, 1.3, 0.2), CF(x, 5.2, -13.75) * A(0, 0, math.pi / 4), if n % 2 == 0 then TEAL2 else WHITE)
		end
	end

	-- the iwan: a stepped pointed arch, gold frame around a deep teal niche with a diamond lattice
	local function arch(hw, base, rise, z, color, mat)
		part(V(hw * 2, rise - base, 0.3), CF(0, (base + rise) / 2, z), color, mat)
		local y = rise
		for _, f in { 0.8, 0.56, 0.32, 0.12 } do
			part(V(hw * 2 * f, 1.1, 0.3), CF(0, y + 0.55, z), color, mat)
			y += 1.1
		end
	end
	arch(10.8, 3.5, 16.6, -13.95, GOLD, METAL)
	arch(9.9, 3.5, 16.1, -13.8, DEEP)
	for _, x in { -7.2, -2.4, 2.4, 7.2 } do
		for _, y in { 6.4, 10, 13.6 } do
			part(V(2.5, 2.5, 0.2), CF(x, y, -13.62) * A(0, 0, math.pi / 4), TEAL)
			part(V(0.7, 0.7, 0.2), CF(x, y, -13.5) * A(0, 0, math.pi / 4), WHITE)
		end
	end
	part(V(1.6, 1.6, 0.2), CF(0, 17.6, -13.62) * A(0, 0, math.pi / 4), GOLD, METAL)
	local glow = part(V(0.2, 0.2, 0.2), CF(0, 10, -12), WHITE, nil, nil, "NicheLight")
	glow.Transparency = 1
	local nl = Instance.new("PointLight")
	nl.Color = rgb(140, 210, 220)
	nl.Range = 14
	nl.Brightness = 1.1
	nl.Parent = glow

	-- columns either side of the arch
	for _, sx in { -1, 1 } do
		local x = sx * 12.6
		part(V(2.8, 1, 2.8), CF(x, 0.5, -12.6), CREAM)
		part(V(15, 1.8, 1.8), CF(x, 8.5, -12.6) * UP, CREAM, nil, CYL)
		part(V(0.5, 2.1, 2.1), CF(x, 1.25, -12.6) * UP, GOLD, METAL, CYL)
		part(V(2.8, 1.2, 2.8), CF(x, 16.6, -12.6), GOLD, METAL)
		part(V(3.4, 0.5, 3.4), CF(x, 17.45, -12.6), CREAM)
	end

	-- theatre curtains on the sides, tied back with gold sashes
	for _, sx in { -1, 1 } do
		for k, dx in { 21.4, 23.5, 25.6, 27.7 } do
			part(V(2.3, 32, 0.6), CF(sx * dx, 16, -9 - (k % 2) * 0.5), if k % 2 == 0 then RED2 else WINE, FAB)
		end
		part(V(8.4, 0.7, 1.6), CF(sx * 24.5, 8, -9), GOLD, FAB)
		part(V(0.8, 1.6, 0.8), CF(sx * 21.1, 7.2, -8.4), GOLD, FAB)
	end

	-- hanging lanterns
	for _, sx in { -1, 1 } do
		local x, y, z = sx * 10.5, 14.2, -6
		part(V(0.15, 20, 0.15), CF(x, y + 11, z), rgb(60, 46, 34), METAL)
		part(V(1.7, 0.4, 1.7), CF(x, y + 1.2, z), BRASS, METAL)
		part(V(1.1, 1.1, 1.1), CF(x, y + 1.6, z), BRASS, METAL, BALL)
		part(V(1.5, 0.3, 1.5), CF(x, y - 1.1, z), BRASS, METAL)
		for _, c in { V(-0.62, 0, -0.62), V(0.62, 0, -0.62), V(-0.62, 0, 0.62), V(0.62, 0, 0.62) } do
			part(V(0.18, 2.1, 0.18), CF(x + c.X, y, z + c.Z), BRASS, METAL)
		end
		local lamp = part(V(1.0, 1.8, 1.0), CF(x, y, z), rgb(255, 196, 110), NEON, nil, "Lamp")
		local pl = Instance.new("PointLight")
		pl.Color = rgb(255, 186, 110)
		pl.Range = 20
		pl.Brightness = 1.4
		pl.Parent = lamp
	end

	-- potted palms behind the turntable
	for _, sx in { -1, 1 } do
		local x, z = sx * 17.5, -10
		part(V(2.6, 3.2, 3.2), CF(x, 1.3, z) * UP, rgb(176, 92, 58), nil, CYL)
		part(V(0.4, 3.7, 3.7), CF(x, 2.75, z) * UP, rgb(150, 76, 46), nil, CYL)
		part(V(0.1, 2.9, 2.9), CF(x, 2.66, z) * UP, rgb(90, 62, 40), nil, CYL)
		local tx = x
		for k = 0, 4 do
			tx += sx * 0.18
			part(V(0.95, 1.7, 0.95), CF(tx, 3.6 + k * 1.6, z) * A(0, 0, -sx * 0.06), if k % 2 == 0 then rgb(122, 86, 52) else rgb(104, 72, 44), WOODM)
		end
		local crown = CF(tx, 11.6, z)
		for k = 0, 6 do
			local a = k / 7 * math.pi * 2 + 0.3
			part(V(5.6, 0.2, 1.3), crown * A(0, a, 0) * A(0, 0, -0.42) * CF(2.6, 0, 0), if k % 2 == 0 then LEAF else LEAF2, Enum.Material.Grass)
		end
	end

	-- odds and ends: a chest by Yusuf, rolled carpets and a big jar on the other side
	part(V(3.6, 2.2, 2.4), CF(-17, 1.1, -3) * A(0, 0.2, 0), WOOD, WOODM)
	part(V(3.7, 0.5, 2.5), CF(-17, 2.45, -3) * A(0, 0.2, 0), WOOD2, WOODM)
	for _, dx in { -1.2, 1.2 } do
		part(V(0.3, 2.8, 2.6), CF(-17, 1.4, -3) * A(0, 0.2, 0) * CF(dx, 0, 0), GOLD, METAL)
	end
	local rolls = { { 14.8, 0.7, RED }, { 16.2, 0.7, TEAL }, { 15.5, 1.9, rgb(196, 150, 70) } }
	for _, r in rolls do
		part(V(5, 1.4, 1.4), CF(r[1], r[2], -4) * ALONG_Z, r[3], FAB, CYL)
	end
	part(V(2.8, 2.8, 2.8), CF(18, 1.4, 1.5), rgb(184, 108, 70), nil, BALL)
	part(V(0.9, 1.2, 1.2), CF(18, 3.1, 1.5) * UP, rgb(170, 98, 62), nil, CYL)
	part(V(0.25, 1.6, 1.6), CF(18, 3.6, 1.5) * UP, rgb(150, 84, 54), nil, CYL)

	-- light: a warm key light from above the camera, a soft fill
	local key = part(V(0.2, 0.2, 0.2), CFrame.lookAt(V(0, 20, 16), V(0, 3, 0)), WHITE, nil, nil, "KeyLight")
	key.Transparency = 1
	local sl = Instance.new("SpotLight")
	sl.Face = Enum.NormalId.Front
	sl.Angle = 75
	sl.Range = 45
	sl.Brightness = 2.6
	sl.Color = rgb(255, 234, 204)
	sl.Shadows = true
	sl.Parent = key
	local fill = part(V(0.2, 0.2, 0.2), CF(-3, 8, 8), WHITE, nil, nil, "FillLight")
	fill.Transparency = 1
	local fl = Instance.new("PointLight")
	fl.Color = rgb(255, 214, 176)
	fl.Range = 26
	fl.Brightness = 0.7
	fl.Parent = fill

	-- an invisible box over the turntable that the client fills with floating dust
	local motes = part(V(26, 12, 14), CF(0, 7, -2), WHITE, nil, nil, "Motes")
	motes.Transparency = 1

	return model, { origin = o, spin = spin, motes = motes }
end

-- where the subject stands: the turntable centre, turned by yaw
function Stage.subject(o: CFrame, yaw: number): CFrame
	return o * CF(0, Stage.TOP, 0) * A(0, yaw, 0)
end

-- Yusuf's feet for a tab, turned half toward the camera and half toward the turntable
function Stage.yusuf(o: CFrame, kind: string): CFrame
	local f = Stage.FRAME[kind] or Stage.FRAME.Camels
	local at = f.yusuf + V(0, Stage.RUG, 0)
	return o * CFrame.lookAt(at, at + f.look)
end

-- camera that fits the tab's box into the part of the screen left of the panel (free = 0..1 of the width)
function Stage.camera(o: CFrame, kind: string, fov: number, aspect: number, free: number): CFrame
	local f = Stage.FRAME[kind] or Stage.FRAME.Camels
	local tanV = math.tan(math.rad(fov) / 2)
	local tanH = tanV * aspect
	local dist = math.max(f.halfW / (tanH * free), f.halfH / tanV)
	local shift = (1 - free) * dist * tanH
	local aim = f.centre + V(shift, 0, 0)
	local eye = aim + V(0, dist * 0.07, dist)
	return o * CFrame.lookAt(eye, aim)
end

-- turn the turntable's top pieces
function Stage.turn(info, yaw: number)
	local base = info.origin * CF(0, Stage.TOP, 0) * A(0, yaw, 0)
	for _, s in info.spin do
		s.part.CFrame = base * s.off
	end
end

return Stage
