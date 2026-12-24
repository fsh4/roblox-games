--!strict
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Pictures: { [string]: string } = require(script.Parent:WaitForChild("Pictures")) :: any
local player = Players.LocalPlayer
local INK, CREAM, ORANGE = Color3.fromHex("000000"), Color3.fromHex("fff1d6"), Color3.fromHex("ff8a2a")
local SKY, HAZE, ROAD, DUST = Color3.fromHex("a9e6ff"), Color3.fromHex("d8f4ff"), Color3.fromHex("d0a566"), Color3.fromHex("fff0cd")
local STRIPES = 15
local SHAPE = 2340 / 1080
local FEET = { { 0.393, 0.95, 0.062 }, { 0.541, 0.955, 0.056 }, { 0.287, 0.9, 0.045 }, { 0.656, 0.9, 0.045 }, { 0.475, 0.97, 0.041 }, { 0.188, 0.93, 0.037 }, { 0.804, 0.94, 0.037 } }
local TIPS = {
	"Leap to a rarer animal before your grip runs out",
	"The animal you hold last comes home with you",
	"Animals in your pen earn coins, even while you ride",
	"Press Home to bring your catch back safely",
	"The farther you ride, the luckier your crate",
	"Wear your best tails: worn tails give extra grip",
}

local function make(class: string, props: { [string]: any }): any
	local item = Instance.new(class)
	for key, value in props do
		(item :: any)[key] = value
	end
	return item
end

local gui = make("ScreenGui", { Name = "Cover", IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 100, ResetOnSpawn = false })
local sky = make("Frame", { Name = "Sky", Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), Parent = gui })
make("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, SKY), ColorSequenceKeypoint.new(0.66, HAZE), ColorSequenceKeypoint.new(0.67, ROAD), ColorSequenceKeypoint.new(1, ROAD) }), Parent = sky })

local function layer(name: string, z: number, parts: { { any } }): Frame
	local frame = make("Frame", { Name = name, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), ZIndex = z, Parent = gui })
	for _, part in parts do
		make("ImageLabel", { Name = part[1], BackgroundTransparency = 1, ImageTransparency = 1, Image = Pictures[part[1]] or "", Position = part[2], Size = part[3], ZIndex = z, Parent = frame })
	end
	return frame
end

local back = layer("Back", 2, { { "CoverBack", UDim2.new(), UDim2.fromScale(1, 1) } })
local herd = layer("Herd", 4, { { "CoverL", UDim2.new(), UDim2.new(0.5, 1, 1, 0) }, { "CoverR", UDim2.fromScale(0.5, 0), UDim2.fromScale(0.5, 1) } })
local logo = make("ImageLabel", { Name = "Logo", BackgroundTransparency = 1, ImageTransparency = 1, Image = Pictures.Logo or "", AnchorPoint = Vector2.new(0.5, 0), ZIndex = 6, Parent = gui })
make("UIAspectRatioConstraint", { AspectRatio = 1024 / 460, Parent = logo })

local puffs: { ImageLabel } = {}
for index in FEET do
	puffs[index] = make("ImageLabel", { Name = "Puff", BackgroundTransparency = 1, ImageTransparency = 1, Image = Pictures.Puff or "", ImageColor3 = DUST, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 5, Parent = herd })
end

local shade = make("Frame", { Name = "Shade", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.26), BorderSizePixel = 0, BackgroundColor3 = INK, ZIndex = 7, Parent = gui })
make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 0.55), NumberSequenceKeypoint.new(1, 0.1) }), Parent = shade })

local bar = make("Frame", { Name = "Bar", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = INK, BorderSizePixel = 0, ZIndex = 8, Parent = gui })
make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = bar })
local ring = make("UIStroke", { Color = INK, Thickness = 4, Parent = bar })
local clip = make("CanvasGroup", { Name = "Clip", BackgroundTransparency = 1, Size = UDim2.fromScale(0.06, 1), ZIndex = 9, Parent = bar })
make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = clip })
local stripes = make("Frame", { Name = "Stripes", BackgroundTransparency = 1, ZIndex = 9, Parent = clip })
for index = 1, STRIPES do
	local band = make("Frame", { BorderSizePixel = 0, BackgroundColor3 = if index % 2 == 1 then ORANGE else CREAM, Position = UDim2.new((index - 1) / STRIPES, 0, -0.5, 0), Size = UDim2.new(1 / STRIPES, 1, 2, 0), Rotation = 14, ZIndex = 9, Parent = stripes })
	make("Frame", { BorderSizePixel = 0, BackgroundColor3 = INK, BackgroundTransparency = 0.82, Position = UDim2.fromScale(0, 0.55), Size = UDim2.fromScale(1, 0.45), ZIndex = 10, Parent = band })
end
local hand = make("ImageLabel", { Name = "Hand", BackgroundTransparency = 1, Image = Pictures.Gloss2 or "", ImageRectOffset = Vector2.new(512, 768), ImageRectSize = Vector2.new(256, 256), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 12, Parent = bar })

local function line(name: string, color: Color3): (TextLabel, UIStroke)
	local label = make("TextLabel", { Name = name, BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, TextColor3 = color, AnchorPoint = Vector2.new(0.5, 0.5), Text = "", ZIndex = 11, Parent = gui })
	return label, make("UIStroke", { Color = INK, LineJoinMode = Enum.LineJoinMode.Round, Parent = label })
end
local tip, tipRing = line("Tip", Color3.new(1, 1, 1))
local percent, percentRing = line("Percent", Color3.new(1, 1, 1))

gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local shownArt = false
task.spawn(function()
	local list = { hand } :: { Instance }
	for _, frame in { back, herd } do
		for _, item in frame:GetChildren() do
			table.insert(list, item)
		end
	end
	table.insert(list, logo)
	ContentProvider:PreloadAsync(list)
	shownArt = true
	local slow = TweenInfo.new(0.35)
	for index = 2, #list do
		local item = list[index] :: ImageLabel
		if item.Name ~= "Puff" then
			TweenService:Create(item, slow, { ImageTransparency = 0 }):Play()
		end
	end
end)

local function loaded(): number
	local value = player:GetAttribute("Loaded")
	return if type(value) == "number" then value else 0
end

local started = os.clock()
local shown = 0.06
local turn = math.random(#TIPS)
local leaving = 0
local loop = RunService.PreRender:Connect(function(dt)
	local t = os.clock() - started
	local camera = Workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local wide = math.max(view.X, view.Y * SHAPE)
	local tall = wide / SHAPE
	local out = leaving * leaving
	local bounce = math.abs(math.sin(t * 7.5))
	back.Size = UDim2.fromOffset(wide * 1.05, tall * 1.05)
	back.Position = UDim2.new(0.5, math.sin(t * 0.5) * wide * 0.008, 1, 0)
	herd.Size = UDim2.fromOffset(wide * (1.01 + out * 0.5), tall * (1.01 + out * 0.5))
	herd.Position = UDim2.new(0.5, -math.sin(t * 0.5) * wide * 0.006, 1, tall * (0.012 - bounce * 0.012 + out * 1.2))
	herd.Rotation = math.sin(t * 3.75) * 0.35
	local sign = math.min(view.Y * 0.36, view.X * 0.42 / 2.226)
	logo.Size = UDim2.fromOffset(sign * 2.226, sign)
	logo.Position = UDim2.new(0.5, 0, 0, view.Y * 0.02 + math.sin(t * 2.2) * sign * 0.02 - out * sign * 1.4)
	logo.Rotation = math.sin(t * 1.6) * 1.2
	for index, puff in puffs do
		local foot = FEET[index]
		local life = (t * 1.35 + index * 0.37) % 1
		local size = wide * foot[3] * (0.35 + life * 0.75)
		puff.Size = UDim2.fromOffset(size, size)
		puff.Position = UDim2.fromScale(foot[1], foot[2] - life * 0.045)
		puff.Rotation = index * 50 + life * 60
		puff.ImageTransparency = if shownArt then 0.05 + life * life * 0.95 else 1
	end
	shown += (math.max(loaded(), math.min(t * 0.04, 0.4)) - shown) * math.min(1, dt * 6)
	local h = math.max(16, view.Y * 0.036)
	local w = math.min(view.X * 0.46, view.Y * 0.92)
	local fill = math.clamp(shown, 0.05, 1)
	bar.Size = UDim2.fromOffset(w, h)
	bar.Position = UDim2.new(0.5, 0, 0.885, out * view.Y * 0.3)
	ring.Thickness = h * 0.2
	clip.Size = UDim2.new(fill, 0, 1, 0)
	stripes.Size = UDim2.fromOffset(w, h)
	hand.Size = UDim2.fromOffset(h * 2.5, h * 2.5)
	hand.Position = UDim2.new(fill, 0, 0.5, -bounce * h * 0.18)
	hand.Rotation = math.sin(t * 15) * 5
	percent.Text = math.floor(fill * 100 + 0.5) .. "%"
	percent.TextSize = h * 0.92
	percent.Size = UDim2.fromOffset(h * 5, h * 1.2)
	percent.Position = UDim2.new(0.5, w / 2 + h * 2.7, 0.885, out * view.Y * 0.3)
	percentRing.Thickness = h * 0.12
	tip.Text = TIPS[(turn + math.floor(t / 3.6)) % #TIPS + 1]
	tip.TextSize = math.max(13, view.Y * 0.029)
	tip.Size = UDim2.new(1, 0, 0, tip.TextSize * 1.3)
	tip.Position = UDim2.new(0.5, 0, 0.945, out * view.Y * 0.3)
	tipRing.Thickness = tip.TextSize * 0.12
end)

while loaded() < 1 and os.clock() - started < 25 do
	task.wait(0.05)
end
task.wait(0.25)
local go = os.clock()
local fade = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.18)
for _, item in { sky, shade } do
	TweenService:Create(item, fade, { BackgroundTransparency = 1 }):Play()
end
for _, item in back:GetChildren() do
	TweenService:Create(item, fade, { ImageTransparency = 1 }):Play()
end
while leaving < 1 do
	leaving = math.min(1, (os.clock() - go) / 0.55)
	task.wait()
end
loop:Disconnect()
gui:Destroy()
