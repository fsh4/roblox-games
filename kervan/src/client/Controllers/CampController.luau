--!strict
-- 8c camp and night on the client: flames, embers, smoke, a flickering light and the crackle on every fire, with
-- its time left floating over it when you stand close; frost creeping in from the screen's edges and a shiver while
-- the cold hurts you; the sleep screen (any move or WAKE UP wakes you); and at night eyes out past the firelight
-- and jackals howling far off. Nothing here decides anything: the server owns fires, tents, the cold and sleep.
local ContextActionService = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Camp = require(Shared.Camp)
local Sounds = require(Shared.Sounds)
local T = require(Shared.Ui.Theme)
local W = require(Shared.Ui.Widgets)
local Scale = require(Shared.Ui.Scale)
local SoundController = require(script.Parent.SoundController)
local NotifyController = require(script.Parent.NotifyController)
local Dust = require(script.Parent.Dust)

local CampController = {}

local push: (string, string, string, string) -> () = NotifyController.push :: any

local player = Players.LocalPlayer
local remotes: any = nil

local FLAME_TEX = "rbxasset://textures/particles/fire_main.dds"
local SPARK_TEX = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE_TEX = "rbxasset://textures/particles/smoke_main.dds"

local function num(inst: Instance, name: string, default: number): number
	local v = inst:GetAttribute(name)
	return if type(v) == "number" then v else default
end

local function seq(points: { { number } }): NumberSequence
	local keys = {}
	for _, p in points do
		table.insert(keys, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	return NumberSequence.new(keys)
end

local function colors(points: { { any } }): ColorSequence
	local keys = {}
	for _, p in points do
		table.insert(keys, ColorSequenceKeypoint.new(p[1], p[2]))
	end
	return ColorSequence.new(keys)
end

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

-- a short sound somewhere in the world (a fire catching, a tent going up)
local function soundAt(pos: Vector3, name: string, volume: number, far: number?)
	local p = Instance.new("Part")
	p.Name = "KervanCampSfx"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Position = pos
	p.Parent = Workspace
	SoundController.playAt(p, name, volume, far)
	task.delay(9, function()
		p:Destroy()
	end)
end

-- fires -------------------------------------------------------------------------------------------------------

type FireFx = {
	model: Model,
	glow: BasePart?,
	light: PointLight?,
	flames: ParticleEmitter,
	core: ParticleEmitter,
	sparks: ParticleEmitter,
	smoke: ParticleEmitter,
	sound: Sound,
	label: TextLabel,
	board: BillboardGui,
	seed: number,
}
local fires: { [Model]: FireFx } = {}

local function dress(model: Model)
	if fires[model] then
		return
	end
	local ash = model:WaitForChild("Ash", 5) :: BasePart?
	local flame = ash and ash:WaitForChild("Flame", 5) :: Attachment?
	if not ash or not flame or not model.Parent then
		return
	end
	local flames = emitter(flame, {
		Name = "Flames",
		Texture = FLAME_TEX,
		Color = colors({ { 0, Color3.fromRGB(255, 226, 120) }, { 0.4, Color3.fromRGB(255, 140, 40) }, { 1, Color3.fromRGB(200, 50, 20) } }),
		LightEmission = 1,
		LightInfluence = 0,
		Size = seq({ { 0, 1.5 }, { 0.5, 1.15 }, { 1, 0.2 } }),
		Transparency = seq({ { 0, 0.15 }, { 0.6, 0.45 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.45, 0.85),
		Rate = 34,
		Speed = NumberRange.new(2.2, 4),
		SpreadAngle = Vector2.new(10, 10),
		Acceleration = Vector3.new(0, 2, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-70, 70),
		ZOffset = 0.4,
	})
	local core = emitter(flame, {
		Name = "Core",
		Texture = FLAME_TEX,
		Color = colors({ { 0, Color3.fromRGB(255, 250, 210) }, { 1, Color3.fromRGB(255, 190, 80) } }),
		LightEmission = 1,
		LightInfluence = 0,
		Size = seq({ { 0, 0.8 }, { 1, 0.1 } }),
		Transparency = seq({ { 0, 0.1 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.3, 0.5),
		Rate = 22,
		Speed = NumberRange.new(1.5, 2.5),
		SpreadAngle = Vector2.new(6, 6),
		ZOffset = 0.6,
	})
	local sparks = emitter(flame, {
		Name = "Sparks",
		Texture = SPARK_TEX,
		Color = ColorSequence.new(Color3.fromRGB(255, 170, 60)),
		LightEmission = 1,
		LightInfluence = 0,
		Size = seq({ { 0, 0.16 }, { 1, 0 } }),
		Lifetime = NumberRange.new(1, 2.2),
		Rate = 6,
		Speed = NumberRange.new(3.5, 7),
		SpreadAngle = Vector2.new(22, 22),
		Acceleration = Vector3.new(0.8, 0.6, 0.3),
		Drag = 1.4,
	})
	local smokeAt = Instance.new("Attachment")
	smokeAt.Name = "Smoke"
	smokeAt.Position = flame.Position + Vector3.new(0, 1.6, 0)
	smokeAt.Parent = ash
	local smoke = emitter(smokeAt, {
		Name = "Smoke",
		Texture = SMOKE_TEX,
		Color = ColorSequence.new(Color3.fromRGB(70, 64, 60)),
		LightInfluence = 1,
		Size = seq({ { 0, 1.2 }, { 1, 5 } }),
		Transparency = seq({ { 0, 0.75 }, { 1, 1 } }),
		Lifetime = NumberRange.new(3, 5),
		Rate = 4,
		Speed = NumberRange.new(1.8, 3),
		SpreadAngle = Vector2.new(12, 12),
		Acceleration = Vector3.new(0.6, 0.8, 0.2),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-20, 20),
		ZOffset = -0.5,
	})
	local sound = Instance.new("Sound")
	sound.Name = "Crackle"
	sound.SoundId = Sounds.asset(Sounds.FIRE)
	sound.Looped = true
	sound.Volume = 0
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 6
	sound.RollOffMaxDistance = 60
	sound.Parent = flame
	sound:Play()
	local board = Instance.new("BillboardGui")
	board.Name = "FuelTag"
	board.Size = UDim2.fromOffset(78, 28)
	board.StudsOffset = Vector3.new(0, 3.4, 0)
	board.MaxDistance = 16
	board.LightInfluence = 0
	board.Adornee = flame
	board.Parent = flame
	local pill = W.glass(board, "Pill", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), { corner = 14, z = 1, tr = 0.35, rim = 1, rimTr = 0.6 })
	W.image(pill, "Icon", "fire", UDim2.new(0, 15, 0.5, 0), UDim2.fromOffset(20, 20), { anchor = Vector2.new(0.5, 0.5), z = 2 })
	local label: TextLabel = W.text(pill, "Time", UDim2.new(0, 28, 0, 0), UDim2.new(1, -32, 1, 0), "", { font = T.num, size = 17, z = 3, stroke = false })
	fires[model] = {
		model = model,
		glow = model:FindFirstChild("Glow") :: BasePart?,
		light = flame:FindFirstChildOfClass("PointLight"),
		flames = flames,
		core = core,
		sparks = sparks,
		smoke = smoke,
		sound = sound,
		label = label,
		board = board,
		seed = math.random() * 100,
	}
	model.Destroying:Connect(function()
		fires[model] = nil
	end)
end

local function stepFires(now: number)
	for model, f in fires do
		if not model.Parent then
			fires[model] = nil
			continue
		end
		local fuel = num(model, "Fuel", 0)
		local burning = fuel > 0
		local embers = burning and fuel < Camp.EMBERS
		local k = if not burning then 0 elseif embers then 0.35 else math.clamp(fuel / 60, 0.65, 1)
		local flick = math.noise(now * 6, f.seed) * 0.5 + math.noise(now * 17, f.seed + 7) * 0.25
		f.flames.Enabled = burning and not embers
		f.flames.Rate = 34 * k
		f.core.Enabled = burning
		f.core.Rate = 22 * k
		f.sparks.Rate = if burning then 6 * k else 0
		f.smoke.Rate = if burning then 4 * k + 1 else 1.2
		if f.glow then
			f.glow.Transparency = if burning then math.clamp(0.2 - flick * 0.15, 0, 0.6) else 0.75
			f.glow.Color = if burning and not embers then Color3.fromRGB(255, 120, 40) else Color3.fromRGB(150, 40, 20)
		end
		if f.light and f.light.Enabled then
			local base = if embers then 0.9 else 2.2
			f.light.Brightness = base * (1 + flick * 0.35)
		end
		f.sound.Volume = if not burning then 0 elseif embers then 0.25 else 0.7
		f.label.Text = if burning then Camp.clock(fuel) else "OUT"
		f.label.TextColor3 = if not burning then T.muted elseif fuel < 30 then T.gold else T.cream
	end
end

-- the camp's news: fires catching, tents going up and down; a line for the one who did it
local function onEvent(kind: string, pos: any, amount: any, userId: any)
	local mine = userId == player.UserId
	if kind == "lit" and typeof(pos) == "Vector3" then
		soundAt(pos, "ignite", 0.9, 80)
		Dust.burst(pos, 2)
		if mine then
			push("Fire lit", "it burns " .. Camp.clock(amount or 0) .. ", stand close to warm up", "good", "fire")
		end
	elseif kind == "fed" and typeof(pos) == "Vector3" then
		soundAt(pos, "ignite", 0.55, 60)
		if mine then
			push("Wood on the fire", "it burns " .. Camp.clock(amount or 0), "good", "fire")
		end
	elseif kind == "pitched" and typeof(pos) == "Vector3" then
		soundAt(pos, "cloth", 0.8, 60)
		Dust.burst(pos, 5)
		if mine then
			push("Tent pitched", string.format("a roof from the cold; sleep in it after %d:00", Camp.SLEEP_FROM), "good", "tent")
		end
	elseif kind == "packed" and typeof(pos) == "Vector3" then
		soundAt(pos, "cloth", 0.7, 60)
		if mine then
			push("Tent packed", "it is back with your things", "item", "tent")
		end
	elseif kind == "woke" then
		if pos == "dawn" then
			push("Dawn", "you slept through the cold night", "good", "moon")
		elseif pos == "attack" then
			push("Attacked!", "something woke you in the dark", "bad", "warn")
		end
	end
end

-- frost and shiver ---------------------------------------------------------------------------------------------

local frost: { gui: ScreenGui?, edges: { UIGradient }, tint: ColorCorrectionEffect?, level: number, shaking: boolean } = { gui = nil, edges = {}, tint = nil, level = 0, shaking = false }

local function buildFrost()
	local g = Instance.new("ScreenGui")
	g.Name = "KervanFrost"
	g.IgnoreGuiInset = true
	g.ScreenInsets = Enum.ScreenInsets.None -- to the very edge of a phone screen, notch and corners included
	g.ResetOnSpawn = false
	g.DisplayOrder = 0
	g.Enabled = false
	g.Parent = player:WaitForChild("PlayerGui")
	-- four edges, each a gradient from frost white at the edge to nothing
	local edges: { { pos: UDim2, size: UDim2, rot: number } } = {
		{ pos = UDim2.fromScale(0, 0), size = UDim2.fromScale(1, 0.38), rot = 90 },
		{ pos = UDim2.fromScale(0, 0.62), size = UDim2.fromScale(1, 0.38), rot = -90 },
		{ pos = UDim2.fromScale(0, 0), size = UDim2.fromScale(0.3, 1), rot = 0 },
		{ pos = UDim2.fromScale(0.7, 0), size = UDim2.fromScale(0.3, 1), rot = 180 },
	}
	for _, e in edges do
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = Color3.fromRGB(214, 236, 255)
		f.Position = e.pos
		f.Size = e.size
		f.Parent = g
		local gr = Instance.new("UIGradient")
		gr.Rotation = e.rot
		gr.Parent = f
		table.insert(frost.edges, gr)
	end
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "KervanCold"
	tint.Enabled = false
	tint.Parent = Lighting
	frost.gui = g
	frost.tint = tint
end

local function stepFrost(dt: number, now: number)
	local body = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local hurt = if body then 1 - body.Health / math.max(body.MaxHealth, 1) else 0
	local want = if player:GetAttribute("Freezing") == true then math.clamp(0.35 + hurt, 0.35, 1) else 0
	frost.level += (want - frost.level) * math.min(dt * 1.5, 1)
	local lv = frost.level
	local on = lv > 0.01
	if frost.gui then
		frost.gui.Enabled = on
		if on then
			local edge = 1 - lv * 0.7
			for _, gr in frost.edges do
				gr.Transparency = seq({ { 0, edge }, { 1, 1 } })
			end
		end
	end
	if frost.tint then
		frost.tint.Enabled = on
		frost.tint.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(196, 222, 255), lv)
		frost.tint.Saturation = -0.35 * lv
	end
	-- a shiver once the cold has hurt you badly
	-- (only on foot: riding, RiderSync owns the camera offset)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		local shake = if lv > 0.6 and not hum.Sit and not player:GetAttribute("Sleeping") then (lv - 0.6) / 0.4 * 0.07 else 0
		if shake > 0 then
			hum.CameraOffset = Vector3.new(math.noise(now * 25, 1) * shake, math.noise(now * 25, 2) * shake, 0)
			frost.shaking = true
		elseif frost.shaking then
			frost.shaking = false
			hum.CameraOffset = Vector3.zero
		end
	end
end

-- sleep ----------------------------------------------------------------------------------------------------------

local sleepUi: { gui: ScreenGui?, shade: Frame?, sub: TextLabel?, snore: Sound? } = {}

local function wake()
	if player:GetAttribute("Sleeping") and remotes then
		remotes.Camp:FireServer("wake")
	end
end

local function buildSleep()
	local g = Instance.new("ScreenGui")
	g.Name = "KervanSleep"
	g.IgnoreGuiInset = true
	g.ResetOnSpawn = false
	g.DisplayOrder = 8
	g.Enabled = false
	g.Parent = player:WaitForChild("PlayerGui")
	local shade = W.box(g, "Shade", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Color3.fromRGB(6, 8, 18), { tr = 1, z = 1 })
	local holder = Instance.new("Frame")
	holder.Name = "Middle"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromOffset(420, 260)
	holder.Parent = g
	local sc = Instance.new("UIScale")
	sc.Parent = holder
	local function rescale()
		local cam = Workspace.CurrentCamera
		local v = cam and cam.ViewportSize or Vector2.new(1280, 720)
		sc.Scale = Scale.of(v.X, v.Y, UserInputService.TouchEnabled)
	end
	rescale()
	if Workspace.CurrentCamera then
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end
	W.image(holder, "Moon", "moon", UDim2.new(0.5, 0, 0, 34), UDim2.fromOffset(64, 64), { anchor = Vector2.new(0.5, 0.5), z = 3 })
	W.text(holder, "Title", UDim2.new(0, 0, 0, 74), UDim2.new(1, 0, 0, 48), "SLEEPING", { font = T.title, size = 44, alignX = Enum.TextXAlignment.Center, z = 3, strokeThick = 2 })
	local sub = W.text(holder, "Sub", UDim2.new(0, 0, 0, 122), UDim2.new(1, 0, 0, 28), "", { font = T.body, size = 20, color = T.sub, alignX = Enum.TextXAlignment.Center, z = 3 })
	local b = W.button(holder, "Wake", UDim2.new(0.5, 0, 0, 200), UDim2.fromOffset(220, 58), T.gold, { anchor = Vector2.new(0.5, 0.5), corner = 29, z = 4 })
	W.text(b, "Label", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), "WAKE UP", { font = T.title, size = 24, alignX = Enum.TextXAlignment.Center, z = 8, strokeThick = 1.5 })
	;(b :: TextButton).Activated:Connect(wake)
	local snore = Instance.new("Sound")
	snore.Name = "KervanSnore"
	snore.SoundId = Sounds.asset(Sounds.SNORE)
	snore.Looped = true
	snore.Volume = 0.18
	snore.Parent = g
	sleepUi.gui = g
	sleepUi.shade = shade
	sleepUi.sub = sub
	sleepUi.snore = snore
end

local function setSleeping(on: boolean)
	local g = sleepUi.gui
	if not g or not sleepUi.shade then
		return
	end
	if on then
		g.Enabled = true
		TweenService:Create(sleepUi.shade, TweenInfo.new(1.2), { BackgroundTransparency = 0.38 }):Play()
		if sleepUi.snore then
			sleepUi.snore:Play()
		end
	else
		if sleepUi.snore then
			sleepUi.snore:Stop()
		end
		local tw = TweenService:Create(sleepUi.shade, TweenInfo.new(0.6), { BackgroundTransparency = 1 })
		tw:Play()
		tw.Completed:Once(function()
			if not player:GetAttribute("Sleeping") then
				g.Enabled = false
			end
		end)
	end
end

local function stepSleep()
	if sleepUi.sub and player:GetAttribute("Sleeping") then
		local speed = num(Workspace, "NightSpeed", 1)
		local hour = num(Workspace, "Hour", 0)
		local h = math.floor(hour)
		sleepUi.sub.Text = string.format("%02d:%02d  -  the night passes %.1fx faster", h, math.floor((hour - h) * 60), speed)
	end
end

-- night eyes and jackals ----------------------------------------------------------------------------------------------

type Eyes = { model: Model, parts: { BasePart }, born: number, life: number, nextBlink: number, fade: number, gone: boolean }
local eyes: { Eyes } = {}
local EYE_MAX = 3
local nextEyes = 0
local nextHowl = 0

local function isNight(): boolean
	local h = num(Workspace, "Hour", 12)
	return h >= 19.5 or h < 5
end

local function myRoot(): BasePart?
	local ch = player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function nearLitFire(pos: Vector3): boolean
	for model in fires do
		local ash = model.PrimaryPart
		if ash and num(model, "Fuel", 0) > 0 and (ash.Position - pos).Magnitude < 24 then
			return true
		end
	end
	return false
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function groundAt(x: number, z: number, y: number): Vector3?
	local ignore: { Instance } = {}
	for _, n in { "Camels", "Camp", "Loose", "Birds" } do
		local f = Workspace:FindFirstChild(n)
		if f then
			table.insert(ignore, f)
		end
	end
	if player.Character then
		table.insert(ignore, player.Character)
	end
	rayParams.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(Vector3.new(x, y + 40, z), Vector3.new(0, -90, 0), rayParams)
	return hit and hit.Position or nil
end

local function spawnEyes(root: BasePart, now: number)
	local byFire = nearLitFire(root.Position)
	local d = if byFire then 30 + math.random() * 14 else 48 + math.random() * 30
	local a = math.random() * math.pi * 2
	local g = groundAt(root.Position.X + math.cos(a) * d, root.Position.Z + math.sin(a) * d, root.Position.Y)
	if not g then
		return
	end
	local m = Instance.new("Model")
	m.Name = "NightEyes"
	local at = g + Vector3.new(0, 1.2 + math.random() * 0.6, 0)
	local face = CFrame.lookAt(at, Vector3.new(root.Position.X, at.Y, root.Position.Z))
	local green = math.random() < 0.35
	local parts: { BasePart } = {}
	for _, side in { -1, 1 } do
		local p = Instance.new("Part")
		p.Name = "Eye"
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(0.24, 0.24, 0.24)
		p.Material = Enum.Material.Neon
		p.Color = if green then Color3.fromRGB(190, 255, 120) else Color3.fromRGB(255, 196, 70)
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Transparency = 1
		p.CFrame = face * CFrame.new(side * 0.24, 0, 0)
		p.Parent = m
		table.insert(parts, p)
	end
	m.Parent = Workspace
	table.insert(eyes, { model = m, parts = parts, born = now, life = 8 + math.random() * 12, nextBlink = now + 1.5 + math.random() * 2, fade = 0, gone = false })
end

local function stepEyes(dt: number, now: number)
	local root = myRoot()
	local night = isNight() and Config.isJourney()
	if night and root and now >= nextEyes and #eyes < EYE_MAX then
		nextEyes = now + 5 + math.random() * 9
		spawnEyes(root, now)
	end
	for i = #eyes, 1, -1 do
		local e = eyes[i]
		local close = root ~= nil and (e.parts[1].Position - root.Position).Magnitude < 22
		if not e.gone and (not night or close or now - e.born > e.life) then
			e.gone = true
			if close then
				SoundController.playAt(e.parts[1], "rustle", 0.5, 60)
			end
		end
		e.fade = math.clamp(e.fade + (if e.gone then -dt * 3 else dt * 0.6), 0, 1)
		local blink = now >= e.nextBlink and now < e.nextBlink + 0.13
		if now >= e.nextBlink + 0.13 then
			e.nextBlink = now + 1.8 + math.random() * 3
		end
		for _, p in e.parts do
			p.Transparency = if blink then 1 else 1 - e.fade * 0.95
		end
		if root and not e.gone then
			local c = (e.parts[1].Position + e.parts[2].Position) / 2
			local face = CFrame.lookAt(c, Vector3.new(root.Position.X, c.Y, root.Position.Z))
			e.parts[1].CFrame = face * CFrame.new(-0.24, 0, 0)
			e.parts[2].CFrame = face * CFrame.new(0.24, 0, 0)
		end
		if e.gone and e.fade <= 0 then
			e.model:Destroy()
			table.remove(eyes, i)
		end
	end
	if night and root and now >= nextHowl then
		nextHowl = now + 25 + math.random() * 35
		local a = math.random() * math.pi * 2
		local d = 70 + math.random() * 60
		local p = Instance.new("Part")
		p.Name = "KervanHowl"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Transparency = 1
		p.Size = Vector3.new(0.2, 0.2, 0.2)
		p.Position = root.Position + Vector3.new(math.cos(a) * d, 4, math.sin(a) * d)
		p.Parent = Workspace
		local list = Sounds.SFX.jackal :: { number }
		local s = Instance.new("Sound")
		s.SoundId = Sounds.asset(list[math.random(1, #list)])
		s.Volume = 0.75
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = 30
		s.RollOffMaxDistance = 420
		s.PlaybackSpeed = 0.92 + math.random() * 0.16
		s.Parent = p
		s:Play()
		task.delay(25, function()
			p:Destroy()
		end)
	elseif not night then
		nextHowl = math.max(nextHowl, now + 20)
	end
end

-- start ------------------------------------------------------------------------------------------------------

function CampController.start()
	remotes = Net.client()
	buildFrost()
	buildSleep()
	local function watch(folder: Instance)
		for _, c in folder:GetChildren() do
			if c:IsA("Model") and c.Name == "Campfire" then
				task.spawn(dress, c)
			end
		end
		folder.ChildAdded:Connect(function(c)
			if c:IsA("Model") and c.Name == "Campfire" then
				task.spawn(dress, c)
			end
		end)
	end
	local camp = Workspace:FindFirstChild("Camp")
	if camp then
		watch(camp)
	end
	Workspace.ChildAdded:Connect(function(c)
		if c.Name == "Camp" and c:IsA("Folder") then
			watch(c)
		end
	end)
	remotes.Camp.OnClientEvent:Connect(function(kind: string, a: any, b: any, c: any)
		onEvent(kind, a, b, c)
	end)
	player:GetAttributeChangedSignal("Sleeping"):Connect(function()
		setSleeping(player:GetAttribute("Sleeping") == true)
	end)
	-- moving wakes you: the move keys, jump, a stick push
	local WAKE_KEYS = { [Enum.KeyCode.W] = true, [Enum.KeyCode.A] = true, [Enum.KeyCode.S] = true, [Enum.KeyCode.D] = true, [Enum.KeyCode.Space] = true, [Enum.KeyCode.Up] = true, [Enum.KeyCode.Down] = true, [Enum.KeyCode.ButtonA] = true }
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not player:GetAttribute("Sleeping") then
			return
		end
		if WAKE_KEYS[input.KeyCode] then
			wake()
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if player:GetAttribute("Sleeping") and input.KeyCode == Enum.KeyCode.Thumbstick1 and input.Position.Magnitude > 0.6 then
			wake()
		end
	end)
	ContextActionService:BindAction("KervanWake", function(_, state)
		if state == Enum.UserInputState.Begin and player:GetAttribute("Sleeping") then
			wake()
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonB)
	local slow = 0
	RunService.PreRender:Connect(function(dt)
		local now = os.clock()
		stepFires(now)
		stepFrost(dt, now)
		stepEyes(dt, now)
		slow += dt
		if slow > 0.5 then
			slow = 0
			stepSleep()
		end
	end)
end

return CampController
