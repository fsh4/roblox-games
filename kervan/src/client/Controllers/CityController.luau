-- v36 the end of the road, on this screen: while the city gate is shut a banner counts down the siege; when it
-- opens, fireworks go up over the walls and the fountain until the summary shows (GateService runs the rest)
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

-- "1:05"
function CityController.clock(s: number): string
	s = math.max(0, math.ceil(s))
	return string.format("%d:%02d", s // 60, s % 60)
end

local banner, timeLabel

local function buildBanner()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Siege"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 4
	gui.Enabled = false
	local box = W.box(gui, "Box", UDim2.new(0.5, 0, 0, 96), UDim2.new(0, 300, 0, 74), T.ink, { anchor = Vector2.new(0.5, 0), corner = 14, tr = 0.35, z = 2 })
	W.text(box, "Title", UDim2.new(0, 0, 0, 6), UDim2.new(1, 0, 0, 26), "HOLD THE GATE", { font = T.title, size = 24, color = T.gold, alignX = Enum.TextXAlignment.Center, z = 3 })
	timeLabel = W.text(box, "Time", UDim2.new(0, 0, 0, 34), UDim2.new(1, 0, 0, 34), "2:30", { font = T.title, size = 32, alignX = Enum.TextXAlignment.Center, z = 3 })
	gui.Parent = player:WaitForChild("PlayerGui")
	banner = gui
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
	RunService.Heartbeat:Connect(function()
		local at = Workspace:GetAttribute("SiegeEnd")
		local on = at ~= nil and Workspace:GetAttribute("CaravanState") == "Siege"
		if banner.Enabled ~= on then
			banner.Enabled = on
		end
		if on then
			local text = CityController.clock(at - Workspace:GetServerTimeNow())
			if timeLabel.Text ~= text then
				timeLabel.Text = text
			end
		end
	end)
end

return CityController
