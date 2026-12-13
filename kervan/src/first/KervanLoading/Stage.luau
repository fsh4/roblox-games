-- Loading screen 3D bit, inside the small ViewportFrame window: one of the game's camels walking on the spot
-- with a traveller ahead holding its lead rope while stones and grass tufts slide past their feet. The
-- traveller is your own avatar once your character has loaded; until then a little robed figure stands in.
-- ViewportFrames draw no Beams, so the rope is a chain of thin parts hung on a sagging curve.
local Stage = {}
Stage.__index = Stage

Stage.SPEED = 7 -- studs/s, the camel's walk pace

local STONE = Color3.fromRGB(176, 128, 88)
local STONE_L = Color3.fromRGB(198, 152, 108)
local GRASS = Color3.fromRGB(112, 150, 58)
local ROPE = Color3.fromRGB(140, 94, 52)

local CAMEL_X = -3.2
local WALKER_X = 6.6
local WALKER_Z = 1.6
local FACE_X = CFrame.Angles(0, -math.pi / 2, 0) -- model front (-Z) turned to +X
local SEGS = 10

local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	p.Parent = parent
	return p
end

function Stage.new(viewport, view, Shared)
	local self = setmetatable({}, Stage)
	self.t = 0
	self.world = Instance.new("WorldModel")
	self.world.Parent = viewport
	local cam = Instance.new("Camera")
	cam.FieldOfView = view.fov
	cam.CFrame = CFrame.lookAt(Vector3.new(table.unpack(view.eye)), Vector3.new(table.unpack(view.target)))
	cam.Parent = viewport
	viewport.CurrentCamera = cam
	self.cam = cam
	self:_props()
	if Shared then
		local ok, err = pcall(self._camel, self, Shared)
		if not ok then
			warn("[Loading] camel: " .. tostring(err))
		end
	end
	self:_stand()
	self.rope = {}
	for i = 1, SEGS do
		self.rope[i] = part({ Size = Vector3.new(0.16, 0.16, 1), Color = ROPE, Material = Enum.Material.Fabric }, self.world)
	end
	return self
end

-- stones and grass in front of the path, wrapping around
function Stage:_props()
	local rng = Random.new(11)
	self.props = {}
	for i = 0, 13 do
		local x = -16 + i * 2.6 + rng:NextNumber(-0.8, 0.8)
		local z = rng:NextNumber(0.6, 5)
		local p
		if i % 3 == 0 then
			local h = rng:NextNumber(0.7, 1.2)
			p = part({ Size = Vector3.new(0.22, h, 0.22), Color = GRASS }, self.world)
			local p2 = part({ Size = Vector3.new(0.22, h * 0.8, 0.22), Color = GRASS }, self.world)
			table.insert(self.props, { p = p2, x = x + 0.2, cf = CFrame.new(0, h * 0.4 - 0.1, z) * CFrame.Angles(0, 0, -0.45) })
			table.insert(self.props, { p = p, x = x, cf = CFrame.new(0, h / 2 - 0.1, z) * CFrame.Angles(0, 0, 0.3) })
		else
			local s = rng:NextNumber(0.35, 0.9)
			p = part({ Size = Vector3.new(s * 1.6, s * 0.6, s), Color = if i % 2 == 0 then STONE else STONE_L }, self.world)
			table.insert(self.props, { p = p, x = x, cf = CFrame.new(0, s * 0.2, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0) })
		end
	end
end

function Stage:_camel(Shared)
	local Camel = require(Shared.Creatures.Camel)
	local RigAnimator = require(Shared.Creatures.RigAnimator)
	local Config = require(Shared.Config)
	local look = Camel.visual("Ride")
	look.Direct = true -- WorldModel parts are moved one by one
	look.Model.Name = "LoadingCamel"
	look.Model.Parent = self.world
	local anim = RigAnimator.new(Camel.CLIPS)
	anim:Play("Walk", true)
	anim.Rate = Stage.SPEED / Camel.STRIDE.Walk
	self.camel = { look = look, anim = anim, cf = CFrame.new(CAMEL_X, Config.CAMEL.COLLIDER.Y / 2, 0) * FACE_X }
	look:Update(self.camel.cf, anim:Step(0))
end

-- the stand-in traveller: robe, sash, head, turban; arms and legs swing in Step
function Stage:_stand()
	local m = Instance.new("Model")
	m.Name = "StandIn"
	local skin = Color3.fromRGB(198, 142, 100)
	local robe = Color3.fromRGB(70, 104, 132)
	local function limb(size, color)
		return part({ Size = size, Color = color }, m)
	end
	local s = {
		body = limb(Vector3.new(1.7, 2, 1), robe),
		skirt = limb(Vector3.new(1.9, 0.9, 1.15), robe),
		sash = limb(Vector3.new(1.75, 0.35, 1.05), Color3.fromRGB(176, 58, 42)),
		head = limb(Vector3.new(1.1, 1.1, 1.1), skin),
		turban = limb(Vector3.new(1.3, 0.6, 1.3), Color3.fromRGB(240, 226, 196)),
		lArm = limb(Vector3.new(0.6, 1.9, 0.6), robe),
		rArm = limb(Vector3.new(0.6, 1.9, 0.6), robe),
		lLeg = limb(Vector3.new(0.7, 1.9, 0.7), Color3.fromRGB(96, 70, 48)),
		rLeg = limb(Vector3.new(0.7, 1.9, 0.7), Color3.fromRGB(96, 70, 48)),
	}
	m.Parent = self.world
	self.stand = { model = m, p = s }
end

local function hang(a, b, t, sag)
	local p = a:Lerp(b, t)
	return p - Vector3.new(0, sag * 4 * t * (1 - t), 0)
end

function Stage:_poseStand(t)
	local s = self.stand.p
	local base = CFrame.new(WALKER_X, 0, WALKER_Z) * FACE_X
	local w = math.sin(t * 2 * math.pi * 1.6) * 0.6
	local bob = math.abs(math.cos(t * 2 * math.pi * 1.6)) * 0.12
	local hip = base * CFrame.new(0, 1.9 + bob, 0)
	s.lLeg.CFrame = hip * CFrame.new(-0.4, 0, 0) * CFrame.Angles(w, 0, 0) * CFrame.new(0, -0.95, 0)
	s.rLeg.CFrame = hip * CFrame.new(0.4, 0, 0) * CFrame.Angles(-w, 0, 0) * CFrame.new(0, -0.95, 0)
	s.skirt.CFrame = hip * CFrame.new(0, 0.2, 0)
	s.body.CFrame = hip * CFrame.new(0, 1.4, 0)
	s.sash.CFrame = hip * CFrame.new(0, 0.75, 0)
	s.head.CFrame = hip * CFrame.new(0, 3, 0)
	s.turban.CFrame = hip * CFrame.new(0, 3.55, 0)
	local sh = hip * CFrame.new(0, 2.3, 0)
	s.lArm.CFrame = sh * CFrame.new(-1.15, 0, 0) * CFrame.Angles(-w * 0.8, 0, 0) * CFrame.new(0, -0.85, 0)
	-- right arm reaches back a little: it holds the rope
	s.rArm.CFrame = sh * CFrame.new(1.15, 0, 0) * CFrame.Angles(-0.45 + w * 0.15, 0, 0) * CFrame.new(0, -0.85, 0)
	return (s.rArm.CFrame * CFrame.new(0, -0.95, 0)).Position
end

-- swap the stand-in for a copy of your character (scripts stripped, walking on the spot)
function Stage:SetAvatar(char)
	if self.avatar or not char then
		return false
	end
	local was = char.Archivable
	char.Archivable = true
	local ok, copy = pcall(char.Clone, char)
	char.Archivable = was
	if not ok or not copy then
		return false
	end
	for _, d in copy:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Sound") or d:IsA("ForceField") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
			d.Anchored = false
			d.LocalTransparencyModifier = 0
		end
	end
	local hum = copy:FindFirstChildOfClass("Humanoid")
	local root = copy:FindFirstChild("HumanoidRootPart")
	if not hum or not root then
		copy:Destroy()
		return false
	end
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	root.Anchored = true
	root.Transparency = 1
	local r15 = hum.RigType == Enum.HumanoidRigType.R15
	local hip = if r15 then hum.HipHeight + root.Size.Y / 2 else 3
	copy.Name = "LoadingAvatar"
	copy:PivotTo(CFrame.new(WALKER_X, hip, WALKER_Z) * FACE_X)
	copy.Parent = self.world
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = hum
	end
	local walk = Instance.new("Animation")
	walk.AnimationId = if r15 then "rbxassetid://507777826" else "rbxassetid://180426354"
	local ok2, track = pcall(animator.LoadAnimation, animator, walk)
	if ok2 and track then
		track.Looped = true
		track.Priority = Enum.AnimationPriority.Movement
		track:Play(0.2)
		track:AdjustSpeed(Stage.SPEED / 12)
		self.walk = track
	end
	self.hand = copy:FindFirstChild(if r15 then "RightHand" else "Right Arm")
	self.r15 = r15
	self.avatar = copy
	self.stand.model.Parent = nil
	return true
end

function Stage:Step(dt)
	self.t += dt
	local t = self.t
	for _, e in self.props do
		local x = (e.x - Stage.SPEED * t + 16) % 36 - 16
		e.p.CFrame = CFrame.new(x, 0, 0) * e.cf
	end
	if self.camel then
		self.camel.look:Update(self.camel.cf, self.camel.anim:Step(dt))
	end
	local hand
	if self.avatar and self.avatar.Parent and self.hand then
		hand = (self.hand.CFrame * CFrame.new(0, if self.r15 then -0.2 else -0.9, 0)).Position
	else
		hand = self:_poseStand(t)
	end
	-- the rope: from the hand back to the nose ring, sagging between
	local ring = self.camel and self.camel.look.Ring.WorldPosition
	if ring and hand then
		local sag = 0.9 + 0.12 * math.sin(t * 6)
		local prev = hand
		for i = 1, SEGS do
			local p = hang(hand, ring, i / SEGS, sag)
			local seg = self.rope[i]
			local len = (p - prev).Magnitude
			seg.Size = Vector3.new(0.16, 0.16, len + 0.05)
			seg.CFrame = CFrame.lookAt((prev + p) / 2, p)
			prev = p
		end
	end
end

function Stage:Destroy()
	if self.walk then
		self.walk:Stop(0)
	end
	self.world:Destroy()
	self.cam:Destroy()
end

return Stage
