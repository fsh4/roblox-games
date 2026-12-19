-- a friend caught by the whip: a cartoon take on every client (squash, a pain-powered leap with both hands on the
-- rear and the legs pedalling, then a hands-on-hips glare at whoever cracked it), the yelp and a pop of stars;
-- the leap itself and the turn to face the whipper are done by the victim's own client, which owns the character
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Cargo = require(Shared.Cargo)
local SoundController = require(script.Parent.SoundController)

local YelpController = {}

local JOINTS = {
	Root = "RootJoint",
	Waist = "",
	Neck = "Neck",
	RightShoulder = "Right Shoulder",
	LeftShoulder = "Left Shoulder",
	RightElbow = "",
	LeftElbow = "",
	RightHip = "Right Hip",
	LeftHip = "Left Hip",
	RightKnee = "",
	LeftKnee = "",
}
local SQUASH = 0.09
local LAND = 0.72
local GLARE = 0.95
local LEAP = 46
local PUSH = 9
local STAR = "rbxasset://textures/particles/sparkles_main.dds"
local GOLD = Color3.fromRGB(255, 214, 92)
local RAD = math.rad

local me = Players.LocalPlayer
local active = setmetatable({}, { __mode = "k" }) -- character -> { at, whipper, joints }
local turning: { root: BasePart, hum: Humanoid, whipper: Player, untilAt: number, auto: boolean }? = nil

local function findJoints(ch: Model)
	local out = {}
	for _, d in ch:GetDescendants() do
		if d:IsA("Motor6D") or d:IsA("AnimationConstraint") then
			for name, r6 in JOINTS do
				if d.Name == name or (r6 ~= "" and d.Name == r6) then
					out[name] = out[name] or d
				end
			end
		end
	end
	return out
end

local function smooth(a: number, b: number, t: number): number
	local k = math.clamp((t - a) / (b - a), 0, 1)
	return k * k * (3 - 2 * k)
end

local function rot(x: number, y: number, z: number): CFrame
	return CFrame.Angles(RAD(x), RAD(y), RAD(z))
end

-- the take as joint offsets at time t: squash in, stretch up through the leap, land, then the glare
local function pose(t: number, yaw: number, r6: boolean): { [string]: CFrame }
	local squash = smooth(0, SQUASH, t) * (1 - smooth(SQUASH, SQUASH + 0.08, t))
	local air = smooth(SQUASH, SQUASH + 0.07, t) * (1 - smooth(LAND - 0.08, LAND, t))
	local land = smooth(LAND - 0.05, LAND, t) * (1 - smooth(LAND + 0.05, GLARE, t))
	local glare = smooth(LAND + 0.05, GLARE + 0.1, t) * (1 - smooth(Cargo.YELP.time - 0.3, Cargo.YELP.time, t))
	local kick = math.sin((t - SQUASH) * 34)
	local shake = math.sin(t * 60) * (1 - smooth(GLARE, GLARE + 0.35, t))
	local s = if r6 then -1 else 1
	local out = {}
	out.Root = CFrame.new(0, -0.55 * squash + 0.35 * air - 0.3 * land, 0) * rot(-14 * squash + 12 * air - 8 * land, 0, 0)
	out.Waist = rot(-12 * squash + 26 * air - 10 * land - 8 * glare, 0, 0)
	out.Neck = rot((-10 * squash + 34 * air - 12 * glare) * s, yaw * (air * 0.4 + glare + land), 6 * shake * air)
	out.RightShoulder = rot(-70 * squash - 48 * air - 12 * glare, 0, 30 * air + 42 * glare + 20 * squash)
	out.LeftShoulder = rot(-70 * squash - 48 * air - 12 * glare, 0, -30 * air - 42 * glare - 20 * squash)
	out.RightElbow = rot(40 * squash + 72 * air + 100 * glare, 0, 0)
	out.LeftElbow = rot(40 * squash + 72 * air + 100 * glare, 0, 0)
	out.RightHip = rot(-20 * squash + 34 * kick * air + 30 * air + 10 * land, 0, 0)
	out.LeftHip = rot(-20 * squash - 34 * kick * air + 30 * air + 10 * land, 0, 0)
	out.RightKnee = rot(-30 * squash - 50 * air - 20 * land, 0, 0)
	out.LeftKnee = rot(-30 * squash - 50 * air - 20 * land, 0, 0)
	return out
end

local function yawTo(root: BasePart, whipper: Player): number
	local wr = whipper.Character and whipper.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not wr then
		return 0
	end
	local d = root.CFrame:PointToObjectSpace(wr.Position)
	return math.clamp(math.deg(math.atan2(-d.X, -d.Z)), -75, 75)
end

local function pop(head: BasePart)
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromScale(0, 0)
	g.StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0)
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.MaxDistance = 90
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = "!!"
	l.TextColor3 = Color3.fromRGB(255, 232, 120)
	l.Rotation = -8
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = Color3.fromRGB(70, 34, 14)
	st.Parent = l
	l.Parent = g
	g.Adornee = head
	g.Parent = head
	TweenService:Create(g, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(64, 56) }):Play()
	task.delay(0.75, function()
		TweenService:Create(l, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
		TweenService:Create(st, TweenInfo.new(0.25), { Transparency = 1 }):Play()
	end)
	task.delay(1.05, function()
		g:Destroy()
	end)
end

local function stars(at: Vector3)
	local a = Instance.new("Attachment")
	a.WorldPosition = at
	a.Parent = Workspace.Terrain
	local e = Instance.new("ParticleEmitter")
	e.Texture = STAR
	e.Color = ColorSequence.new(GOLD)
	e.LightEmission = 0.7
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.35, 0.55)
	e.Speed = NumberRange.new(8, 14)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 6
	e.Rate = 0
	e.Parent = a
	e:Emit(14)
	task.delay(0.8, function()
		a:Destroy()
	end)
end

-- the victim's own client: the leap off the ground and the turn to face whoever cracked the whip
local function leap(ch: Model, whipper: Player)
	local hum = ch:FindFirstChildOfClass("Humanoid")
	local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not root or hum.SeatPart or hum.Sit then
		return
	end
	local away = Vector3.zero
	local wr = whipper.Character and whipper.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if wr then
		local d = root.Position - wr.Position
		d = Vector3.new(d.X, 0, d.Z)
		if d.Magnitude > 1e-3 then
			away = d.Unit
		end
	end
	task.delay(SQUASH, function()
		if hum.Health <= 0 or hum.SeatPart then
			return
		end
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z) + Vector3.new(0, LEAP, 0) + away * PUSH
	end)
	if turning then
		turning.hum.AutoRotate = turning.auto
	end
	turning = { root = root, hum = hum, whipper = whipper, untilAt = os.clock() + Cargo.YELP.time - 0.2, auto = hum.AutoRotate }
	hum.AutoRotate = false
end

local function turn(dt: number)
	local tr = turning
	if not tr then
		return
	end
	local wr = tr.whipper.Character and tr.whipper.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if os.clock() > tr.untilAt or not tr.root.Parent or not wr or tr.hum.SeatPart then
		tr.hum.AutoRotate = tr.auto
		turning = nil
		return
	end
	local d = wr.Position - tr.root.Position
	d = Vector3.new(d.X, 0, d.Z)
	if d.Magnitude < 1e-3 then
		return
	end
	local p = tr.root.Position
	local goal = CFrame.lookAt(p, p + d)
	tr.root.CFrame = tr.root.CFrame:Lerp(goal, math.min(1, dt * 9))
end

local function step()
	local now = os.clock()
	for ch, a in active do
		local t = now - a.at
		local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = ch:FindFirstChildOfClass("Humanoid")
		if t > Cargo.YELP.time or not root or not ch.Parent or not hum or hum.Health <= 0 then
			active[ch] = nil
			continue
		end
		if not a.joints.Neck or not a.joints.Neck.Parent then
			a.joints = findJoints(ch)
		end
		local offs = pose(t, yawTo(root, a.whipper), hum.RigType == Enum.HumanoidRigType.R6)
		for name, j in a.joints do
			local o = offs[name]
			if o then
				j.Transform = o * j.Transform
			end
		end
	end
end

function YelpController.yelp(victim: Player, whipper: Player)
	local ch = victim.Character
	local head = ch and ch:FindFirstChild("Head") :: BasePart?
	if not ch or not head then
		return
	end
	active[ch] = { at = os.clock(), whipper = whipper, joints = findJoints(ch) }
	SoundController.playAt(head, "yelp", 0.9, 90, 1.05)
	pop(head)
	local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		stars(root.Position - root.CFrame.LookVector * 0.7 - Vector3.new(0, 0.6, 0))
	end
	if victim == me then
		leap(ch, whipper)
	end
end

function YelpController.start()
	local remotes = Net.client()
	remotes.Cargo.OnClientEvent:Connect(function(kind: string, who: any, by: any)
		if kind == "yelp" and typeof(who) == "Instance" and who:IsA("Player") and typeof(by) == "Instance" and by:IsA("Player") then
			YelpController.yelp(who, by)
		end
	end)
	RunService.PreSimulation:Connect(step)
	RunService.PreRender:Connect(turn)
end

return YelpController
