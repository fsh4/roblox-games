--!strict
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Pictures: { [string]: string } = require(script.Parent:WaitForChild("Pictures")) :: any
local player = Players.LocalPlayer
local INK, WHITE = Color3.fromHex("14202e"), Color3.new(1, 1, 1)
local TOP, LOW = Color3.fromHex("45b5ff"), Color3.fromHex("2a78e4")
local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local TILE, DRIFT = 150, 14
local SKIP, LAST = 5, 90
local SETTLE, FRAMES, FADE = 0.15, 6, 0.3
local POP, SWAY = 0.35, 1.2

local function make(class: string, props: { [string]: any }): any
	local item = Instance.new(class)
	for key, value in props do
		(item :: any)[key] = value
	end
	return item
end

local gui = make("ScreenGui", { Name = "Cover", IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 100, ResetOnSpawn = false })
local stage = make("Frame", { Name = "Stage", Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = WHITE, Active = true, Parent = gui })
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(TOP, LOW), Parent = stage })
local paws = make("ImageLabel", { Name = "Paws", BackgroundTransparency = 1, Image = Pictures.CoverTile, ImageTransparency = 0.9, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(TILE, TILE), Size = UDim2.new(1, TILE, 1, TILE), Parent = stage })
local logo = make("ImageLabel", { Name = "Logo", BackgroundTransparency = 1, Image = Pictures.Logo, ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.41), Parent = stage })
local track = make("Frame", { Name = "Track", BorderSizePixel = 0, BackgroundColor3 = INK, BackgroundTransparency = 0.55, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.76), Parent = stage })
make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = track })
local fill = make("Frame", { Name = "Fill", BorderSizePixel = 0, BackgroundColor3 = Color3.fromHex("ffcf33"), Parent = track })
make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = fill })
local label = make("TextLabel", { Name = "Status", BackgroundTransparency = 1, FontFace = FONT, TextColor3 = WHITE, Text = "Loading", AnchorPoint = Vector2.new(0.5, 0), Parent = stage })
local skip = make("TextButton", { Name = "Skip", Visible = false, AutoButtonColor = true, BorderSizePixel = 0, BackgroundColor3 = INK, BackgroundTransparency = 0.55, FontFace = FONT, TextColor3 = WHITE, Text = "Skip", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -28, 1, -24), Parent = stage })
make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = skip })
local labelCap, skipCap = make("UITextSizeConstraint", { Parent = label }), make("UITextSizeConstraint", { Parent = skip })
gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()
task.spawn(function()
	pcall(function()
		ContentProvider:PreloadAsync({ logo, paws })
	end)
end)

local started, shown = os.clock(), 0
local asked: number?
local ready: number?

local function loaded(): number
	local value = player:GetAttribute("Loaded")
	return if type(value) == "number" then value else 0
end

local function standing(): boolean
	local character = player.Character
	local root = character and character.Parent and character:FindFirstChild("HumanoidRootPart")
	local camera = Workspace.CurrentCamera
	return root ~= nil and camera ~= nil and (camera.CFrame.Position - (root :: BasePart).CFrame.Position).Magnitude < 200
end

local function leave()
	if skip.Visible then
		player:SetAttribute("Skip", true)
	end
end
skip.Activated:Connect(leave)
local keys = UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonA then
		leave()
	end
end)

local running = RunService.PreRender:Connect(function(dt)
	local t = os.clock() - started
	local view = gui.AbsoluteSize
	local w, h = view.X, view.Y
	if h < 1 then
		return
	end
	local value = loaded()
	if value >= 0.2 then
		asked = asked or os.clock()
	end
	shown += (math.max(value, math.min(t * 0.02, 0.1)) - shown) * math.min(1, dt * 7)
	if logo.IsLoaded then
		ready = ready or t
	end
	local age = if ready then math.min(1, (t - ready) / POP) else 0
	local grown = 1 - (1 - age) ^ 3 * math.cos(age * 5) * 0.35
	local wide = math.min(w * 0.54, h * 1.2) * grown
	logo.Size = UDim2.fromOffset(wide, wide * 0.45)
	logo.ImageTransparency = 1 - age
	logo.Rotation = math.sin(t * 1.5) * SWAY
	logo.Position = UDim2.new(0.5, 0, 0.41, math.sin(t * 2.1) * h * 0.006)
	local bar, tall = math.min(w * 0.4, h * 0.85), math.max(10, h * 0.022)
	track.Size = UDim2.fromOffset(bar, tall)
	fill.Size = UDim2.new(0, math.max(tall, bar * shown), 1, 0)
	label.TextSize = math.floor(math.max(16, h * 0.034))
	labelCap.MaxTextSize = label.TextSize
	label.Size = UDim2.fromOffset(bar, label.TextSize * 1.2)
	label.Position = UDim2.new(0.5, 0, 0.76, tall * 1.3)
	label.Text = "Loading " .. math.floor(shown * 100 + 0.5) .. "%"
	skip.TextSize = math.floor(math.max(16, h * 0.032))
	skipCap.MaxTextSize = skip.TextSize
	skip.Size = UDim2.fromOffset(math.max(88, skip.TextSize * 4), math.max(44, skip.TextSize * 1.9))
	skip.Visible = asked ~= nil and value < 1 and os.clock() - asked > SKIP
	local slide = (t * DRIFT) % TILE
	paws.Position = UDim2.fromOffset(slide - TILE, slide - TILE)
end)

while not (loaded() >= 1 and standing()) and os.clock() - started < LAST do
	task.wait(0.05)
end
keys:Disconnect()
local calm = os.clock()
for _ = 1, FRAMES do
	RunService.PreRender:Wait()
end
while os.clock() - calm < SETTLE do
	RunService.PreRender:Wait()
end
local go = os.clock()
skip.Visible = false
running:Disconnect()
while os.clock() - go < FADE do
	local mix = (os.clock() - go) / FADE
	stage.BackgroundTransparency = mix
	paws.ImageTransparency = 0.9 + mix * 0.1
	logo.ImageTransparency = math.max(logo.ImageTransparency, mix)
	track.BackgroundTransparency = 0.55 + mix * 0.45
	fill.BackgroundTransparency = mix
	label.TextTransparency = mix
	RunService.PreRender:Wait()
end
gui:Destroy()
