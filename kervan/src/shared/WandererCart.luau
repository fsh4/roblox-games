-- The wandering merchant's cart (v39): a covered two-wheeled cart in the map's chunky style. A plank bed with
-- painted side boards, a striped cloth cover on wooden hoops, two big spoked wheels, a pole and yoke out front for
-- the camel pair, the driver's bench, and his wares tied on and hanging (pots, rolled rugs, a lantern, a pennant).
-- Pivot: on the ground under the axle, facing -Z. Attachments on Main: DriverSeat, PoleTip, StepDown.
-- The wheels are the sub-models WheelL and WheelR (their pivots on the axle) so they can be turned.
local R = if script
	then { Instance = Instance, Vector3 = Vector3, CFrame = CFrame, Color3 = Color3, Enum = Enum }
	else require("@lune/roblox")

local V3, CF, rgb = R.Vector3.new, R.CFrame, R.Color3.fromRGB

local Cart = {}

Cart.WHEEL_R = 2.5
Cart.AXLE_Y = 2.5
Cart.BED_Y = 3.4
Cart.POLE_Z = -12.5

local WOOD = rgb(124, 80, 46)
local DARK = rgb(84, 52, 30)
local PLANK = rgb(150, 100, 58)
local IRON = rgb(64, 60, 58)
local BRASS = rgb(196, 150, 70)
local RED = rgb(168, 50, 42)
local TEAL = rgb(40, 150, 140)
local CREAM = rgb(240, 226, 196)
local CLOTH = { rgb(236, 222, 190), rgb(176, 64, 48) }
local ROPE = rgb(206, 176, 120)

local function part(parent, name, size, cf, color, shape, material)
	local p = R.Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Shape = if shape == "Cyl" then R.Enum.PartType.Cylinder elseif shape == "Ball" then R.Enum.PartType.Ball else R.Enum.PartType.Block
	p.Material = if material == "Neon" then R.Enum.Material.Neon else R.Enum.Material.SmoothPlastic
	p.TopSurface = R.Enum.SurfaceType.Smooth
	p.BottomSurface = R.Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = size.Magnitude > 2
	p.Parent = parent
	return p
end

local function wheel(model, name, x)
	local w = R.Instance.new("Model")
	w.Name = name
	w.Parent = model
	local r = Cart.WHEEL_R
	local c = CF.new(x, Cart.AXLE_Y, 0.6)
	local hub = part(w, "Hub", V3(0.9, 1.1, 1.1), c * CF.Angles(0, 0, 0), DARK, "Cyl")
	part(w, "Cap", V3(0.3, 0.6, 0.6), c * CF.new(x > 0 and 0.55 or -0.55, 0, 0), BRASS, "Cyl")
	local n = 14
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local seg = 2 * math.pi * r / n + 0.12
		part(w, "Rim" .. k, V3(0.5, 0.42, seg), c * CF.Angles(a, 0, 0) * CF.new(0, r - 0.2, 0), WOOD)
		part(w, "Tyre" .. k, V3(0.56, 0.14, seg), c * CF.Angles(a, 0, 0) * CF.new(0, r + 0.06, 0), IRON)
	end
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		part(w, "Spoke" .. k, V3(0.22, r - 0.5, 0.22), c * CF.Angles(a, 0, 0) * CF.new(0, (r - 0.5) / 2 + 0.25, 0), PLANK)
	end
	w.PrimaryPart = hub
	w.WorldPivot = c
	return w
end

function Cart.build()
	local m = R.Instance.new("Model")
	m.Name = "WandererCart"
	local y = Cart.BED_Y
	local main = part(m, "Main", V3(5.6, 0.6, 9), CF.new(0, y, 0), PLANK)
	main.CastShadow = true
	for k = -3, 3 do
		part(m, "Plank" .. k, V3(0.08, 0.62, 9.02), CF.new(k * 0.8, y, 0), DARK)
	end
	part(m, "Frame", V3(5.9, 0.4, 9.3), CF.new(0, y - 0.45, 0), DARK)
	part(m, "Axle", V3(7.4, 0.5, 0.5), CF.new(0, Cart.AXLE_Y, 0.6), DARK)
	for _, sx in { -1, 1 } do
		local x = sx * 2.85
		part(m, "Side" .. sx, V3(0.35, 1.5, 9), CF.new(x, y + 1.05, 0), WOOD)
		part(m, "SideStripe" .. sx, V3(0.4, 0.3, 8.8), CF.new(x, y + 1.15, 0), RED)
		part(m, "SideStripe2_" .. sx, V3(0.42, 0.12, 8.8), CF.new(x, y + 0.85, 0), TEAL)
		for k = -2, 2 do
			part(m, "Diamond" .. sx .. k, V3(0.44, 0.36, 0.36), CF.new(x, y + 1.15, k * 1.7) * CF.Angles(math.rad(45), 0, 0), CREAM)
		end
		part(m, "Rail" .. sx, V3(0.5, 0.25, 9.2), CF.new(x, y + 1.85, 0), DARK)
	end
	part(m, "Back", V3(5.6, 1.5, 0.35), CF.new(0, y + 1.05, 4.35), WOOD)
	part(m, "BackStripe", V3(5.4, 0.3, 0.4), CF.new(0, y + 1.15, 4.35), RED)
	part(m, "Front", V3(5.6, 1.0, 0.35), CF.new(0, y + 0.8, -4.35), WOOD)

	-- the cover: hoops and striped cloth on a half circle
	local r, base = 2.9, y + 1.9
	local steps = 9
	for k = 0, steps - 1 do
		local a0 = k / steps * math.pi
		local a1 = (k + 1) / steps * math.pi
		local am = (a0 + a1) / 2
		local w = 2 * r * math.sin((a1 - a0) / 2) + 0.08
		local cf = CF.new(math.cos(am) * r, base + math.sin(am) * r, 0.2) * CF.Angles(0, 0, am - math.pi / 2)
		part(m, "Cloth" .. k, V3(w, 0.22, 8.2), cf, CLOTH[k % 2 + 1])
		for h, z in { -3.9, 0.2, 4.2 } do
			local hc = CF.new(math.cos(am) * (r + 0.14), base + math.sin(am) * (r + 0.14), z) * CF.Angles(0, 0, am - math.pi / 2)
			part(m, "Hoop" .. h .. "_" .. k, V3(w, 0.22, 0.32), hc, DARK)
		end
	end
	part(m, "CoverEdgeF", V3(0.3, 0.3, 0.3), CF.new(0, base + r + 0.2, -3.9), BRASS, "Ball")
	part(m, "CoverEdgeB", V3(0.3, 0.3, 0.3), CF.new(0, base + r + 0.2, 4.2), BRASS, "Ball")

	-- the driver's bench up front, under the cover's edge
	local bench = part(m, "Bench", V3(4.2, 0.4, 1.3), CF.new(0, y + 1.6, -3.6), WOOD)
	part(m, "BenchBack", V3(4.2, 1.0, 0.25), CF.new(0, y + 2.25, -2.95), DARK)
	part(m, "BenchLegL", V3(0.3, 1.2, 0.3), CF.new(-1.8, y + 0.9, -3.6), DARK)
	part(m, "BenchLegR", V3(0.3, 1.2, 0.3), CF.new(1.8, y + 0.9, -3.6), DARK)
	part(m, "Cushion", V3(3.4, 0.22, 1.1), CF.new(0, y + 1.9, -3.6), RED)
	part(m, "Footboard", V3(4.4, 0.25, 1.2), CF.new(0, y + 0.3, -5.0) * CF.Angles(math.rad(-20), 0, 0), PLANK)

	-- pole and yoke for the camel pair
	local poleLen = math.abs(Cart.POLE_Z) - 4.5
	part(m, "Pole", V3(0.42, 0.42, poleLen), CF.new(0, y - 0.1, -4.5 - poleLen / 2), DARK)
	part(m, "PoleCap", V3(0.6, 0.6, 0.6), CF.new(0, y - 0.1, Cart.POLE_Z), BRASS, "Ball")
	part(m, "Yoke", V3(6.4, 0.42, 0.5), CF.new(0, y - 0.1, Cart.POLE_Z + 0.8), WOOD)
	for _, sx in { -1, 1 } do
		part(m, "YokeEnd" .. sx, V3(0.5, 0.5, 0.5), CF.new(sx * 3.2, y - 0.1, Cart.POLE_Z + 0.8), BRASS, "Ball")
	end

	-- wares: pots on hooks under the rails, rolled rugs on the back, a chest, a lantern and a pennant
	for k, z in { -2.4, -0.6, 1.2, 3.0 } do
		for _, sx in { -1, 1 } do
			local x = sx * 3.25
			part(m, "Hook" .. sx .. k, V3(0.1, 0.6, 0.1), CF.new(x, y + 1.5, z), IRON)
			local col = if (k + sx) % 2 == 0 then rgb(196, 112, 60) else rgb(214, 160, 62)
			part(m, "Pot" .. sx .. k, V3(0.8, 0.8, 0.8), CF.new(x + sx * 0.1, y + 0.9, z), col, "Ball")
			part(m, "PotNeck" .. sx .. k, V3(0.4, 0.4, 0.4), CF.new(x + sx * 0.1, y + 1.35, z), col)
		end
	end
	for k, c in { RED, TEAL, rgb(214, 170, 70) } do
		part(m, "Rug" .. k, V3(4.6, 0.7, 0.7), CF.new(0, y + 0.7 + k * 0.62, 4.95), c, "Cyl")
		part(m, "RugBand" .. k, V3(0.2, 0.74, 0.74), CF.new(-1.6, y + 0.7 + k * 0.62, 4.95), CREAM, "Cyl")
		part(m, "RugBandR" .. k, V3(0.2, 0.74, 0.74), CF.new(1.6, y + 0.7 + k * 0.62, 4.95), CREAM, "Cyl")
	end
	part(m, "Chest", V3(2.2, 1.2, 1.4), CF.new(0.9, y + 0.9, 2.2), rgb(110, 66, 36))
	part(m, "ChestLid", V3(2.3, 0.35, 1.5), CF.new(0.9, y + 1.6, 2.2), RED)
	part(m, "ChestLock", V3(0.3, 0.4, 0.1), CF.new(0.9, y + 1.25, 1.48), BRASS)
	part(m, "Sack", V3(1.4, 1.4, 1.4), CF.new(-1.3, y + 1.0, 1.8), rgb(196, 168, 112), "Ball")
	part(m, "SackTie", V3(0.5, 0.4, 0.5), CF.new(-1.3, y + 1.75, 1.8), ROPE)
	part(m, "LampPost", V3(0.16, 1.3, 0.16), CF.new(2.4, base + 1.2, -4.2), IRON)
	part(m, "LampArm", V3(0.16, 0.16, 0.8), CF.new(2.4, base + 1.85, -4.55), IRON)
	part(m, "Lantern", V3(0.55, 0.75, 0.55), CF.new(2.4, base + 1.35, -4.95), BRASS)
	local flame = part(m, "LanternFlame", V3(0.32, 0.42, 0.32), CF.new(2.4, base + 1.35, -4.95), rgb(255, 190, 90), "Ball", "Neon")
	flame.CastShadow = false
	part(m, "FlagPole", V3(0.14, 3.4, 0.14), CF.new(-2.2, base + 3.4, 4.0), DARK)
	part(m, "Pennant", V3(0.06, 0.8, 1.8), CF.new(-2.2, base + 4.6, 4.95), TEAL)
	part(m, "PennantTip", V3(0.06, 0.4, 0.5), CF.new(-2.2, base + 4.6, 6.0), CREAM)

	wheel(m, "WheelL", -3.55)
	wheel(m, "WheelR", 3.55)

	local function attach(name, cf)
		local a = R.Instance.new("Attachment")
		a.Name = name
		a.CFrame = main.CFrame:Inverse() * cf
		a.Parent = main
	end
	attach("DriverSeat", CF.new(0, y + 1.8, -3.6))
	attach("PoleTip", CF.new(0, y - 0.1, Cart.POLE_Z + 0.8))
	attach("StepDown", CF.new(-4.6, 0, -3.2))
	m.PrimaryPart = main
	m.WorldPivot = CF.new()
	return m, bench
end

return Cart
