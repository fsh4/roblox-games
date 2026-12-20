-- v36 the end of the road, on this screen. v49: while the city gate is shut a small pill under the top bar shows the
-- wave (and how many are left, or when the next comes); each time the doors give, a thud and a puff of dust at the
-- gate; when it opens, fireworks go up over the walls and the fountain until the summary shows (GateService runs it)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Journey = require(Shared.Journey)
local T = require(Shared.Ui.Theme)
local W = require(Shared.Ui.Widgets)
local SoundController = require(script.Parent.SoundController)
local Dust = require(script.Parent.Dust)

local CityController = {}

local player = Players.LocalPlayer
local COLOURS = {
	Color3.fromRGB(255, 204, 64),
	Color3.fromRGB(240, 80, 60),
	Color3.fromRGB(80, 210, 220),
	Color3.fromRGB(120, 150, 255),
	Color3.fromRGB(255, 250, 235),
	Color3.fromRGB(120, 230, 120),
}

local banner, waveLabel, infoLabel

local function buildBanner()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Siege"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 4
	gui.Enabled = false
	local box = W.glass(gui, "Pill", UDim2.new(0.5, 0, 0, 76), UDim2.new(0, 230, 0, 34), { anchor = Vector2.new(0.5, 0), corner = 17, z = 2, tr = 0.3 })
	waveLabel = W.text(box, "Wave", UDim2.new(0, 14, 0, 0), UDim2.new(0, 96, 1, 0), "WAVE 1/4", { font = T.title, size = 18, color = T.gold, z = 3, stroke = false })
	infoLabel = W.text(box, "Info", UDim2.new(0, 110, 0, 0), UDim2.new(1, -122, 1, 0), "", { font = T.body, size = 16, color = T.cream, alignX = Enum.TextXAlignment.Right, z = 3, stroke = false })
	gui.Parent = player:WaitForChild("PlayerGui")
	banner = gui
end

-- "WAVE 2/4", "3 left" / "next in 7"
function CityController.pillText(wave: number, waves: number, left: number, nextIn: number?): (string, string)
	if nextIn then
		return if wave == 0 then "GET READY" else string.format("WAVE %d/%d", wave, waves), string.format("next in %d", math.max(0, math.ceil(nextIn)))
	end
	return string.format("WAVE %d/%d", wave, waves), if left == 1 then "1 left" else string.format("%d left", left)
end

local function city(): Model?
	local sites = Workspace:FindFirstChild("Journey")
	sites = sites and sites:FindFirstChild("Sites")
	if not sites then
		return nil
	end
	for _, m in sites:GetChildren() do
		if m:GetAttribute("Kind") == "City" then
			return m :: Model
		end
	end
	return nil
end

-- one rocket: a glowing spark climbs with a trail, then bursts into a coloured shower with a flash and a bang
local function rocket(from: Vector3)
	local col = COLOURS[math.random(1, #COLOURS)]
	local p = Instance.new("Part")
	p.Name = "Rocket"
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(0.6, 0.6, 0.6)
	p.Material = Enum.Material.Neon
	p.Color = col
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.CFrame = CFrame.new(from)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.3, 0)
	a0.Parent = p
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.3, 0)
	a1.Parent = p
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.5
	trail.LightEmission = 1
	trail.Color = ColorSequence.new(col)
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.Parent = p
	p.Parent = Workspace
	local up = math.random(32, 52)
	local to = from + Vector3.new(math.random(-8, 8), up, math.random(-8, 8))
	local rise = 0.9 + math.random() * 0.4
	TweenService:Create(p, TweenInfo.new(rise, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(to) }):Play()
	task.delay(rise, function()
		p.Transparency = 1
		trail.Enabled = false
		local burst = Instance.new("ParticleEmitter")
		burst.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		burst.Color = ColorSequence.new(col, COLOURS[math.random(1, #COLOURS)])
		burst.LightEmission = 1
		burst.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 0) })
		burst.Transparency = NumberSequence.new(0, 1)
		burst.Lifetime = NumberRange.new(1.1, 1.8)
		burst.Speed = NumberRange.new(18, 26)
		burst.SpreadAngle = Vector2.new(180, 180)
		burst.Acceleration = Vector3.new(0, -14, 0)
		burst.Drag = 1.6
		burst.Rate = 0
		burst.Parent = a0
		burst:Emit(70)
		local light = Instance.new("PointLight")
		light.Color = col
		light.Range = 40
		light.Brightness = 4
		light.Parent = p
		TweenService:Create(light, TweenInfo.new(0.8), { Brightness = 0 }):Play()
		SoundController.playAt(p, "shot", 0.5, 260, 1.7)
		task.delay(0.15, function()
			SoundController.playAt(p, "sparkle", 0.4, 200, 0.8)
		end)
		task.delay(2.2, function()
			p:Destroy()
		end)
	end)
end

local function fireworks(seconds: number)
	local m = city()
	if not m then
		return
	end
	local spots = {}
	for _, d in m:GetChildren() do
		if d:IsA("BasePart") and d.Name == "Firework" then
			table.insert(spots, d.Position)
		end
	end
	if #spots == 0 then
		return
	end
	SoundController.play("achieve", 0.7)
	local stop = os.clock() + seconds
	task.spawn(function()
		while os.clock() < stop do
			local at = spots[math.random(1, #spots)]
			rocket(at)
			if math.random() < 0.35 then
				task.delay(0.15, rocket, spots[math.random(1, #spots)])
			end
			task.wait(0.35 + math.random() * 0.5)
		end
	end)
end

function CityController.start()
	if not Config.isJourney() then
		return
	end
	buildBanner()
	local last = Workspace:GetAttribute("CaravanState")
	local function changed()
		local state = Workspace:GetAttribute("CaravanState")
		if state == last then
			return
		end
		last = state
		if state == "Arrived" then
			fireworks(Journey.SIEGE.party + 6)
		end
	end
	Workspace:GetAttributeChangedSignal("CaravanState"):Connect(changed)
	Workspace:GetAttributeChangedSignal("GateCreak"):Connect(function()
		local m = city()
		if not m then
			return
		end
		local cam = Workspace.CurrentCamera
		for _, d in m:GetChildren() do
			if d:IsA("BasePart") and d.Name == "GateDoor" then
				SoundController.playAt(d, "thud", 1, 160, 0.55)
				Dust.burst(d.Position - Vector3.new(0, d.Size.Y / 2 - 1, 0), 2)
			end
		end
		local gate = m:FindFirstChild("GateDoor") :: BasePart?
		if cam and gate and (cam.CFrame.Position - gate.Position).Magnitude < 120 then
			task.spawn(function()
				for i = 1, 8 do
					local k = (8 - i) / 8
					cam.CFrame *= CFrame.Angles(math.rad((math.random() - 0.5) * 0.8 * k), math.rad((math.random() - 0.5) * 0.8 * k), 0)
					RunService.RenderStepped:Wait()
				end
			end)
		end
	end)
	RunService.Heartbeat:Connect(function()
		local on = Workspace:GetAttribute("SiegeOn") == true and Workspace:GetAttribute("CaravanState") == "Siege"
		if banner.Enabled ~= on then
			banner.Enabled = on
		end
		if on then
			local nextAt = Workspace:GetAttribute("SiegeNext")
			local a, b = CityController.pillText(Workspace:GetAttribute("SiegeWave") or 0, Workspace:GetAttribute("SiegeWaves") or 4, Workspace:GetAttribute("SiegeLeft") or 0, if nextAt then nextAt - Workspace:GetServerTimeNow() else nil)
			if waveLabel.Text ~= a then
				waveLabel.Text = a
			end
			if infoLabel.Text ~= b then
				infoLabel.Text = b
			end
		end
	end)
end

return CityController
