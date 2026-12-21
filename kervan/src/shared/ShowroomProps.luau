-- Small part-built props for Yusuf's showroom: the camel gear (bell, saddle cover, saddlebags) and what each
-- class wears and carries. Each prop is { part, bone | on, cf }: gear cf is in the camel's rest pose with its
-- feet at the origin (RigVisual:Attach), class cf is relative to an R15 body part, scaled by the avatar.
-- Uses only Instance / CFrame / Vector3 / Color3 / Enum so previews can build it in Lune.
local Props = {}

local V = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local UP = A(0, 0, math.pi / 2)
local ALONG_Z = A(0, math.pi / 2, 0)

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local GOLD = rgb(214, 162, 58)
local BRASS = rgb(196, 150, 70)

local function piece(size: Vector3, color: Color3, mat, shape)
	local p = Instance.new("Part")
	p.Name = "Prop"
	p.Size = size
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local FAB, METAL, WOOD = Enum.Material.Fabric, Enum.Material.Metal, Enum.Material.Wood

-- camel gear ------------------------------------------------------------------------------------------------

function Props.gear(id: string)
	local out = {}
	local function add(bone, size, cf, color, mat, shape)
		table.insert(out, { part = piece(size, color, mat, shape), bone = bone, cf = cf })
	end
	if id == "Bell" then
		add("neck2", V(0.34, 1.5, 1.5), CF(0, 6.7, -4.62) * A(0.35, 0, 0) * UP, rgb(150, 36, 40), FAB, CYL)
		add("neck2", V(0.16, 0.6, 0.16), CF(0, 6.25, -5.18), rgb(150, 36, 40), FAB)
		add("neck2", V(0.8, 0.8, 0.8), CF(0, 5.8, -5.2), GOLD, METAL, BALL)
		add("neck2", V(0.12, 0.9, 0.9), CF(0, 5.55, -5.2) * UP, GOLD, METAL, CYL)
		add("neck2", V(0.24, 0.24, 0.24), CF(0, 5.3, -5.2), rgb(90, 66, 30), METAL, BALL)
	elseif id == "Padlock" then
		local iron = rgb(70, 62, 56)
		add("body", V(0.2, 0.62, 0.56), CF(1.98, 4.75, 1.05), BRASS, METAL)
		add("body", V(0.24, 0.16, 0.6), CF(1.99, 5.06, 1.05), GOLD, METAL)
		add("body", V(0.22, 0.14, 0.14), CF(2.0, 4.72, 1.05), iron, METAL)
		add("body", V(0.12, 0.42, 0.1), CF(1.98, 5.24, 0.86), iron, METAL)
		add("body", V(0.12, 0.42, 0.1), CF(1.98, 5.24, 1.24), iron, METAL)
		add("body", V(0.12, 0.1, 0.48), CF(1.98, 5.42, 1.05), iron, METAL)
	elseif id == "Cover" then
		local blue, trim, red = rgb(44, 79, 138), rgb(230, 190, 90), rgb(168, 48, 44)
		for _, sx in { -1, 1 } do
			add("body", V(0.14, 2.4, 3.5), CF(sx * 1.88, 5.5, 0.25), blue, FAB)
			add("body", V(0.16, 0.3, 3.6), CF(sx * 1.9, 4.35, 0.25), trim, FAB)
			add("body", V(0.16, 2.5, 0.24), CF(sx * 1.9, 5.5, -1.5), trim, FAB)
			add("body", V(0.16, 2.5, 0.24), CF(sx * 1.9, 5.5, 2.0), trim, FAB)
			add("body", V(0.18, 0.7, 0.7), CF(sx * 1.93, 5.6, 0.25) * A(math.pi / 4, 0, 0), red, FAB)
			add("body", V(0.2, 0.3, 0.3), CF(sx * 1.95, 5.6, 0.25) * A(math.pi / 4, 0, 0), trim, FAB)
			for k = -2, 2 do
				add("body", V(0.18, 0.55, 0.22), CF(sx * 1.9, 3.95, 0.25 + k * 0.8), red, FAB)
				add("body", V(0.24, 0.24, 0.24), CF(sx * 1.9, 3.62, 0.25 + k * 0.8), trim, FAB, BALL)
			end
		end
	elseif id == "Saddlebags" then
		local leather, flap = rgb(122, 80, 46), rgb(96, 60, 34)
		for _, sx in { -1, 1 } do
			add("body", V(0.9, 1.7, 1.6), CF(sx * 2.08, 5.2, 2.15), leather)
			add("body", V(0.96, 0.66, 1.66), CF(sx * 2.09, 5.87, 2.15), flap)
			add("body", V(0.12, 0.34, 0.3), CF(sx * 2.58, 5.57, 2.15), GOLD, METAL)
			add("body", V(1.0, 0.16, 0.2), CF(sx * 1.65, 6.4, 2.15), flap)
		end
	end
	return out
end

-- class outfits ---------------------------------------------------------------------------------------------

-- s = avatar size against the default R15 (head 1.2 studs). Each entry: { part, on = R15 part name, cf }
function Props.class(id: string, s: number)
	local out = {}
	local function add(on, size, cf, color, mat, shape)
		local p = piece(size * s, color, mat, shape)
		table.insert(out, { part = p, on = on, cf = cf.Rotation + cf.Position * s })
	end
	local function wrap(cloth, band)
		add("Head", V(0.48, 1.62, 1.62), CF(0, 0.44, 0.02) * UP, cloth, FAB, CYL)
		add("Head", V(0.36, 1.36, 1.36), CF(0, 0.78, 0.04) * UP, cloth, FAB, CYL)
		add("Head", V(1.2, 1.1, 0.14), CF(0, -0.1, 0.74), cloth, FAB)
		if band then
			add("Head", V(0.16, 1.68, 1.68), CF(0, 0.46, 0.02) * UP, band, FAB, CYL)
		end
	end
	local function staff(hand, len, color)
		add(hand, V(len, 0.3, 0.3), CF(0, 0.6, -0.05) * UP, color, WOOD, CYL)
		return 0.6 + len / 2
	end
	if id == "Traveler" then
		wrap(rgb(234, 222, 196), rgb(176, 132, 84))
		local tip = staff("LeftHand", 6.4, rgb(128, 90, 56))
		add("LeftHand", V(0.5, 0.5, 0.5), CF(0, tip, -0.05), rgb(104, 72, 44), WOOD, BALL)
		add("LowerTorso", V(0.95, 0.95, 0.95), CF(0.95, -0.15, 0.1), rgb(140, 96, 60), FAB, BALL)
		add("LowerTorso", V(0.3, 0.3, 0.3), CF(0.95, 0.4, 0.1) * UP, rgb(96, 64, 40), WOOD, CYL)
	elseif id == "Cameleer" then
		wrap(rgb(176, 44, 44), nil)
		add("Head", V(0.16, 1.7, 1.7), CF(0, 0.52, 0.02) * UP, rgb(34, 28, 28), FAB, CYL)
		local tip = staff("LeftHand", 6.0, rgb(96, 66, 40))
		add("LeftHand", V(0.26, 0.26, 1.0), CF(0, tip, -0.4), rgb(96, 66, 40), WOOD)
		add("LeftHand", V(0.26, 0.8, 0.26), CF(0, tip - 0.3, -0.85), rgb(96, 66, 40), WOOD)
		add("LowerTorso", V(0.36, 1.1, 1.1), CF(1.0, -0.2, 0) , rgb(196, 172, 120), FAB, CYL)
		add("LowerTorso", V(0.38, 0.6, 0.6), CF(1.0, -0.2, 0), rgb(150, 124, 80), FAB, CYL)
	elseif id == "Scout" then
		wrap(rgb(52, 72, 104), rgb(200, 180, 140))
		for _, sx in { -1, 1 } do
			add("Head", V(0.22, 0.44, 0.44), CF(sx * 0.27, 0.64, -0.62) * ALONG_Z, BRASS, METAL, CYL)
			add("Head", V(0.06, 0.3, 0.3), CF(sx * 0.27, 0.64, -0.74) * ALONG_Z, rgb(70, 140, 170), Enum.Material.Glass, CYL)
		end
		add("RightHand", V(1.6, 0.32, 0.32), CF(0, -0.15, -0.75) * ALONG_Z, BRASS, METAL, CYL)
		add("RightHand", V(0.5, 0.42, 0.42), CF(0, -0.15, -1.55) * ALONG_Z, BRASS, METAL, CYL)
		add("UpperTorso", V(1.9, 1.6, 0.14), CF(0, -0.1, 0.62), rgb(52, 72, 104), FAB)
	elseif id == "Guard" then
		local steel = rgb(150, 152, 162)
		add("Head", V(0.6, 1.56, 1.56), CF(0, 0.54, 0) * UP, steel, METAL, CYL)
		add("Head", V(1.34, 1.34, 1.34), CF(0, 0.8, 0), steel, METAL, BALL)
		add("Head", V(0.14, 1.76, 1.76), CF(0, 0.26, 0) * UP, rgb(110, 112, 122), METAL, CYL)
		add("Head", V(0.5, 0.16, 0.16), CF(0, 1.58, 0) * UP, GOLD, METAL, CYL)
		add("LeftLowerArm", V(0.2, 2.3, 2.3), CF(-0.42, 0, 0), rgb(120, 40, 36), WOOD, CYL)
		add("LeftLowerArm", V(0.14, 2.5, 2.5), CF(-0.36, 0, 0), BRASS, METAL, CYL)
		add("LeftLowerArm", V(0.5, 0.5, 0.5), CF(-0.56, 0, 0), GOLD, METAL, BALL)
		local tip = staff("RightHand", 7.2, rgb(110, 78, 48))
		add("RightHand", V(1.0, 0.34, 0.34), CF(0, tip + 0.45, -0.05) * UP, rgb(196, 198, 206), METAL, CYL)
		add("RightHand", V(0.4, 0.2, 0.2), CF(0, tip + 1.05, -0.05) * UP, rgb(196, 198, 206), METAL, CYL)
	elseif id == "Healer" then
		local red = rgb(190, 40, 40)
		wrap(rgb(242, 240, 232), red)
		add("LowerTorso", V(0.5, 1.0, 1.2), CF(-1.0, -0.25, 0), rgb(130, 92, 58))
		add("LowerTorso", V(0.06, 0.6, 0.2), CF(-1.27, -0.2, 0), red)
		add("LowerTorso", V(0.06, 0.2, 0.6), CF(-1.27, -0.2, 0), red)
		add("UpperTorso", V(0.18, 2.6, 0.12), CF(0, 0, -0.56) * A(0, 0, 0.75), rgb(110, 76, 46))
		add("RightHand", V(0.5, 0.62, 0.62), CF(0, -0.25, -0.25), rgb(246, 244, 236), FAB, CYL)
	elseif id == "Merchant" then
		local plum = rgb(112, 58, 132)
		wrap(rgb(238, 224, 190), plum)
		add("Head", V(0.4, 0.4, 0.3), CF(0, 0.62, -0.8), rgb(196, 40, 52), METAL, BALL)
		add("Head", V(0.12, 0.56, 0.56), CF(0, 0.62, -0.78) * ALONG_Z, GOLD, METAL, CYL)
		add("UpperTorso", V(1.7, 1.5, 0.8), CF(0, 0, 0.9), rgb(140, 92, 54), FAB)
		add("UpperTorso", V(2.6, 0.7, 0.7), CF(0, 0.95, 0.95), plum, FAB, CYL)
		add("UpperTorso", V(2.7, 0.3, 0.3), CF(0, 0.95, 0.95), GOLD, FAB, CYL)
		add("LowerTorso", V(0.8, 0.8, 0.8), CF(0.95, -0.2, -0.1), rgb(170, 118, 62), FAB, BALL)
		add("LowerTorso", V(0.24, 0.36, 0.36), CF(0.95, 0.24, -0.1) * UP, GOLD, METAL, CYL)
		add("RightHand", V(0.14, 0.7, 0.7), CF(0, -0.15, -0.5) * ALONG_Z, GOLD, METAL, CYL)
	elseif id == "Marksman" then
		local strap, brass = rgb(84, 52, 32), rgb(222, 170, 74)
		wrap(rgb(44, 42, 46), rgb(150, 44, 36))
		add("UpperTorso", V(0.4, 2.5, 0.14), CF(0, 0, -0.56) * A(0, 0, 0.75), strap)
		for i = -3, 3 do
			add("UpperTorso", V(0.14, 0.42, 0.16), CF(0, 0, -0.66) * A(0, 0, 0.75) * CF(0, i * 0.3, 0) * A(0, 0, math.pi / 2), brass, METAL)
		end
		add("LowerTorso", V(2.1, 0.36, 1.1), CF(0, 0.05, 0), strap)
		add("LowerTorso", V(0.6, 0.6, 0.4), CF(-0.8, -0.2, -0.6), strap)
		add("RightHand", V(0.3, 0.75, 0.36), CF(0, -0.1, -0.1) * A(0.35, 0, 0), rgb(96, 40, 30))
		add("RightHand", V(0.3, 0.34, 1.5), CF(0, 0.22, -0.85), rgb(96, 40, 30))
		add("RightHand", V(1.7, 0.3, 0.3), CF(0, 0.42, -1.05) * ALONG_Z, brass, METAL, CYL)
	end
	return out
end

-- what each class does when it comes onto the turntable (Yusuf's R15 emotes)
Props.POSE = { Traveler = "wave", Cameleer = "point", Scout = "point", Guard = "cheer", Healer = "cheer", Merchant = "wave", Marksman = "point" }

return Props
