--!strict
-- The night's enemies as each player sees them, and the player's own blows. Jackals are animated here, procedurally,
-- by writing their Motor6D Transforms every frame from how fast they move and what the server says they are doing
-- (State: Prowl, Watch, Run, Howl, Fear, Dead; Bite counts up on each bite): a diagonal trot that turns into a
-- bounding gallop, a crouch while they watch, the head thrown back to howl, tail tucked when the fire scares them.
-- Raiders need nothing here: the server plays their own R15 clips on them. Attacking: tap the USE button (it reads
-- ATTACK or SHOOT), press F or click. AimController says where the blow goes (the locked enemy or the reticle); you
-- turn to it, the weapon's next combo clip plays on your own avatar, the hit spark and X show at the clip's contact
-- frame without waiting for the server, and the server decides the damage (it is told which enemy you locked).
-- v22: with no weapon in hand and an enemy close, the PUNCH button (V, or click) throws a jab or a hook; it costs
-- stamina, the server checks it and decides the hit.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Enemies = require(Shared.Enemies)
local Dust = require(script.Parent.Dust)
local AimController = require(script.Parent.AimController)

local EnemyController = {}

local player = Players.LocalPlayer
local remotes: any
local animTracks: { [string]: AnimationTrack } = {}
local animOwner: Humanoid? = nil
local readyAt = 0
local punchN = 0
local combo = { n = 0, at = 0, id = "" }

-- seconds into each clip (at its play speed) when the blow lands
local CONTACT: { [string]: number } = { bladeSlash1 = 0.2, bladeSlash2 = 0.21, bladeThrust = 0.22, clubSmash = 0.25, gunFire = 0.09 }
local SWING_SPEED = 1.25

type Jackal = {
	model: Model,
	root: BasePart,
	motors: { [string]: Motor6D },
	phase: number,
	speed: number,
	bite: number,
	biteT: number,
	blend: { [string]: number },
	seed: number,
}
local jackals: { [Model]: Jackal } = {}

local function approach(a: number, b: number, rate: number, dt: number): number
	return a + (b - a) * math.min(1, rate * dt)
end

local function track(model: Model)
	if jackals[model] or model:GetAttribute("Enemy") ~= "Jackal" then
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local motors: { [string]: Motor6D } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			motors[d.Name] = d
		end
	end
	jackals[model] = {
		model = model,
		root = root,
		motors = motors,
		phase = math.random() * math.pi * 2,
		speed = 0,
		bite = (model:GetAttribute("Bite") :: number?) or 0,
		biteT = 0,
		blend = { howl = 0, fear = 0, crouch = 0, dead = 0 },
		seed = math.random() * 10,
	}
end

local function set(j: Jackal, name: string, cf: CFrame)
	local m = j.motors[name]
	if m then
		m.Transform = cf
	end
end

local function animate(j: Jackal, dt: number, t: number)
	local st = (j.model:GetAttribute("State") :: string?) or "Prowl"
	local v = j.root.AssemblyLinearVelocity
	j.speed = approach(j.speed, Vector3.new(v.X, 0, v.Z).Magnitude, 8, dt)
	local b = j.blend
	b.howl = approach(b.howl, if st == "Howl" then 1 else 0, 5, dt)
	b.fear = approach(b.fear, if st == "Fear" then 1 else 0, 6, dt)
	b.crouch = approach(b.crouch, if st == "Watch" then 1 else 0, 4, dt)
	b.dead = approach(b.dead, if st == "Dead" then 1 else 0, 6, dt)
	local n = (j.model:GetAttribute("Bite") :: number?) or 0
	if n ~= j.bite then
		j.bite = n
		j.biteT = 0.35
	end
	j.biteT = math.max(0, j.biteT - dt)
	local bite = if j.biteT > 0 then math.sin((1 - j.biteT / 0.35) * math.pi) else 0

	local sp = j.speed
	local gallop = math.clamp((sp - 13) / 5, 0, 1)
	local cps = 0.7 + sp * 0.11
	j.phase = (j.phase + dt * cps * math.pi * 2) % (math.pi * 2)
	local p = j.phase
	local amp = math.clamp(sp / 12, 0, 1) * (1 - b.dead)
	local swing = 0.55 + 0.25 * gallop
	-- trot: diagonal pairs; gallop: front pair together, back pair together, half a cycle apart
	local offs: { [string]: number } = {
		LegFL = 0,
		LegBR = (1 - gallop) * 0 + gallop * (math.pi + 0.35),
		LegFR = (1 - gallop) * math.pi + gallop * 0.3,
		LegBL = (1 - gallop) * math.pi + gallop * (math.pi + 0.05),
	}
	for leg, off in offs do
		local a = math.sin(p + off) * swing * amp
		local knee = math.max(0, math.sin(p + off + math.pi / 2)) * 0.9 * amp
		local front = string.sub(leg, 4, 4) == "F"
		local crouch = b.crouch * (if front then 0.25 else -0.35) + b.fear * (if front then 0.15 else -0.3)
		set(j, leg, CFrame.Angles(a + crouch + b.dead * (if front then 0.9 else -0.9), 0, 0))
		set(j, "Paw" .. string.sub(leg, 4, 5), CFrame.Angles((if front then -knee else knee) - crouch * 0.6, 0, 0))
	end
	local bob = math.abs(math.sin(p)) * 0.12 * amp
	local idle = math.sin(t * 2.1 + j.seed) * 0.03 * (1 - amp)
	local pitch = math.sin(p * 2) * 0.06 * gallop * amp
	set(j, "Body", CFrame.new(0, bob - b.crouch * 0.28 - b.fear * 0.2 + idle, 0) * CFrame.Angles(pitch - b.howl * 0.12, 0, 0))
	set(j, "Chest", CFrame.Angles(b.howl * 0.3 - bite * 0.15 + math.sin(p + 0.6) * 0.05 * amp, 0, 0))
	local sniff = math.sin(t * 1.7 + j.seed) * 0.12 * (1 - amp) * (1 - b.howl)
	local headPitch = b.howl * 1.0 - b.fear * 0.35 - b.crouch * 0.25 - bite * 0.45 - math.sin(p) * 0.08 * amp
	set(j, "Head", CFrame.Angles(headPitch, sniff + math.sin(t * 0.9 + j.seed) * 0.15 * b.crouch, 0))
	local wag = math.sin(t * (if st == "Watch" then 9 else 5) + j.seed) * (0.15 + 0.3 * b.crouch) * (1 - b.fear)
	set(j, "Tail1", CFrame.Angles(0.45 * (1 - gallop) + b.fear * 0.6 - 0.15 * gallop + b.dead * 0.3, wag, 0))
	set(j, "Tail2", CFrame.Angles(b.fear * 0.4 + math.sin(p + 1) * 0.15 * amp, wag * 0.6, 0))
end

-- the flintlock's flash, smoke and the line of the shot, for everyone
-- v28: where a shot lands on the world (a wall, the ground, a crate) a small scorched hole stays a few seconds
local markParams = RaycastParams.new()
markParams.FilterType = Enum.RaycastFilterType.Exclude
local marks: { BasePart } = {}
local MARK_LIFE = 6
local function shotMark(from: Vector3, to: Vector3)
	local d = to - from
	local skip: { Instance } = {}
	for _, name in { "Enemies", "Camels", "DustFx", "WaterFx", "Birds" } do
		local f = Workspace:FindFirstChild(name)
		if f then
			table.insert(skip, f)
		end
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	markParams.FilterDescendantsInstances = skip
	local r = Workspace:Raycast(from, d + d.Unit * 0.6, markParams)
	if not r or not r.Instance:IsA("BasePart") or r.Instance.Transparency > 0.9 then
		return
	end
	local m = Instance.new("Part")
	m.Name = "ShotMark"
	m.Shape = Enum.PartType.Cylinder
	m.Anchored = true
	m.CanCollide = false
	m.CanQuery = false
	m.CanTouch = false
	m.CastShadow = false
	m.Material = Enum.Material.SmoothPlastic
	m.Color = Color3.fromRGB(38, 30, 26)
	m.Size = Vector3.new(0.04, 0.32, 0.32)
	-- a cylinder's axis is its X: lay it along the surface normal
	m.CFrame = CFrame.lookAt(r.Position, r.Position + r.Normal) * CFrame.new(0, 0, -0.02) * CFrame.Angles(0, math.rad(90), 0)
	m.Parent = Workspace
	local ring = m:Clone()
	ring.Color = Color3.fromRGB(92, 76, 62)
	ring.Size = Vector3.new(0.03, 0.6, 0.6)
	ring.Transparency = 0.45
	ring.CFrame = m.CFrame * CFrame.new(-0.005, 0, 0)
	ring.Parent = m
	Dust.hit(r.Position + r.Normal * 0.2, Color3.fromRGB(196, 168, 128))
	table.insert(marks, m)
	if #marks > 30 then
		local old = table.remove(marks, 1)
		if old then
			old:Destroy()
		end
	end
	task.delay(MARK_LIFE, function()
		for i = 1, 10 do
			if not m.Parent then
				return
			end
			m.Transparency = i / 10
			ring.Transparency = 0.45 + 0.55 * i / 10
			task.wait(0.15)
		end
		local at = table.find(marks, m)
		if at then
			table.remove(marks, at)
		end
		m:Destroy()
	end)
end

local function shotFx(from: Vector3, to: Vector3)
	local d = to - from
	if d.Magnitude < 0.5 then
		return
	end
	task.defer(shotMark, from, to)
	local beam = Instance.new("Part")
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.CastShadow = false
	beam.Material = Enum.Material.Neon
	beam.Color = Color3.fromRGB(255, 214, 140)
	beam.Size = Vector3.new(0.08, 0.08, d.Magnitude)
	beam.CFrame = CFrame.lookAt(from + d / 2, to)
	beam.Transparency = 0.2
	beam.Parent = Workspace
	local flash = Instance.new("Part")
	flash.Anchored = true
	flash.CanCollide = false
	flash.CanQuery = false
	flash.CanTouch = false
	flash.Shape = Enum.PartType.Ball
	flash.Material = Enum.Material.Neon
	flash.Color = Color3.fromRGB(255, 190, 90)
	flash.Size = Vector3.new(1.1, 1.1, 1.1)
	flash.CFrame = CFrame.new(from + d.Unit * 1.2)
	flash.Parent = Workspace
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 180, 90)
	light.Range = 18
	light.Brightness = 4
	light.Parent = flash
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(200, 196, 186)
	smoke.Opacity = 0.35
	smoke.RiseVelocity = 2
	smoke.Size = 1.5
	smoke.Parent = flash
	task.delay(0.06, function()
		beam:Destroy()
		light.Enabled = false
		flash.Transparency = 1
		smoke.Enabled = false
	end)
	task.delay(2, flash.Destroy, flash)
end

-- your own avatar's swing or aim (it replicates: your client owns your character's animations)
local function play(name: string, speed: number?): AnimationTrack?
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hum then
		return nil
	end
	if animOwner ~= hum then
		animOwner = hum
		table.clear(animTracks)
	end
	local tr = animTracks[name]
	if not tr then
		local animator = hum:FindFirstChildOfClass("Animator")
		if not animator then
			return nil
		end
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. tostring((Enemies.ANIMS :: any)[name])
		tr = animator:LoadAnimation(a)
		tr.Priority = Enum.AnimationPriority.Action
		animTracks[name] = tr
	end
	tr:Play(0.05)
	tr:AdjustSpeed(speed or 1)
	return tr
end

-- where you aim: the mouse on a PC, the middle of the screen on a phone or pad
local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude
local function aimDir(): Vector3?
	local ch = player.Character
	local head = ch and ch:FindFirstChild("Head") :: BasePart?
	local cam = Workspace.CurrentCamera
	if not head or not cam then
		return nil
	end
	local ray
	if UserInputService.MouseEnabled and not UserInputService.TouchEnabled then
		local m = UserInputService:GetMouseLocation()
		ray = cam:ViewportPointToRay(m.X, m.Y)
	else
		local v = cam.ViewportSize
		ray = cam:ViewportPointToRay(v.X / 2, v.Y / 2)
	end
	aimParams.FilterDescendantsInstances = { ch :: Instance }
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 300, aimParams)
	local point = if hit then hit.Position else ray.Origin + ray.Direction * 300
	local d = point - head.Position
	if d.Magnitude < 1 then
		return cam.CFrame.LookVector
	end
	return d.Unit
end

function EnemyController.weapon(id: string?)
	return if id then Enemies.WEAPONS[id] else nil
end

local function contactPoint(target: Model?): Vector3?
	local r = target and ((target:FindFirstChild("UpperTorso") or target:FindFirstChild("Torso") or target.PrimaryPart) :: BasePart?)
	return r and r.Position
end

local function cooldownOf(w): number
	return Enemies.cooldown(w, player:GetAttribute("ReloadMul") :: number?)
end

-- strike with what you hold; returns true when the blow went out
function EnemyController.attack(id: string): boolean
	local w = Enemies.WEAPONS[id]
	local now = os.clock()
	if not w or now < readyAt or player:GetAttribute("Dead") then
		return false
	end
	local ch = player.Character
	local head = ch and ch:FindFirstChild("Head") :: BasePart?
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not head or not root then
		return false
	end
	local point, target = AimController.aim()
	local dir: Vector3
	if point and (point - head.Position).Magnitude > 0.5 then
		dir = (point - head.Position).Unit
	else
		local d = aimDir()
		if not d then
			return false
		end
		dir = d
		point = head.Position + d * 20
	end
	local wait = cooldownOf(w)
	readyAt = now + wait
	AimController.face(point :: Vector3)
	local list = Enemies.COMBO[id] or { "bladeSlash1" }
	if combo.id ~= id or now - combo.at > Enemies.COMBO_RESET then
		combo.n = 0
	end
	combo.id, combo.at = id, now
	combo.n = combo.n % #list + 1
	local clip = list[combo.n]
	local shot = w.kind == "shot"
	local speed = if shot then 1 else SWING_SPEED
	play(clip, speed)
	remotes.Fight:FireServer("attack", dir, target)
	local hitAt = (CONTACT[clip] or 0.18) / speed
	local inReach = false
	if target and not shot then
		local tp = contactPoint(target)
		local v = tp and (tp - root.Position)
		inReach = v ~= nil and Vector3.new(v.X, 0, v.Z).Magnitude <= w.reach + 1.5
	end
	task.delay(hitAt, function()
		if shot then
			local hand = ch and ch:FindFirstChild("RightHand") :: BasePart?
			local from = if hand then hand.Position + dir * 1.6 else head.Position
			local to = contactPoint(target) or point :: Vector3
			shotFx(from, to)
			if target then
				Dust.hit(to, if target:GetAttribute("Enemy") == "Jackal" then Color3.fromRGB(120, 34, 28) else nil)
				AimController.hit()
			end
			task.delay(0.55, function()
				if Enemies.WEAPONS[id] and player.Character == ch then
					play("gunReload", 1.6 / math.max(0.6, wait - 0.9))
				end
			end)
		elseif inReach then
			local tp = contactPoint(target)
			if tp then
				Dust.hit(tp, if target and target:GetAttribute("Enemy") == "Jackal" then Color3.fromRGB(120, 34, 28) else nil)
			end
			AimController.hit()
		end
	end)
	return true
end

-- what is in your hand now (CargoController tells every frame)
function EnemyController.arm(id: string?)
	AimController.set(id)
	if id and Enemies.WEAPONS[id] then
		AimController.reload(EnemyController.reload(id))
	end
end

-- the nearest living enemy and how far it is (flat), from your character
function EnemyController.nearest(): (Model?, number)
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local f = Workspace:FindFirstChild("Enemies")
	if not root or not f then
		return nil, math.huge
	end
	local best, bestD = nil, math.huge
	for _, m in f:GetChildren() do
		if m:IsA("Model") then
			local hum = m:FindFirstChildOfClass("Humanoid")
			local r = m.PrimaryPart
			if hum and r and hum.Health > 0 then
				local v = r.Position - root.Position
				local d = Vector3.new(v.X, 0, v.Z).Magnitude
				if d < bestD then
					best, bestD = m, d
				end
			end
		end
	end
	return best, bestD
end

-- a punch can go now: no weapon in hand (held), an enemy close, breath left
function EnemyController.canPunch(held: string?): boolean
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if (held and Enemies.WEAPONS[held]) or player:GetAttribute("Dead") or not hum or hum.Sit then
		return false
	end
	local _, d = EnemyController.nearest()
	return d <= Enemies.FIST_SHOW
end

function EnemyController.punch(): boolean
	local now = os.clock()
	if now < readyAt or player:GetAttribute("Dead") then
		return false
	end
	if player:GetAttribute("Exhausted") or ((player:GetAttribute("Stamina") :: number?) or 0) < Enemies.FIST_STAMINA then
		return false
	end
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	local target, d = EnemyController.nearest()
	local dir: Vector3? = nil
	if target and target.PrimaryPart and d <= Enemies.FIST.reach + 3 then
		local v = target.PrimaryPart.Position - root.Position
		dir = if v.Magnitude > 0.1 then v.Unit else nil
	end
	dir = dir or aimDir()
	if not dir then
		return false
	end
	readyAt = now + Enemies.FIST.cooldown
	local flatDir = Vector3.new(dir.X, 0, dir.Z)
	if flatDir.Magnitude > 0.1 then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + flatDir.Unit)
	end
	punchN += 1
	play(if punchN % 2 == 1 then "punch1" else "punch2", 1.1)
	remotes.Fight:FireServer("punch", dir)
	return true
end

-- the PUNCH button: shown while a punch makes sense, dark while it gets ready again
function EnemyController.punchButton(r, held: string?)
	if not r then
		return
	end
	local show = EnemyController.canPunch(held)
	r.button.Visible = show
	if show then
		local k = math.clamp((readyAt - os.clock()) / Enemies.FIST.cooldown, 0, 1)
		local tired = player:GetAttribute("Exhausted") or ((player:GetAttribute("Stamina") :: number?) or 0) < Enemies.FIST_STAMINA
		r.cool.Size = UDim2.new(1, 0, if tired then 1 else k, 0)
	end
end

local function shake(power: number)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local t0 = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.PreRender:Connect(function()
		local t = os.clock() - t0
		if t > 0.18 then
			conn:Disconnect()
			return
		end
		local k = power * (1 - t / 0.18)
		cam.CFrame = cam.CFrame * CFrame.Angles(math.rad(math.sin(t * 90) * k), math.rad(math.cos(t * 70) * k), 0)
	end)
end

-- 0..1 how far the weapon is from ready (the USE ring shows it while reloading)
function EnemyController.reload(id: string?): number
	local w = id and Enemies.WEAPONS[id]
	if not w then
		return 0
	end
	return math.clamp((readyAt - os.clock()) / cooldownOf(w), 0, 1)
end

function EnemyController.start()
	remotes = Net.client()
	AimController.start()
	remotes.Fight.OnClientEvent:Connect(function(kind, _who, from, to)
		if kind == "shot" and _who ~= player and typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			shotFx(from, to)
		elseif kind == "hit" and typeof(from) == "Vector3" then
			Dust.hit(from + Vector3.new(0, 0.6, 0), if to == "Jackal" then Color3.fromRGB(120, 34, 28) else nil)
			if _who == player then
				shake(0.6)
			end
		end
	end)
	local function watch(f: Instance)
		for _, m in f:GetChildren() do
			if m:IsA("Model") then
				track(m)
			end
		end
		f.ChildAdded:Connect(function(m)
			if m:IsA("Model") then
				task.defer(track, m)
			end
		end)
		f.ChildRemoved:Connect(function(m)
			if m:IsA("Model") then
				jackals[m] = nil
			end
		end)
	end
	local f = Workspace:FindFirstChild("Enemies")
	if f then
		watch(f)
	end
	Workspace.ChildAdded:Connect(function(c)
		if c.Name == "Enemies" and c:IsA("Folder") then
			watch(c)
		end
	end)
	RunService.PreSimulation:Connect(function(dt)
		local cam = Workspace.CurrentCamera
		local eye = if cam then cam.CFrame.Position else Vector3.zero
		local t = os.clock()
		for m, j in jackals do
			if not m.Parent then
				jackals[m] = nil
			elseif (j.root.Position - eye).Magnitude < 220 then
				animate(j, dt, t)
			end
		end
	end)
end

return EnemyController
