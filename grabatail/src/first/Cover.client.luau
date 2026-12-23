--!strict
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local PINK, CREAM, NAVY, YELLOW = Color3.fromHex("ff5fa2"), Color3.fromHex("fff4dc"), Color3.fromHex("2b2350"), Color3.fromHex("ffcf4a")

local gui = Instance.new("ScreenGui")
gui.Name = "Cover"
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = 100
gui.ResetOnSpawn = false

local bars: { Frame } = {}
for index = 1, 8 do
	local bar = Instance.new("Frame")
	bar.BorderSizePixel = 0
	bar.BackgroundColor3 = if index % 2 == 1 then PINK else CREAM
	bar.Size = UDim2.new(1 / 8, 2, 1.2, 0)
	bar.Position = UDim2.new((index - 1) / 8, -1, -0.1, 0)
	bar.Parent = gui
	bars[index] = bar
end

local sign = Instance.new("Frame")
sign.AnchorPoint = Vector2.new(0.5, 0.5)
sign.Position = UDim2.fromScale(0.5, 0.42)
sign.Size = UDim2.fromScale(0.82, 0.4)
sign.BackgroundTransparency = 1
sign.ZIndex = 5
sign.Parent = gui
local shape = Instance.new("UIAspectRatioConstraint")
shape.AspectRatio = 6.5
shape.Parent = sign

local WORD = "GRAB A TAIL"
local wide = { 1, 0.94, 1, 1, 0.6, 1, 0.6, 0.86, 1, 0.56, 0.8 }
local total = 0
for _, w in wide do
	total += w
end
local letters: { TextLabel } = {}
local strokes: { UIStroke } = {}
local spots: { number } = {}
local x = 0
for index = 1, #WORD do
	local w = wide[index]
	local letter = Instance.new("TextLabel")
	letter.BackgroundTransparency = 1
	letter.AnchorPoint = Vector2.new(0.5, 0.5)
	letter.Size = UDim2.fromScale(w / total * 1.5, 1)
	letter.Font = Enum.Font.FredokaOne
	letter.TextScaled = true
	letter.Text = string.sub(WORD, index, index)
	letter.TextColor3 = if index > 7 then YELLOW else Color3.new(1, 1, 1)
	letter.ZIndex = 6
	local stroke = Instance.new("UIStroke")
	stroke.Color = NAVY
	stroke.Thickness = 7
	strokes[index] = stroke
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = letter
	letter.Parent = sign
	letters[index] = letter
	spots[index] = (x + w / 2) / total
	x += w
end

local track = Instance.new("Frame")
track.AnchorPoint = Vector2.new(0.5, 0.5)
track.Position = UDim2.fromScale(0.5, 0.78)
track.Size = UDim2.new(0.3, 0, 0, 18)
track.BorderSizePixel = 0
track.BackgroundColor3 = NAVY
track.ZIndex = 5
track.Parent = gui
local fill = Instance.new("Frame")
fill.BorderSizePixel = 0
fill.BackgroundColor3 = YELLOW
fill.Position = UDim2.fromOffset(4, 4)
fill.Size = UDim2.new(0.06, -8, 1, -8)
fill.ZIndex = 6
fill.Parent = track
for _, item in { track, fill } do
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = item
end

local runner = Instance.new("ImageLabel")
runner.BackgroundTransparency = 1
runner.AnchorPoint = Vector2.new(0.5, 0.86)
runner.Size = UDim2.fromOffset(90, 90)
runner.Image = "rbxassetid://112671157169675"
runner.ImageRectOffset = Vector2.new(408, 0)
runner.ImageRectSize = Vector2.new(-204, 204)
runner.ZIndex = 8
runner.Parent = track

gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local function loaded(): number
	local value = player:GetAttribute("Loaded")
	return if type(value) == "number" then value else 0
end

local started = os.clock()
local shown = 0.06
local loop
loop = RunService.PreRender:Connect(function(dt)
	local t = os.clock() - started
	local camera = Workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local tall = math.min(view.X * 0.82 / 6.5, view.Y * 0.4)
	runner.Size = UDim2.fromOffset(tall * 0.62, tall * 0.62)
	for index, letter in letters do
		local wave = math.sin(t * 5 - index * 0.5)
		letter.Position = UDim2.fromScale(spots[index], 0.5 - math.max(0, wave) * 0.12)
		letter.Rotation = wave * 4
		strokes[index].Thickness = math.max(3, tall * 0.05)
	end
	shown += (math.max(loaded(), math.min(t * 0.04, 0.4)) - shown) * math.min(1, dt * 6)
	fill.Size = UDim2.new(math.clamp(shown, 0.06, 1), -8, 1, -8)
	runner.Position = UDim2.new(math.clamp(shown, 0.06, 1), 0, 0.2, -math.abs(math.sin(t * 9)) * 10)
	runner.Rotation = math.sin(t * 18) * 7
end)

while loaded() < 1 and os.clock() - started < 25 do
	task.wait(0.05)
end
task.wait(0.15)
track.Visible = false
TweenService:Create(sign, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Position = UDim2.fromScale(0.5, -0.4) }):Play()
for index, bar in bars do
	TweenService:Create(bar, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.12 + (index % 2) * 0.07), { Position = UDim2.new((index - 1) / 8, -1, 1.15, 0) }):Play()
end
task.wait(0.8)
loop:Disconnect()
gui:Destroy()
