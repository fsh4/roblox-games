--!nonstrict
local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local PPS = game:GetService("ProximityPromptService")
local Pose = require(script.Parent.Pose)
local Clip = require(script.Parent.EscapeClip)
local Out = require(script.Parent.EventRunners)
local frames = Clip.Frames
local Shared = game:GetService("ReplicatedStorage").Shared
local Worlds = require(Shared.Worlds)
local Rebirth = require(Shared.Rebirth)
local Animals = require(Shared.Animals)
local Beast = require(script.Parent.Beast)
local Store = require(script.Parent.Store)
local pools = {
	{ "Chicken", "Pig", "Sheep", "Cow" },
	{ "Cat", "Dog", "Raccoon", "GoldenPoodle" },
	{ "Zebra", "Cheetah", "Giraffe", "Lion" },
	{ "RedPanda", "Crocodile", "Gorilla", "Tiger" },
	{ "Turtle", "Pufferfish", "ThresherShark", "Kraken" },
	{ "ArcticFox", "SnowLeopard", "PolarBear", "Yeti" },
	{ "Raptor", "Triceratops", "TRex", "Dragon" },
	{ "WindUpMouse", "RockingHorse", "RubberShark", "BalloonDog" },
	{ "SpaceCat", "RoboDog", "MoonWolf", "CometFox" },
	{ "Griffin", "JadeLion", "Kitsune", "Phoenix" },
	{ "PrismFox", "OpalPanther", "AmberRaptor", "StarStag" },
}
local function unlocked(profile)
	if not profile then
		return 1
	end
	local best = profile.Best or 0
	for i = #pools, 2, -1 do
		if best >= Worlds.List[i].From and not Rebirth.lock(i, profile.Rebirths or 0, best) then
			return i
		end
	end
	return 1
end
local function species(anchor, world)
	local index = tonumber(anchor.Name:match("%d+$")) or 1
	local cycle = anchor:GetAttribute("Generation") or 0
	local pool = pools[world]
	return pool[1 + (index - 1 + cycle) % #pool]
end
local Escape = {}
local me = Players.LocalPlayer
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local Y = Vector3.yAxis
local basis = CFrame.fromMatrix(Vector3.zero, -Vector3.zAxis, -Vector3.xAxis, Y)
local K = 1.48
local pets, visible = {}, {}
local shot
local nextThrow = 0
local function xyz(v)
	return V(v[1], v[2], v[3])
end
local function orient(v)
	return A(0, v[3], 0) * A(-v[2], 0, 0) * A(0, 0, -v[1])
end
local function part(parent, name, size, color)
	local o = Instance.new("Part")
	o.Name = name
	o.Size = size
	o.Anchored = true
	o.CanCollide = false
	o.CanTouch = false
	o.CanQuery = false
	o.Material = Enum.Material.SmoothPlastic
	o.Color = Color3.fromHex(color)
	o.Parent = parent
	return o
end
local function spawnPet(anchor, name)
	local model = Instance.new("Model")
	model.Name = "Escape_" .. name
	local t = { model = model, at = anchor.CFrame, phase = math.random() * 10 }
	t.name = name
	local animal = Beast.new(name, 1, model)
	local scale = math.min(2.85 / math.max(0.1, animal.High), 3.7 / math.max(0.1, animal.Long), 2.6 / math.max(0.1, animal.Wide))
	animal:resize(scale)
	animal.Stroll = true
	animal:face("Run")
	animal:fade(0, 1)
	t.animal = animal
	local base = part(model, "FlightEffects", V(0.1, 0.1, 0.1), "ffffff")
	base.Transparency = 1
	t.fx = base
	local brush = animal.Joints.Tail.Part:Clone()
	brush.Name = "HeldTail"
	brush.Transparency = 1
	brush.Parent = model
	t.brush = brush
	local function point(x, y)
		local a = Instance.new("Attachment")
		a.Position = V(x, y, 0)
		a.Parent = base
		return a
	end
	local trail = Instance.new("Trail")
	trail.Attachment0 = point(0, -0.55)
	trail.Attachment1 = point(0, 0.55)
	trail.Color = ColorSequence.new(Color3.fromRGB(255, 235, 93), Color3.fromRGB(255, 122, 44))
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.Lifetime = 0.23
	trail.FaceCamera = true
	trail.Enabled = false
	trail.Parent = base
	t.trail = trail
	local sparks = Instance.new("ParticleEmitter")
	sparks.Enabled = false
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Speed = NumberRange.new(8, 19)
	sparks.Lifetime = NumberRange.new(0.2, 0.52)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Color = trail.Color
	sparks.LightEmission = 1
	sparks.Parent = base
	t.sparks = sparks
	model.Parent = workspace
	return t
end
local function dispose(t)
	if t.animal then
		t.animal:hold(false)
		t.animal:free()
		t.animal.Folder.Parent = nil
	end
	t.model:Destroy()
end
local function draw(t, cf, tip, frame, move)
	local animal = t.animal
	local airborne = frame and math.clamp((frame - 28) / 20, 0, 1) or 0
	local center = math.min(1.6, animal.Base.Y)
	local low = cf.Position - Y * (1.25 + (center - 1.25) * airborne)
	local spot = C(low) * cf.Rotation * C(0, 0, -animal.Base.Z)
	local held = frame ~= nil and frame >= 22 and frame < 99
	animal:hold(held)
	animal:pose(spot, if frame then 11 else 8 * move, 0, math.max(0, low.Y), t.dt)
	t.fx.CFrame = animal.Core
	local brush = t.brush
	brush.Transparency = 1
	if held then
		local a = animal.Tail.Position
		local length = (a - tip).Magnitude
		if length > 0.02 then
			brush.Size = V(brush.Size.X, brush.Size.Y, length + 0.12)
			brush.CFrame = CFrame.lookAt((a + tip) / 2, a)
			brush.Transparency = 0
		end
	end
end
local function turn(dir)
	local axis = (-Y):Cross(dir)
	if axis.Magnitude < 0.0001 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(-dir.Y, -1, 1)))
end
local function pose(row)
	local yaw = A(0, row[1][3], 0)
	local upper = orient(row[1])
	local p = { Waist = yaw:Inverse() * upper, Neck = upper:Inverse() * orient(row[2]) }
	for n, side in { "Right", "Left" } do
		local i = 7 + (n - 1) * 4
		local function segment(base, index)
			return turn(base:VectorToObjectSpace(basis:VectorToWorldSpace(xyz(row[index])).Unit))
		end
		local arm = segment(upper, i)
		local leg = segment(yaw, i + 2)
		p[side .. "Shoulder"] = arm
		p[side .. "Elbow"] = segment(upper * arm, i + 1)
		p[side .. "Hip"] = leg
		p[side .. "Knee"] = segment(yaw * leg, i + 3)
		p[side .. "Ankle"] = (leg * p[side .. "Knee"]):Inverse()
	end
	p.Root = yaw
	return p
end
local baked = {}
local function clamp(v)
	return math.clamp(v, 0, 1)
end
local function clear(t)
	if t.joints then
		Pose.apply(t.joints, {})
		t.joints = nil
		t.char = nil
	end
end
local function animate(t, o, start, now)
	local f = math.clamp(1 + (now - start) * 30, 1, 165)
	local i = math.min(164, math.floor(f))
	local a, b, k = frames[i], frames[i + 1], f - i
	local function vec(idx)
		return xyz(a[idx]):Lerp(xyz(b[idx]), k)
	end
	local function rot(idx)
		return orient(a[idx]):Lerp(orient(b[idx]), k)
	end
	local origin = o:GetAttribute("Origin")
	local uid = o:GetAttribute("Thrower")
	if not origin or not uid then
		return
	end
	local user = Players:GetPlayerByUserId(uid)
	local char = user and user.Character
	local base = C(origin.X, 0.02, origin.Z) * origin.Rotation
	local rel = base:PointToObjectSpace(o.CFrame.Position)
	local facing = A(0, math.atan2(-rel.X, -rel.Z) * (1 - clamp((f - 24) / 65)), 0)
	local grab = clamp((f - 2) / 24)
	local power = clamp((f - 1) / 13) * clamp((125 - f) / 19)
	local grip = base * V(0, 1.9, -2)
	if char and power > 0 and user:GetAttribute("PetThrow") then
		if char ~= t.char then
			clear(t)
			t.char = char
			t.joints = Pose.joints(char)
			t.rig = Pose.own(t.joints)
		end
		local p = {}
		baked[i] = baked[i] or pose(a)
		baked[i + 1] = baked[i + 1] or pose(b)
		for name, value in baked[i] do
			local joint = value:Lerp(baked[i + 1][name], k)
			if name == "Root" then
				joint = facing * joint
			end
			p[name] = CFrame.identity:Lerp(joint, power)
		end
		p.Root = C(0, (-Pose.sole(p, t.rig) - origin.Y + 0.05) * power, 0) * p.Root
		Pose.apply(t.joints, p)
		grip = origin * Pose.grip(p, t.rig)
	elseif t.joints then
		clear(t)
	end
	local at = base * facing * C(basis:VectorToWorldSpace(vec(6)) * K) * rot(3)
	if f < 28 then
		at = t.at:Lerp(at, grab)
	elseif f >= 95 then
		local u = (f - 95) / 70
		local lane = (tonumber(o.Name:match("%d+$")) or 3) % 7 * 2 - 6
		local target = Out.road():point(96, lane, 1.25)
		local from = base * V(3.46 * K, 2.7 * K, 0)
		local pos = from:Lerp(target, u) + Y * (4 * u * (1 - u) * math.max(39, origin.Z * 0.37))
		local align = clamp((f - 149) / 16)
		at = C(pos) * (base.Rotation * rot(3)):Lerp(Out.road():frame(96, lane).Rotation, align)
		t.landing = target
		t.touch = start + 164 / 30
		t.launch = from
		t.peak = math.max(39, origin.Z * 0.37)
		t.final = at
	end
	local free = at * V(0, 0.38 * K, 2.1 * K)
	local tip = free:Lerp(grip, grab * clamp((101 - f) / 6))
	t.trail.Enabled = f > 48 and f < 161
	if f >= 95 and not t.burst then
		t.burst = true
		t.sparks:Emit(32)
	end
	if uid == me.UserId then
		nextThrow = start + 9.1
		shot = { anchor = o, origin = base, point = at.Position, frame = f, start = start }
	end
	draw(t, at, tip, f, 1)
end
local function depart(t)
	clear(t)
	if not t.landing then
		dispose(t)
		return
	end
	local at = t.landing
	local remaining = math.max(0, t.touch - workspace:GetServerTimeNow())
	local start = workspace:GetServerTimeNow()
	local origin = t.final
	local lane = at.X - Out.road():point(96, 0).X
	local speed = 76
	Out.add(t.model, at + V(0, 0, speed * remaining), start, speed, lane, function(cf, dt, age, velocity)
		t.dt = dt
		local run = age - remaining
		if run < 0 then
			local u = 1 + run * 30 / 70
			local pos = t.launch:Lerp(at, u) + Y * (4 * u * (1 - u) * t.peak)
			local spin = origin.Rotation:Lerp(CFrame.identity, clamp(age / remaining))
			local fly = C(pos) * spin
			draw(t, fly, fly * V(0, 0.35, 3.05), 150, 1)
			return
		end
		t.trail.Enabled = false
		local w = run * 22
		local step = cf * C(0, 1.25 + 0.15 * math.abs(math.sin(w)) - 0.16 * math.sin(math.pi * clamp(run / 0.22)), 0)
		draw(t, step, step * V(0.34 * math.sin(w * 0.7), 0.65, 2.7), nil, 1)
	end, function()
		dispose(t)
	end)
end
local function step(dt)
	local folder = workspace:FindFirstChild("PetEscape")
	for o, t in pets do
		if not folder or o.Parent ~= folder then
			depart(t)
			pets[o] = nil
		end
	end
	if not folder then
		return
	end
	local now = workspace:GetServerTimeNow()
	local world = unlocked(Store.Profile)
	for _, o in folder:GetChildren() do
		if not o:IsA("BasePart") then
			continue
		end
		local t = pets[o]
		local start = o:GetAttribute("Start")
		local name = species(o, world)
		if t and not start and (t.play or t.name ~= name) then
			depart(t)
			t = nil
		end
		if not t then
			t = spawnPet(o, name)
			pets[o] = t
		end
		t.dt = dt
		local prompt = o:FindFirstChild("PetEscapeThrow")
		if prompt then
			local title = Animals.ByName[t.name].Show
			if prompt.ObjectText ~= title then
				prompt.ObjectText = title
			end
			local enabled = not start and now >= nextThrow and not me:GetAttribute("Running")
			if enabled ~= prompt.Enabled then
				prompt.Enabled = enabled
			end
		end
		if start then
			t.play = true
			animate(t, o, start, now)
		else
			local move = math.min(1, (o.CFrame.Position - t.at.Position).Magnitude * 2)
			t.at = t.at:Lerp(o.CFrame, 1 - math.exp(-dt * 17))
			t.phase += dt * (4 + move * 10)
			local w = t.phase
			local cf = t.at * C(0, 0.16 * math.abs(math.sin(w)) * move, 0)
			draw(t, cf, cf * V(0.4 * math.sin(w * 0.7), 0.76, 2.7), nil, move)
		end
	end
end
function Escape.near()
	for o in visible do
		if o.Parent and o.Enabled then
			return true
		end
		visible[o] = nil
	end
	return false
end
function Escape.start()
	PPS.PromptShown:Connect(function(o)
		if o.Name == "PetEscapeThrow" then
			visible[o] = true
		end
	end)
	PPS.PromptHidden:Connect(function(o)
		visible[o] = nil
	end)
	RS.PreSimulation:Connect(step)
	RS:BindToRenderStep("PetEscapeShot", Enum.RenderPriority.Camera.Value + 3, function()
		local cam = workspace.CurrentCamera
		local s = shot
		if not s or not cam or cam.CameraType ~= Enum.CameraType.Custom then
			return
		end
		if not s.anchor.Parent or s.anchor:GetAttribute("Start") ~= s.start or me:GetAttribute("Running") or not me.Character then
			shot = nil
			return
		end
		local f = s.frame
		local weight = clamp((f - 1) / 18) * clamp((158 - f) / 22)
		if weight <= 0 then
			return
		end
		local pivot = s.origin.Position + Y * 2.7
		local follow = clamp((f - 94) / 13)
		local aim = pivot:Lerp(s.point, 0.23 + 0.77 * follow)
		local eye = s.origin * V(12, 6, 6)
		eye = eye:Lerp(s.point + s.origin:VectorToWorldSpace(V(7, 4, 13)), follow)
		local view = CFrame.lookAt(eye, aim)
		cam.CFrame = cam.CFrame:Lerp(view, weight * weight * (3 - 2 * weight))
	end)
end
return Escape
