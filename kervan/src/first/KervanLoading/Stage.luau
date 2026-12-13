-- Loading screen 3D scene, built far above the map on this client only: one of the game's camels walking on
-- the spot with your own avatar ahead of it holding the lead rope, while the sand, stones, grass, dunes and
-- palms slide past (parallax). Step(dt) animates it and returns the camera CFrame.
local Workspace = game:GetService("Workspace")

local Stage = {}
Stage.__index = Stage

Stage.ORIGIN = CFrame.new(0, 1200, 9000)
Stage.SPEED = 7.5 -- studs/s, the camel's walk pace
Stage.FOV = 42

local SAND = Color3.fromRGB(226, 190, 134)
local SAND_LIGHT = Color3.fromRGB(240, 212, 160)
local DUNE_NEAR = Color3.fromRGB(216, 174, 118)
local DUNE_FAR = Color3.fromRGB(201, 160, 112)
local STONE = Color3.fromRGB(178, 132, 94)
local GRASS = Color3.fromRGB(110, 150, 58)
local LEAF = Color3.fromRGB(86, 132, 50)
local LEAF_DARK = Color3.fromRGB(62, 100, 40)
local TRUNK = Color3.fromRGB(134, 88, 56)
local TRUNK_DARK = Color3.fromRGB(110, 70, 44)
local ROPE = Color3.fromRGB(150, 104, 60)

local CAMEL_X = -2.4
local AVATAR_X = 7.4
local AVATAR_Z = 2.0
local FACE_X = CFrame.Angles(0, -math.pi / 2, 0) -- -Z (model front) turned to +X

local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = true
	p.Material = Enum.Material.Plastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	p.Parent = parent
	return p
end

function Stage:_layer(speed, lo, hi)
	local l = { parts = {}, cfs = {}, base = {}, speed = speed, lo = lo, wrap = hi - lo, x = 0 }
	table.insert(self.layers, l)
	return l
end

function Stage:_put(l, p, cf)
	table.insert(l.parts, p)
	table.insert(l.base, cf)
	table.insert(l.cfs, self.origin * cf)
	p.CFrame = self.origin * cf
end

function Stage:_buildWorld()
	local rng = Random.new(7)
	local f = self.folder
	-- ground tiles (studded, like the lobby floor) with a lighter track, stones and grass
	local ground = self:_layer(Stage.SPEED, -160, 80)
	for i = -4, 1 do
		local x = i * 40 + 20
		self:_put(ground, part({ Size = Vector3.new(40.05, 1, 120), Color = SAND, TopSurface = Enum.SurfaceType.Studs }, f), CFrame.new(x, -0.5, -30))
		self:_put(ground, part({ Size = Vector3.new(40.05, 0.1, 6), Color = SAND_LIGHT, CastShadow = false }, f), CFrame.new(x, 0.05, 0.6))
		for _ = 1, 6 do
			local s = rng:NextNumber(0.5, 1.5)
			local z = if rng:NextNumber() < 0.6 then rng:NextNumber(-34, -5) else rng:NextNumber(5.5, 14)
			local stone = part({ Size = Vector3.new(s * 1.5, s * 0.7, s), Color = STONE }, f)
			self:_put(ground, stone, CFrame.new(x + rng:NextNumber(-19, 19), s * 0.25, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0))
		end
		for _ = 1, 5 do
			local z = if rng:NextNumber() < 0.6 then rng:NextNumber(-30, -5) else rng:NextNumber(5.5, 13)
			local gx = x + rng:NextNumber(-19, 19)
			for k = 0, 2 do
				local h = rng:NextNumber(0.8, 1.5)
				local blade = part({ Size = Vector3.new(0.3, h, 0.3), Color = GRASS, CastShadow = false }, f)
				self:_put(ground, blade, CFrame.new(gx + (k - 1) * 0.3, h / 2 - 0.1, z) * CFrame.Angles(0, 0, math.rad((k - 1) * 28)))
			end
		end
	end
	-- dunes: two rows behind, each slower than the ground (parallax)
	for row, d in { { z = -50, speed = Stage.SPEED * 0.45, col = DUNE_NEAR, r = 24 }, { z = -80, speed = Stage.SPEED * 0.2, col = DUNE_FAR, r = 34 } } do
		local l = self:_layer(d.speed, -200, 120)
		for i = -5, 2 do
			local dia = d.r * rng:NextNumber(1.5, 2.2)
			local dune = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(16, dia, dia), Color = d.col, CastShadow = false }, f)
			self:_put(l, dune, CFrame.new(i * 40 + 20 + rng:NextNumber(-8, 8), -dia * 0.36, d.z) * CFrame.Angles(0, math.rad(90), 0))
		end
		if row == 1 then
			for _, px in { -150, -70, 30 } do
				local y = 0
				for k = 0, 6 do
					local seg = part({ Size = Vector3.new(1.1, 1.6, 1.1), Color = if k % 2 == 0 then TRUNK else TRUNK_DARK }, f)
					self:_put(l, seg, CFrame.new(px + k * 0.2, y + 0.8, -38) * CFrame.Angles(0, 0, math.rad(-5)))
					y += 1.5
				end
				for a = 0, 5 do
					local leaf = part({ Size = Vector3.new(4.4, 0.35, 1.2), Color = if a % 2 == 0 then LEAF else LEAF_DARK }, f)
					self:_put(l, leaf, CFrame.new(px + 1.4, y + 0.4, -38) * CFrame.Angles(0, a * math.pi / 3, 0) * CFrame.new(2, 0, 0) * CFrame.Angles(0, 0, math.rad(-24)))
				end
			end
		end
	end
end

function Stage:_buildCamel(Shared)
	local Camel = require(Shared.Creatures.Camel)
	local RigAnimator = require(Shared.Creatures.RigAnimator)
	local Config = require(Shared.Config)
	local look = Camel.visual("Ride")
	look.Model.Name = "LoadingCamel"
	look.Model.Parent = self.folder
	local anim = RigAnimator.new(Camel.CLIPS)
	anim:Play("Walk", true)
	anim.Rate = Stage.SPEED / Camel.STRIDE.Walk
	-- rope end on the nose ring, X pointing down so the Beam sags
	look.Ring.CFrame = CFrame.new(look.Ring.Position) * CFrame.Angles(0, 0, -math.pi / 2)
	self.camel = { look = look, anim = anim, cf = self.origin * CFrame.new(CAMEL_X, Config.CAMEL.COLLIDER.Y / 2, 0) * FACE_X }
	look:Update(self.camel.cf, anim:Step(0))
end

function Stage.new(Shared, parent)
	local self = setmetatable({}, Stage)
	self.origin = Stage.ORIGIN
	self.layers = {}
	self.t = 0
	self.folder = Instance.new("Folder")
	self.folder.Name = "KervanLoadingStage"
	self:_buildWorld()
	if Shared then
		local ok, err = pcall(self._buildCamel, self, Shared)
		if not ok then
			warn("[Loading] camel: " .. tostring(err))
		end
	end
	self.folder.Parent = parent or Workspace
	return self
end

-- a copy of a character model, walking ahead of the camel with the lead in its right hand
function Stage:AddAvatar(char)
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
		if d:IsA("BaseScript") or d:IsA("Sound") or d:IsA("ForceField") or d:IsA("BillboardGui") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
			d.Anchored = false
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
	hum.PlatformStand = true
	root.Anchored = true
	local r15 = hum.RigType == Enum.HumanoidRigType.R15
	local hip = if r15 then hum.HipHeight + root.Size.Y / 2 else 3
	copy.Name = "LoadingAvatar"
	copy:PivotTo(self.origin * CFrame.new(AVATAR_X, hip, AVATAR_Z) * FACE_X)
	copy.Parent = self.folder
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
	local hand = copy:FindFirstChild(if r15 then "RightHand" else "Right Arm")
	if hand and self.camel then
		local grip = Instance.new("Attachment")
		grip.Name = "LeadGrip"
		grip.Position = if r15 then Vector3.new(0, -0.15, 0) else Vector3.new(0, -0.95, 0)
		grip.Parent = hand
		grip.WorldCFrame = CFrame.new(grip.WorldPosition) * CFrame.Angles(0, 0, -math.pi / 2)
		local beam = Instance.new("Beam")
		beam.Name = "Lead"
		beam.Attachment0 = grip
		beam.Attachment1 = self.camel.look.Ring
		beam.Color = ColorSequence.new(ROPE)
		beam.Width0, beam.Width1 = 0.16, 0.16
		beam.Segments = 14
		beam.CurveSize0, beam.CurveSize1 = 1.3, -1.3
		beam.FaceCamera = true
		beam.LightInfluence = 1
		beam.Parent = grip
	end
	self.avatar = copy
	return true
end

function Stage:CameraCFrame()
	local t = self.t
	local sway = Vector3.new(math.sin(t * 0.35) * 1.1, math.sin(t * 0.5) * 0.25, 0)
	return self.origin * CFrame.lookAt(Vector3.new(1.6, 5.8, 26) + sway, Vector3.new(1.6, 4.8, 0))
end

function Stage:Step(dt)
	self.t += dt
	for _, l in self.layers do
		l.x -= l.speed * dt
		for i, p in l.parts do
			local b = l.base[i]
			local x = (b.X + l.x - l.lo) % l.wrap + l.lo
			l.cfs[i] = self.origin * (CFrame.new(x - b.X, 0, 0) * b)
		end
		Workspace:BulkMoveTo(l.parts, l.cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	if self.camel then
		self.camel.look:Update(self.camel.cf, self.camel.anim:Step(dt))
	end
	return self:CameraCFrame()
end

function Stage:Destroy()
	if self.walk then
		self.walk:Stop(0)
	end
	self.folder:Destroy()
end

return Stage
