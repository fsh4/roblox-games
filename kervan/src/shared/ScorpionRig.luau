-- Builds the desert scorpion (8d2): an invisible HumanoidRootPart a hand above the sand, a chitin body, six legs, two
-- claws and a five-piece tail curled over the back, hung off Motor6D joints that the clients drive (CritterController:
-- legs scuttle, claws snap, the tail sways and strikes). A Humanoid walks it, like the jackal.
local R = if script
	then { Instance = Instance, Vector3 = Vector3, CFrame = CFrame, Color3 = Color3, Enum = Enum }
	else require("@lune/roblox")
local Instance, Vector3, CFrame, Color3, Enum = R.Instance, R.Vector3, R.CFrame, R.Color3, R.Enum

local ScorpionRig = {}

ScorpionRig.FEET = 0.75 -- root centre above the ground
ScorpionRig.ROOT = Vector3.new(1.6, 0.6, 2.2)
ScorpionRig.HEALTH = 10
ScorpionRig.SPEED = 11
ScorpionRig.TAIL = 5

local SHELL = Color3.fromRGB(96, 60, 30)
local SHELL_D = Color3.fromRGB(60, 36, 20)
local SHELL_L = Color3.fromRGB(150, 98, 46)
local STING = Color3.fromRGB(36, 20, 16)

local function part(model: Model, name: string, size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = true
	p.Massless = true
	p.Parent = model
	return p
end

local function joint(name: string, a: BasePart, b: BasePart, pivot: CFrame)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = a
	m.Part1 = b
	m.C0 = a.CFrame:Inverse() * pivot
	m.C1 = b.CFrame:Inverse() * pivot
	m.Parent = a
end

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("Weld")
	w.Part0 = a
	w.Part1 = b
	w.C0 = a.CFrame:Inverse() * b.CFrame
	w.Parent = a
end

function ScorpionRig.build(cf: CFrame, rng: Random?): Model
	local r = rng or (Random :: any).new()
	local model = Instance.new("Model")
	model.Name = "Scorpion"
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = ScorpionRig.ROOT
	root.Transparency = 1
	root.CanCollide = true
	root.CanTouch = false
	root.CFrame = cf
	root.Parent = model
	local k = 0.9 + r:NextNumber() * 0.2
	local shell = Color3.new(SHELL.R * k, SHELL.G * k, SHELL.B * k)

	local body = part(model, "Body", Vector3.new(1.25, 0.42, 1.5), cf * CFrame.new(0, -0.1, -0.1), shell)
	joint("Body", root, body, cf * CFrame.new(0, -0.1, -0.1))
	local head = part(model, "Head", Vector3.new(0.95, 0.34, 0.62), cf * CFrame.new(0, -0.12, -1.1), SHELL_D)
	weld(body, head)
	for _, sx in { -0.18, 0.18 } do
		local eye = part(model, "Eye", Vector3.new(0.14, 0.14, 0.14), cf * CFrame.new(sx, 0.07, -1.28), Color3.fromRGB(20, 14, 12), Enum.PartType.Ball)
		weld(head, eye)
	end
	local ridge = part(model, "Ridge", Vector3.new(0.5, 0.12, 1.3), cf * CFrame.new(0, 0.15, -0.1), SHELL_L)
	weld(body, ridge)
	local belly = part(model, "Belly", Vector3.new(1.0, 0.36, 0.6), cf * CFrame.new(0, -0.12, 0.85), shell)
	weld(body, belly)

	-- legs: three a side, slanting down and out, front pair reaching forward
	for side = -1, 1, 2 do
		for i, z in { -0.45, 0.05, 0.55 } do
			local yaw = math.rad(({ 28, 0, -28 })[i] * side)
			local pivot = cf * CFrame.new(side * 0.58, -0.12, z)
			local legCF = pivot * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, -side * 0.55) * CFrame.new(side * 0.42, 0, 0)
			local leg = part(model, "Leg" .. (if side < 0 then "L" else "R") .. i, Vector3.new(0.9, 0.13, 0.13), legCF, SHELL_D)
			joint(leg.Name, body, leg, pivot)
			local footCF = legCF * CFrame.new(side * 0.45, 0, 0) * CFrame.Angles(0, 0, -side * 0.9) * CFrame.new(side * 0.22, 0, 0)
			local foot = part(model, "Foot", Vector3.new(0.48, 0.11, 0.11), footCF, SHELL_D)
			weld(leg, foot)
		end
	end

	-- claws: an arm out front and a pincer of two jaws
	for side = -1, 1, 2 do
		local name = if side < 0 then "ArmL" else "ArmR"
		local pivot = cf * CFrame.new(side * 0.42, -0.1, -1.25)
		local armCF = pivot * CFrame.Angles(0, math.rad(side * -35), 0) * CFrame.new(0, 0, -0.35)
		local arm = part(model, name, Vector3.new(0.24, 0.22, 0.75), armCF, shell)
		joint(name, body, arm, pivot)
		local handCF = armCF * CFrame.new(0, 0, -0.38) * CFrame.Angles(0, math.rad(side * 40), 0) * CFrame.new(0, 0, -0.3)
		local hand = part(model, "Hand" .. (if side < 0 then "L" else "R"), Vector3.new(0.42, 0.28, 0.55), handCF, SHELL_L)
		weld(arm, hand)
		local jawPivot = handCF * CFrame.new(-side * 0.1, 0, -0.25)
		local jawCF = jawPivot * CFrame.new(0, 0, -0.22)
		local jaw = part(model, "Jaw" .. (if side < 0 then "L" else "R"), Vector3.new(0.14, 0.18, 0.45), jawCF, SHELL_D)
		joint(jaw.Name, hand, jaw, jawPivot)
		local fixed = part(model, "Finger", Vector3.new(0.14, 0.18, 0.4), handCF * CFrame.new(side * 0.14, 0, -0.45), SHELL_L)
		weld(hand, fixed)
	end

	-- the tail: five segments, each tipped further up and over, then the bulb and the sting
	local prev: BasePart = belly
	local pivot = cf * CFrame.new(0, -0.05, 1.12)
	local dir = CFrame.Angles(math.rad(-25), 0, 0)
	local base = cf.Rotation
	for i = 1, ScorpionRig.TAIL do
		local len = 0.5 - i * 0.03
		local frame = CFrame.new(pivot.Position) * base * dir
		local seg = part(model, "Tail" .. i, Vector3.new(0.4 - i * 0.03, 0.36 - i * 0.02, len), frame * CFrame.new(0, 0, len / 2), if i % 2 == 0 then SHELL_L else shell)
		joint(seg.Name, prev, seg, CFrame.new(pivot.Position) * base * dir)
		pivot = frame * CFrame.new(0, 0, len)
		dir = dir * CFrame.Angles(math.rad(-34), 0, 0)
		prev = seg
	end
	local bulbCF = CFrame.new(pivot.Position) * base * dir * CFrame.new(0, 0, 0.18)
	local bulb = part(model, "Bulb", Vector3.new(0.34, 0.34, 0.42), bulbCF, SHELL_L, Enum.PartType.Ball)
	weld(prev, bulb)
	local sting = Instance.new("WedgePart")
	sting.Name = "Sting"
	sting.Size = Vector3.new(0.08, 0.2, 0.4)
	sting.CFrame = bulbCF * CFrame.new(0, -0.08, 0.32) * CFrame.Angles(math.rad(180), 0, 0)
	sting.Color = STING
	sting.Material = Enum.Material.SmoothPlastic
	sting.CanCollide, sting.CanTouch, sting.Massless = false, false, true
	sting.Parent = model
	weld(bulb, sting)

	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.HipHeight = ScorpionRig.FEET - root.Size.Y / 2
	hum.MaxHealth = ScorpionRig.HEALTH
	hum.Health = ScorpionRig.HEALTH
	hum.WalkSpeed = ScorpionRig.SPEED
	hum.RequiresNeck = false
	hum.BreakJointsOnDeath = false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged
	hum.HealthDisplayDistance = 40
	hum.NameDisplayDistance = 0
	hum.Parent = model
	model.PrimaryPart = root
	return model
end

return ScorpionRig
