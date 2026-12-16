-- Yusuf's showroom for the CAMELS and CLASSES tabs. The screen fades to black, the camera locks onto a small
-- stage built far above the lobby (ShowroomStage), and a copy of Yusuf presents the chosen thing on a turning
-- brass table: a breed of camel in its colours with the player's gear, or the player's own avatar dressed as
-- the class. Everything here is local to this player; the stage is only in the world while it is shown.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Stage = require(Shared.ShowroomStage)
local Props = require(Shared.ShowroomProps)
local Outfit = require(Shared.Outfit)
local ClassLook = require(Shared.ClassLook)
local Progress = require(Shared.Progress)
local Camel = require(Shared.Creatures.Camel)
local RigAnimator = require(Shared.Creatures.RigAnimator)
local MerchantFace = require(script.Parent.MerchantFace)
local SoundController = require(script.Parent.SoundController)

local player = Players.LocalPlayer

local Showroom = {}
Showroom.face = nil
Showroom.tracks = {}
Showroom.kind = nil

local SPIN = 0.42
local DROP = 0.32

local merchant, anims
local model, info
local yusuf
local subject -- { key, kind, look, anim, avatar, root, lift, tracks, born }
local yaw = 0
local spinVel = SPIN
local dragging = false
local dragIdle = 0
local burst, puff, confetti
local fadeGui, fadeFrame
local ticket = 0
local open = false

local function strip(m: Instance)
	for _, d in m:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Tool") or d:IsA("ForceField") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
			d.LocalTransparencyModifier = 0
		elseif d:IsA("Decal") then
			d.LocalTransparencyModifier = 0
		end
	end
end

local function calm(hum: Humanoid)
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	hum.EvaluateStateMachine = false
end

local function loadTracks(hum: Humanoid, names)
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = hum
	local out = {}
	for name, id in anims do
		if not names or table.find(names, name) then
			local a = Instance.new("Animation")
			a.AnimationId = id
			local ok, t = pcall(animator.LoadAnimation, animator, a)
			if ok then
				t.Priority = if name == "idle" then Enum.AnimationPriority.Idle else Enum.AnimationPriority.Action
				t.Looped = name == "idle"
				out[name] = t
			end
		end
	end
	return out
end

local function clone(m: Model): Model?
	local was = m.Archivable
	m.Archivable = true
	local ok, c = pcall(m.Clone, m)
	m.Archivable = was
	if ok and c then
		strip(c)
		return c
	end
	return nil
end

local function standHeight(m: Model): number
	local hum = m:FindFirstChildOfClass("Humanoid")
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not root then
		return 3
	end
	return hum.HipHeight + root.Size.Y / 2
end

-- effects -----------------------------------------------------------------------------------------------------

local function emitter(parent, texture, color, size, life, speed, light)
	local p = Instance.new("ParticleEmitter")
	p.Texture = texture
	p.Color = ColorSequence.new(color)
	p.LightEmission = light
	p.Size = size
	p.Lifetime = life
	p.Speed = speed
	p.SpreadAngle = Vector2.new(180, 180)
	p.Rate = 0
	p.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.7, 0.3), NumberSequenceKeypoint.new(1, 1) })
	p.Parent = parent
	return p
end

local function addEffects()
	local m = info.motes
	local dust = emitter(m, "rbxasset://textures/particles/sparkles_main.dds", Color3.fromRGB(255, 226, 160), NumberSequence.new(0.14, 0), NumberRange.new(4, 7), NumberRange.new(0.15, 0.5), 1)
	dust.Rate = 7
	dust.Shape = Enum.ParticleEmitterShape.Box
	dust.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	dust.Acceleration = Vector3.new(0, 0.12, 0)
	local at = Instance.new("Part")
	at.Name = "Burst"
	at.Size = Vector3.new(6, 1, 6)
	at.Transparency = 1
	at.Anchored = true
	at.CanCollide, at.CanQuery, at.CanTouch = false, false, false
	at.CFrame = info.origin * CFrame.new(0, Stage.TOP + 0.6, 0)
	at.Parent = model
	burst = emitter(at, "rbxasset://textures/particles/sparkles_main.dds", Color3.fromRGB(255, 214, 120), NumberSequence.new(0.35, 0), NumberRange.new(0.6, 1.3), NumberRange.new(4, 9), 1)
	burst.Acceleration = Vector3.new(0, -6, 0)
	puff = emitter(at, "rbxasset://textures/particles/smoke_main.dds", Color3.fromRGB(226, 200, 160), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 4) }), NumberRange.new(0.5, 0.9), NumberRange.new(3, 6), 0)
	puff.SpreadAngle = Vector2.new(180, 8)
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, 9, 0)
	top.Parent = at
	confetti = emitter(top, "rbxasset://textures/particles/sparkles_main.dds", Color3.fromRGB(255, 255, 255), NumberSequence.new(0.45, 0.1), NumberRange.new(1.2, 2), NumberRange.new(6, 12), 1)
	confetti.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 200, 80)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 200, 210)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(230, 80, 70)),
	})
	confetti.Acceleration = Vector3.new(0, -10, 0)
	confetti.Rotation = NumberRange.new(0, 360)
	confetti.RotSpeed = NumberRange.new(-200, 200)
end

-- stage, Yusuf ------------------------------------------------------------------------------------------------

local function build()
	if model then
		return
	end
	model, info = Stage.build(Stage.ORIGIN)
	addEffects()
end

local function placeYusuf(kind)
	if not yusuf then
		return
	end
	yusuf:PivotTo(Stage.yusuf(info.origin, kind) * CFrame.new(0, standHeight(yusuf), 0))
end

local function makeYusuf()
	if yusuf or not merchant then
		return
	end
	local c = clone(merchant)
	if not c then
		return
	end
	c.Name = "ShowroomYusuf"
	local hum = c:FindFirstChildOfClass("Humanoid")
	if hum then
		calm(hum)
		Showroom.tracks = loadTracks(hum)
	end
	local root = c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = true
	end
	Showroom.face = MerchantFace.new(c:FindFirstChild("Head"))
	c.Parent = model
	yusuf = c
	local idle = Showroom.tracks.idle
	if idle then
		idle:Play(0)
	end
end

-- subjects ----------------------------------------------------------------------------------------------------

local function clearSubject()
	if not subject then
		return
	end
	if subject.look then
		subject.look:Destroy()
	end
	if subject.avatar then
		subject.avatar:Destroy()
	end
	subject = nil
end

local function owned(kind)
	local set = {}
	for id in string.gmatch(player:GetAttribute("Owned" .. kind) or "", "[^,]+") do
		set[id] = true
	end
	return set
end

local function camelSubject(breed: string, gear: { string })
	local it = Progress.BY.Camels[breed] or Progress.BY.Camels.Desert
	local look = Camel.visual("Ride", it.colors)
	for _, g in gear do
		for _, p in Props.gear(g) do
			p.part.Parent = look.Model
			look:Attach(p.bone, p.part, p.cf)
		end
	end
	look.Model.Parent = model
	local anim = RigAnimator.new(Camel.CLIPS)
	anim:Play("Idle", true, 0)
	return { look = look, anim = anim, lift = look.Lift }
end

local function avatarSubject(classId: string)
	local src = player.Character
	local c = src and clone(src) or (merchant and clone(merchant))
	if not c then
		return nil
	end
	c.Name = "ShowroomTraveller"
	Outfit.bareHead(c)
	local hum = c:FindFirstChildOfClass("Humanoid")
	local root = c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not root then
		c:Destroy()
		return nil
	end
	calm(hum)
	root.Anchored = true
	for _, d in c:GetDescendants() do
		if d:IsA("BasePart") and d ~= root then
			d.Anchored = false
		end
	end
	local shop = ReplicatedStorage:FindFirstChild("ClassLook")
	local look = shop and shop:FindFirstChild(classId)
	local worn = 0
	if look then
		for _, a in look:GetChildren() do
			if a:IsA("Accessory") and Outfit.wear(c, a) then
				worn += 1
			elseif a:IsA("Tool") then
				Outfit.hold(c, a)
			end
		end
	end
	if worn == 0 then
		local head = c:FindFirstChild("Head") :: BasePart?
		local s = math.clamp(if head then head.Size.Y / 1.2 else 1, 0.75, 1.5)
		for _, p in Props.class(classId, s) do
			local on = c:FindFirstChild(p.on) :: BasePart?
			if on then
				p.part.Anchored = false
				p.part.CFrame = on.CFrame * p.cf
				local w = Instance.new("Weld")
				w.Part0 = on
				w.Part1 = p.part
				w.C0 = p.cf
				w.Parent = p.part
				p.part.Parent = c
			else
				p.part:Destroy()
			end
		end
	end
	local lift = standHeight(c)
	c.Parent = model
	local tracks = loadTracks(hum, { "idle", "wave", "point", "cheer", "laugh" })
	if tracks.idle then
		tracks.idle:Play(0)
	end
	return { avatar = c, root = root, lift = lift, tracks = tracks }
end

local function place(dt: number)
	if not subject then
		return
	end
	local t = os.clock() - subject.born
	local drop = if t < DROP then (1 - t / DROP) ^ 2 * 3 else 0
	local base = Stage.subject(info.origin, yaw) * CFrame.new(0, subject.lift + drop, 0)
	if subject.look then
		local anim = subject.anim
		if anim:Done() then
			anim:Play("Idle", true, 0.4)
		end
		subject.look:Update(base, anim:Step(dt))
	elseif subject.root then
		subject.root.CFrame = base
	end
	if not subject.landed and t >= DROP then
		subject.landed = true
		SoundController.play("thud", 0.45)
		if puff then
			puff:Emit(14)
		end
	end
end

-- what the chosen tile shows. entry = OutfitController's entry (kind Camels | Gear | Classes)
function Showroom.present(entry)
	if not open or not entry then
		return
	end
	local key, make
	if entry.kind == "Classes" then
		key = "class:" .. entry.id
		make = function()
			return avatarSubject(entry.id)
		end
	else
		local breed = if entry.kind == "Camels" then entry.id else (player:GetAttribute("CamelBreed") or "Desert")
		local have = owned("Gear")
		if entry.kind == "Gear" then
			have[entry.id] = true
		end
		local gear = {}
		for _, g in Progress.GEAR do
			if have[g.id] then
				table.insert(gear, g.id)
			end
		end
		key = "camel:" .. breed .. ":" .. table.concat(gear, ",")
		make = function()
			return camelSubject(breed, gear)
		end
	end
	if subject and subject.key == key then
		return
	end
	local sameCamel = subject and subject.look and entry.kind ~= "Classes"
	clearSubject()
	local ok, s = pcall(make)
	if not ok then
		warn("[Showroom] " .. tostring(s))
		return
	end
	if not s then
		return
	end
	s.key = key
	s.born = os.clock()
	subject = s
	place(0)
	if burst then
		burst:Emit(26)
	end
	SoundController.play("pop", 0.5)
	if s.anim then
		s.anim:Play(if sameCamel then "Look" else "Roar", false, 0.2)
		SoundController.play("grunt", 0.55)
	elseif s.tracks then
		local cl = ClassLook.CLASSES[entry.id]
		local pose = s.tracks[(cl and cl.pose) or Props.POSE[entry.id] or ""]
		if pose then
			task.delay(DROP + 0.1, function()
				if subject == s then
					pose:Play(0.2)
				end
			end)
		end
	end
end

function Showroom.celebrate()
	if not open then
		return
	end
	if confetti then
		confetti:Emit(60)
	end
	if burst then
		burst:Emit(30)
	end
	SoundController.play("sparkle", 0.6)
	if subject and subject.anim then
		subject.anim:Play("Roar", false, 0.2)
	elseif subject and subject.tracks and subject.tracks.cheer then
		subject.tracks.cheer:Play(0.2)
	end
end

-- open / close ------------------------------------------------------------------------------------------------

function Showroom.open(kind: string)
	build()
	makeYusuf()
	if Showroom.kind ~= kind then
		clearSubject()
	end
	Showroom.kind = kind
	open = true
	model.Parent = Workspace
	placeYusuf(kind)
	yaw = -0.6
	spinVel = SPIN
end

function Showroom.close()
	open = false
	Showroom.kind = nil
	clearSubject()
	if model then
		model.Parent = nil
	end
end

function Showroom.active(): boolean
	return open
end

-- fade to black, run fn in the dark, fade back. A later call takes over the fade back
function Showroom.fade(fn: () -> ())
	ticket += 1
	local my = ticket
	if not fadeGui then
		fadeGui = Instance.new("ScreenGui")
		fadeGui.Name = "KervanFade"
		fadeGui.ResetOnSpawn = false
		fadeGui.IgnoreGuiInset = true
		fadeGui.DisplayOrder = 50
		fadeGui.Parent = player:WaitForChild("PlayerGui")
		fadeFrame = Instance.new("Frame")
		fadeFrame.Size = UDim2.fromScale(1, 1)
		fadeFrame.BackgroundColor3 = Color3.new(0, 0, 0)
		fadeFrame.BackgroundTransparency = 1
		fadeFrame.BorderSizePixel = 0
		fadeFrame.Active = true
		fadeFrame.Visible = false
		fadeFrame.Parent = fadeGui
	end
	fadeFrame.Visible = true
	SoundController.play("cloth", 0.35)
	local t = TweenService:Create(fadeFrame, TweenInfo.new(0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { BackgroundTransparency = 0 })
	t:Play()
	task.delay(0.24, function()
		local ok, err = pcall(fn)
		if not ok then
			warn("[Showroom] " .. tostring(err))
		end
		task.wait(0.08)
		if ticket ~= my then
			return
		end
		local back = TweenService:Create(fadeFrame, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { BackgroundTransparency = 1 })
		back:Play()
		back.Completed:Connect(function()
			if ticket == my then
				fadeFrame.Visible = false
			end
		end)
	end)
end

-- camera that fits the stage into the screen left of the panel
function Showroom.camera(fov: number, free: number): CFrame
	local vs = Workspace.CurrentCamera.ViewportSize
	return Stage.camera(info.origin, Showroom.kind or "Camels", fov, vs.X / math.max(vs.Y, 1), free)
end

function Showroom.step(dt: number)
	if not open then
		return
	end
	if dragging then
		dragIdle = 0
	else
		dragIdle += dt
		if dragIdle > 1.5 then
			spinVel += (SPIN - spinVel) * math.min(1, dt * 1.5)
		else
			spinVel *= math.max(0, 1 - dt * 3)
		end
	end
	if not dragging then
		yaw += spinVel * dt
	end
	Stage.turn(info, yaw)
	place(dt)
	if Showroom.face then
		Showroom.face:Step(dt)
	end
end

-- drag on the stage (mouse or finger, not on the panel) to turn the table by hand
local lastX
local function bindDrag()
	UIS.InputBegan:Connect(function(input, gp)
		if not open or gp then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			lastX = input.Position.X
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if not dragging or not lastX then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local dx = input.Position.X - lastX
			lastX = input.Position.X
			yaw += dx * 0.012
			spinVel = math.clamp(dx * 0.6, -6, 6)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
			lastX = nil
		end
	end)
end

function Showroom.init(merchantModel: Model, animIds)
	merchant = merchantModel
	anims = animIds
	bindDrag()
end

Showroom._debug = function()
	return {
		model = function()
			return model
		end,
		subject = function()
			return subject
		end,
		yusuf = function()
			return yusuf
		end,
		yaw = function()
			return yaw
		end,
	}
end

return Showroom
