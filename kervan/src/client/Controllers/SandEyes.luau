--!strict
-- What a sandstorm does to you out in the open: the wind shoves you downwind (harder in gusts, never through a
-- wall), sand rims the screen and streaks across it, your eyes narrow into the wind and now and then a gust throws
-- grit in them (a quick squeeze and a blur). Under a roof none of this happens.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Weather = require(Shared.Weather)
local Sound = require(script.Parent:WaitForChild("SoundController"))

local SandEyes = {}

local player = Players.LocalPlayer
local SAND = Color3.fromRGB(196, 150, 92)
local LID = Color3.fromRGB(34, 22, 12)
local GRAINS = 46

type Grain = { f: Frame, x: number, y: number, v: number, s: number }

local gui: ScreenGui? = nil
local rim: { Frame } = {}
local lids: { Frame } = {}
local grains: { Grain } = {}
local blur: BlurEffect? = nil
local rng = Random.new()
local sting = 0
local nextSting = 5
local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude

local function frame(parent: Instance, props: { [string]: any }): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	for k, v in props do
		(f :: any)[k] = v
	end
	f.Parent = parent
	return f
end

local function gradient(f: Frame, rot: number, from: number)
	local g = Instance.new("UIGradient")
	g.Rotation = rot
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, from), NumberSequenceKeypoint.new(1, 1) })
	g.Parent = f
end

local function build()
	local g = Instance.new("ScreenGui")
	g.Name = "KervanSand"
	g.IgnoreGuiInset = true
	g.ScreenInsets = Enum.ScreenInsets.None
	g.ResetOnSpawn = false
	g.DisplayOrder = 2
	g.Enabled = false
	g.Parent = player:WaitForChild("PlayerGui")
	gui = g
	local edges: { { any } } = {
		{ Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.3), 90 },
		{ Vector2.new(0, 1), UDim2.fromScale(0, 1), UDim2.fromScale(1, 0.3), -90 },
		{ Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.fromScale(0.22, 1), 0 },
		{ Vector2.new(1, 0), UDim2.fromScale(1, 0), UDim2.fromScale(0.22, 1), 180 },
	}
	for _, e in edges do
		local f = frame(g, { AnchorPoint = e[1], Position = e[2], Size = e[3], BackgroundColor3 = SAND, BackgroundTransparency = 1 })
		gradient(f, e[4], 0)
		table.insert(rim, f)
	end
	for i = 1, GRAINS do
		local s = rng:NextNumber(2, 5)
		local f = frame(g, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s * 3, s), BackgroundColor3 = SAND:Lerp(Color3.new(1, 0.95, 0.85), rng:NextNumber(0, 0.4)), BackgroundTransparency = 1 })
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = f
		table.insert(grains, { f = f, x = rng:NextNumber(), y = rng:NextNumber(), v = rng:NextNumber(0.5, 1.4), s = s })
	end
	local top = frame(g, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 0), Size = UDim2.fromScale(1, 0.6), BackgroundColor3 = LID })
	local bottom = frame(g, { AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.6), BackgroundColor3 = LID })
	for _, f in { top, bottom } do
		local gr = Instance.new("UIGradient")
		gr.Rotation = if f == top then 90 else -90
		gr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.8, 0.15), NumberSequenceKeypoint.new(1, 0) })
		gr.Parent = f
	end
	lids = { top, bottom }
	local b = Instance.new("BlurEffect")
	b.Name = "KervanSandBlur"
	b.Size = 0
	b.Parent = Lighting
	blur = b
end

-- how far the lids close (0 open .. 1 shut): a squint into the wind, a hard squeeze when grit hits
function SandEyes.squint(exposure: number, grit: number): number
	return math.clamp(exposure * 0.16 + grit * 0.42, 0, 0.6)
end

-- the shove for one frame, or zero when riding, seated, in the air or against a wall
local function push(dt: number, storm: number, gust: number)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) or hum.Health <= 0 or hum.SeatPart or hum.Sit or root.Anchored or hum.FloorMaterial == Enum.Material.Air then
		return
	end
	local step = Weather.WIND * Weather.PUSH * storm * gust * dt
	wallParams.FilterDescendantsInstances = { char :: Model }
	if Workspace:Raycast(root.Position, Weather.WIND * 2.6, wallParams) then
		return
	end
	root.CFrame += step
end

function SandEyes.step(dt: number, storm: number, enabled: boolean)
	if not gui then
		build()
	end
	local g = gui :: ScreenGui
	local cam = Workspace.CurrentCamera
	local sheltered = player:GetAttribute("Sheltered") == true
	local t = os.clock()
	local gust = 0.6 + (Weather.GUST - 0.6) * math.clamp(math.noise(t * 0.4, 7.3) * 1.6 + 0.35, 0, 1)
	if storm > 0.02 and not sheltered then
		push(dt, storm, gust)
	end
	local exposure = if enabled then Weather.exposure(storm, sheltered, cam.CFrame.LookVector) else 0
	local goggled = player:GetAttribute("Goggled") == true
	if exposure > 0.25 and not goggled then
		nextSting -= dt * exposure * (0.6 + gust * 0.4)
		if nextSting <= 0 then
			nextSting = rng:NextNumber(4, 9)
			sting = 1
			Sound.play("gust", 0.55, 0.9 + rng:NextNumber() * 0.2)
		end
	end
	sting = math.max(0, sting - dt * 1.4)
	g.Enabled = exposure > 0.01 or sting > 0.01
	local b = blur
	if b then
		b.Size = if goggled then 0 else exposure * 3 + sting * 10
	end
	if not g.Enabled then
		return
	end
	for _, f in rim do
		f.BackgroundTransparency = 1 - math.clamp(exposure * (0.45 + 0.2 * gust), 0, 0.8)
	end
	local lid = if goggled then 0 else SandEyes.squint(exposure, sting)
	lids[1].Position = UDim2.fromScale(0, lid)
	lids[2].Position = UDim2.fromScale(0, 1 - lid)
	local right = cam.CFrame.RightVector
	local side = Vector3.new(right.X, 0, right.Z)
	local across = if side.Magnitude > 1e-3 then side.Unit:Dot(Weather.WIND) else 0
	local dir = if math.abs(across) < 0.25 then (if across < 0 then -0.25 else 0.25) else across
	for _, gr in grains do
		gr.x += dir * gr.v * dt * (0.9 + gust) * 1.2
		gr.y += gr.v * dt * 0.08
		if gr.x > 1.05 or gr.x < -0.05 or gr.y > 1.05 then
			gr.x = if dir > 0 then -0.04 else 1.04
			gr.y = rng:NextNumber(0, 1)
		end
		gr.f.Position = UDim2.fromScale(gr.x, gr.y)
		gr.f.Rotation = if dir > 0 then 4 else -4
		gr.f.BackgroundTransparency = 1 - math.clamp(exposure * 0.75, 0, 0.7)
	end
end

return SandEyes
