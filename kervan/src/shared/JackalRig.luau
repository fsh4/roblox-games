-- Builds the jackal: an invisible HumanoidRootPart collider and a dozen and a half block parts hung off it with
-- Motor6D joints (the clients drive their Transform: trot, gallop, crouch, bite, howl) and rigid welds for the
-- small parts that ride on the head and body. A Humanoid walks it, so the server just calls MoveTo.
local Enemies = require(script.Parent.Enemies)

local JackalRig = {}

local function v3(t)
	return Vector3.new(t[1], t[2], t[3])
end

function JackalRig.build(cf: CFrame, rng: Random?): Model
	local r = rng or Random.new()
	local model = Instance.new("Model")
	model.Name = "Jackal"
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = v3(Enemies.JACKAL_ROOT)
	root.Transparency = 1
	root.CanCollide = true
	root.CanTouch = false
	root.CFrame = cf
	root.Parent = model
	local shade = 0.88 + r:NextNumber() * 0.24
	local parts: { [string]: BasePart } = { HumanoidRootPart = root }
	for _, d in Enemies.JACKAL_PARTS do
		local p = Instance.new("Part")
		p.Name = d.name
		p.Size = v3(d.size)
		local rot = d.rot
		p.CFrame = cf * CFrame.new(v3(d.at)) * (if rot then CFrame.Angles(math.rad(rot[1]), math.rad(rot[2]), math.rad(rot[3])) else CFrame.new())
		local t = Enemies.JACKAL_TONES[d.tone]
		local k = if d.tone == 5 or d.tone == 4 then 1 else shade
		p.Color = Color3.fromRGB(math.clamp(t[1] * k, 0, 255), math.clamp(t[2] * k, 0, 255), math.clamp(t[3] * k, 0, 255))
		p.Material = if d.tone == 5 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = true
		p.Massless = true
		p.CastShadow = d.tone ~= 5
		p.Parent = model
		parts[d.name] = p
	end
	for _, d in Enemies.JACKAL_PARTS do
		local p = parts[d.name]
		if d.joint then
			local parent = parts[d.joint]
			local pivot = cf * CFrame.new(v3(d.pivot or d.at))
			local m = Instance.new("Motor6D")
			m.Name = d.name
			m.Part0 = parent
			m.Part1 = p
			m.C0 = parent.CFrame:Inverse() * pivot
			m.C1 = p.CFrame:Inverse() * pivot
			m.Parent = parent
		elseif d.weld then
			local parent = parts[d.weld]
			local w = Instance.new("Weld")
			w.Name = d.name
			w.Part0 = parent
			w.Part1 = p
			w.C0 = parent.CFrame:Inverse() * p.CFrame
			w.Parent = parent
		end
	end
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.HipHeight = Enemies.JACKAL_FEET - root.Size.Y / 2
	hum.MaxHealth = Enemies.JACKAL.health
	hum.Health = Enemies.JACKAL.health
	hum.WalkSpeed = Enemies.JACKAL.speed
	hum.RequiresNeck = false
	hum.BreakJointsOnDeath = false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged
	hum.HealthDisplayDistance = 50
	hum.NameDisplayDistance = 0
	hum.Parent = model
	Instance.new("Animator").Parent = hum
	model.PrimaryPart = root
	return model
end

return JackalRig
