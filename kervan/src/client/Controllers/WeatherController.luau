--!strict
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Sounds = require(Shared.Sounds)
local Weather = require(Shared.Weather)
local Sound = require(script.Parent:WaitForChild("SoundController"))
local SandEyes = require(script.Parent:WaitForChild("SandEyes"))

local WeatherController = {}

local SAND = Color3.fromRGB(222, 184, 128)
local rng = Random.new()

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Enabled = true
	e.Rate = 0
	e.LightEmission = 0
	e.LockedToPart = false
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

-- the box that rides with the camera and carries the sand and rain emitters
local function makeRig(): (Part, { [string]: ParticleEmitter })
	local p = Instance.new("Part")
	p.Name = "WeatherRig"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(90, 30, 90)
	p.Parent = Workspace.CurrentCamera
	local e = {}
	e.grains = emitter(p, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(SAND),
		Size = NumberSequence.new(0.18),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.2), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(1.2, 2),
		Speed = NumberRange.new(55, 80),
		SpreadAngle = Vector2.new(12, 6),
		EmissionDirection = Enum.NormalId.Right,
		Squash = NumberSequence.new(-1.4),
	})
	e.sheets = emitter(p, {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(SAND),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 12), NumberSequenceKeypoint.new(1, 22) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(2.5, 4),
		Speed = NumberRange.new(30, 45),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-30, 30),
		EmissionDirection = Enum.NormalId.Right,
	})
	e.rain = emitter(p, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(200, 214, 236)),
		Size = NumberSequence.new(0.12),
		Transparency = NumberSequence.new(0.35),
		Lifetime = NumberRange.new(0.6, 0.9),
		Speed = NumberRange.new(90, 110),
		Acceleration = Vector3.new(0, -30, 0),
		EmissionDirection = Enum.NormalId.Bottom,
		Squash = NumberSequence.new(-2.6),
	})
	e.wisps = emitter(p, {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(SAND:Lerp(Color3.new(1, 1, 1), 0.1)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 9) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.45), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(1.6, 2.6),
		Speed = NumberRange.new(45, 65),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-60, 60),
		SpreadAngle = Vector2.new(4, 2),
		EmissionDirection = Enum.NormalId.Right,
		Squash = NumberSequence.new(-0.6),
	})
	return p, e
end

local flash: ColorCorrectionEffect? = nil

local function bolt(pos: Vector3, seed: number)
	local r = Random.new(seed)
	local folder = Instance.new("Folder")
	folder.Name = "Bolt"
	folder.Parent = Workspace
	local function segment(a: Vector3, b: Vector3, w: number)
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = Color3.fromRGB(226, 232, 255)
		part.Size = Vector3.new(w, w, (b - a).Magnitude)
		part.CFrame = CFrame.lookAt((a + b) / 2, b)
		part.Parent = folder
	end
	local top = pos + Vector3.new(r:NextNumber(-30, 30), 300, r:NextNumber(-30, 30))
	local n = 12
	local prev = top
	for i = 1, n do
		local t = i / n
		local p = top:Lerp(pos, t) + (if i < n then Vector3.new(r:NextNumber(-14, 14), 0, r:NextNumber(-14, 14)) else Vector3.zero)
		segment(prev, p, 1.6 - t * 0.6)
		if i > 2 and i < n - 2 and r:NextNumber() < 0.3 then
			local side = p + Vector3.new(r:NextNumber(-40, 40), -r:NextNumber(20, 50), r:NextNumber(-40, 40))
			segment(p, side, 0.6)
		end
		prev = p
	end
	local light = Instance.new("PointLight")
	light.Range = 60
	light.Brightness = 8
	light.Color = Color3.fromRGB(210, 220, 255)
	local first = folder:FindFirstChildOfClass("Part")
	if first then
		light.Parent = first
	end
	task.delay(0.08, function()
		for _, d in folder:GetChildren() do
			if d:IsA("BasePart") then
				d.Transparency = 0.6
			end
		end
	end)
	task.delay(0.14, function()
		for _, d in folder:GetChildren() do
			if d:IsA("BasePart") then
				d.Transparency = 0
			end
		end
	end)
	task.delay(0.35, function()
		folder:Destroy()
	end)
end

local function strike(pos: Vector3, seed: number)
	bolt(pos, seed)
	local cam = Workspace.CurrentCamera
	local dist = (cam.CFrame.Position - pos).Magnitude
	local f = flash
	if f then
		f.Brightness = math.clamp(0.9 - dist / 700, 0.15, 0.7)
		TweenService:Create(f, TweenInfo.new(0.45), { Brightness = 0 }):Play()
	end
	task.delay(math.clamp(dist / 700, 0.1, 2.2), function()
		Sound.play("strike", math.clamp(1 - dist / 600, 0.25, 0.9), 0.9 + rng:NextNumber() * 0.15)
		local list = Sounds.WEATHER.rumble
		local s = Instance.new("Sound")
		s.SoundId = Sounds.asset(list[1].id)
		s.Volume = math.clamp(0.7 - dist / 900, 0.2, 0.6)
		s.TimePosition = rng:NextNumber(0, 40)
		s.SoundGroup = SoundService:FindFirstChild("KervanSfx") :: SoundGroup?
		s.Parent = SoundService
		s:Play()
		TweenService:Create(s, TweenInfo.new(7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 0 }):Play()
		task.delay(7.2, function()
			s:Destroy()
		end)
	end)
end
WeatherController.strike = strike

function WeatherController.start()
	if Workspace:GetAttribute("Mode") ~= "Journey" then
		return
	end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "WeatherFlash"
	cc.Brightness = 0
	cc.Parent = Lighting
	flash = cc
	local rig, e = makeRig()
	local ground = Instance.new("Part")
	ground.Name = "WeatherGround"
	ground.Anchored = true
	ground.CanCollide = false
	ground.CanQuery = false
	ground.CanTouch = false
	ground.Transparency = 1
	ground.Size = Vector3.new(4, 1, 90)
	ground.Parent = Workspace.CurrentCamera
	e.wisps.Parent = ground
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "SandTint"
	tint.Parent = Lighting
	local beds: { [string]: { Sound } } = {
		Sandstorm = Sound.bed(Sounds.WEATHER.storm),
		Rain = Sound.bed(Sounds.WEATHER.rain),
		Storm = Sound.bed(Sounds.WEATHER.rumble),
	}
	local muffles: { EqualizerSoundEffect } = {}
	for _, s in beds.Sandstorm do
		local eq = Instance.new("EqualizerSoundEffect")
		eq.LowGain = 0
		eq.MidGain = 0
		eq.HighGain = 0
		eq.Parent = s
		table.insert(muffles, eq)
	end
	local indoor = 0
	local remotes = Net.client()
	remotes.Weather.OnClientEvent:Connect(function(kind, pos, seed)
		if kind == "strike" and typeof(pos) == "Vector3" then
			strike(pos, tonumber(seed) or 1)
		end
	end)
	local shown = 0
	local groundY = 0
	local probe = RaycastParams.new()
	probe.FilterType = Enum.RaycastFilterType.Include
	local journey = Workspace:WaitForChild("Journey", 30)
	local floor = journey and journey:WaitForChild("Floor", 30)
	probe.FilterDescendantsInstances = if floor then { floor } else { Workspace.Terrain }
	RunService.PreRender:Connect(function(dt)
		local cam = Workspace.CurrentCamera
		local kind: string = tostring(Workspace:GetAttribute("Weather") or "Clear")
		local lv: number = tonumber(Workspace:GetAttribute("WeatherLevel")) or 0
		shown += (lv - shown) * math.clamp(dt * 0.8, 0, 1)
		local wind = Weather.WIND
		local camPos = cam.CFrame.Position
		local look = cam.CFrame.LookVector
		local mid = camPos + Vector3.new(look.X, 0, look.Z) * 18
		rig.CFrame = CFrame.fromMatrix(mid - wind * 40 + Vector3.new(0, 4, 0), wind, Vector3.yAxis)
		local hit = Workspace:Raycast(mid + Vector3.new(0, 60, 0), Vector3.new(0, -200, 0), probe)
		if hit then
			groundY = hit.Position.Y
		end
		ground.CFrame = CFrame.fromMatrix(Vector3.new(mid.X, groundY + 0.8, mid.Z) - wind * 40, wind, Vector3.yAxis)
		local storm = if kind == "Sandstorm" then shown else 0
		local wet = if kind == "Rain" then shown else 0
		local t = os.clock()
		local gust = 0.7 + 0.3 * math.clamp(math.noise(t * 0.35, 3.1) * 2 + 0.5, 0, 1)
		local me = game:GetService("Players").LocalPlayer
		indoor += ((if me:GetAttribute("Sheltered") == true then 1 else 0) - indoor) * math.clamp(dt * 2, 0, 1)
		local fx = me:GetAttribute("StormFx") ~= false
		local open = 1 - 0.7 * indoor
		e.grains.Rate = 1400 * storm * gust * open
		e.sheets.Rate = 44 * storm * gust * open
		e.wisps.Rate = 120 * storm * gust * open
		SandEyes.step(dt, storm, fx)
		for _, eq in muffles do
			eq.HighGain = -28 * indoor
			eq.MidGain = -9 * indoor
			eq.LowGain = 2 * indoor
		end
		e.rain.Rate = 1400 * wet
		e.rain.EmissionDirection = Enum.NormalId.Bottom
		tint.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(255, 222, 176), storm * 0.8)
		tint.Saturation = -0.18 * storm
		tint.Contrast = -0.08 * storm
		tint.Brightness = 0.03 * storm * gust
		for name, bed in beds do
			Sound.fade(bed, if name == kind then shown * (if name == "Sandstorm" then 0.6 + 0.4 * gust - 0.3 * indoor else 1) else 0, dt)
		end
	end)
end

return WeatherController
