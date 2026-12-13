-- Custom proximity prompts: one small brass-rimmed circle per action ("RIDE", "LEAD"), key letter in a badge on
-- keyboard / gamepad, tap-and-hold on touch, fill rises while holding. Replaces Roblox's big grey prompt cards.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Ui"):WaitForChild("Theme"))

local player = Players.LocalPlayer
local PromptController = {}

local COLORS = { RIDE = T.madder, LEAD = T.indigo, DROP = T.indigo }
local KEY_NAMES = { ButtonX = "X", ButtonY = "Y", ButtonA = "A", ButtonB = "B" }
local open = {} -- prompt -> gui

local function keyText(prompt, inputType)
	if inputType == Enum.ProximityPromptInputType.Gamepad then
		local n = prompt.GamepadKeyCode.Name
		return KEY_NAMES[n] or n
	end
	return prompt.KeyboardKeyCode.Name
end

local function build(prompt, inputType, gui)
	local touch = inputType == Enum.ProximityPromptInputType.Touch
	local d = touch and 62 or 54
	local short = prompt:GetAttribute("Short") or string.upper(prompt.ActionText)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Prompt_" .. prompt.Name
	bb.Adornee = prompt.Parent
	bb.AlwaysOnTop = true
	bb.Size = UDim2.fromOffset(d + 16, d + 16)
	bb.StudsOffset = Vector3.new((prompt:GetAttribute("Slot") or 0) * 1.9, 2.2, 0)
	bb.Active = true
	bb.ResetOnSpawn = false
	bb.Parent = gui

	local circle = Instance.new("CanvasGroup") -- clips the hold fill to the round shape
	circle.Name = "Circle"
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.Position = UDim2.fromScale(0.5, 0.5)
	circle.Size = UDim2.fromOffset(d, d)
	circle.BackgroundColor3 = COLORS[short] or T.madder
	circle.GroupTransparency = 1
	circle.Parent = bb
	Instance.new("UICorner", circle).CornerRadius = UDim.new(0.5, 0)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.Size = UDim2.fromScale(1, 0)
	fill.BackgroundColor3 = T.gold
	fill.BackgroundTransparency = 0.35
	fill.BorderSizePixel = 0
	fill.Parent = circle
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = T.title
	label.Text = short
	label.TextSize = math.floor(d * 0.3)
	label.TextColor3 = T.cream
	label.Parent = circle
	local ls = Instance.new("UIStroke")
	ls.Thickness = 2
	ls.Color = T.ink
	ls.Parent = label
	-- ring: ink outline + brass inner line (strokes sit outside the CanvasGroup so they are not clipped)
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromOffset(d, d)
	ring.BackgroundTransparency = 1
	ring.Parent = bb
	Instance.new("UICorner", ring).CornerRadius = UDim.new(0.5, 0)
	local outer = Instance.new("UIStroke")
	outer.Thickness = 3
	outer.Color = T.ink
	outer.Transparency = 1
	outer.Parent = ring
	local inner = Instance.new("Frame")
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	inner.Position = UDim2.fromScale(0.5, 0.5)
	inner.Size = UDim2.fromOffset(d - 8, d - 8)
	inner.BackgroundTransparency = 1
	inner.Parent = ring
	Instance.new("UICorner", inner).CornerRadius = UDim.new(0.5, 0)
	local brass = Instance.new("UIStroke")
	brass.Thickness = 2
	brass.Color = T.brassLight
	brass.Transparency = 1
	brass.Parent = inner

	local badge
	if not touch then
		badge = Instance.new("TextLabel")
		badge.Name = "Key"
		badge.AnchorPoint = Vector2.new(0.5, 0.5)
		badge.Position = UDim2.new(1, -10, 1, -10)
		badge.Size = UDim2.fromOffset(22, 22)
		badge.BackgroundColor3 = T.cream
		badge.FontFace = T.title
		badge.Text = keyText(prompt, inputType)
		badge.TextSize = 15
		badge.TextColor3 = T.ink
		badge.BackgroundTransparency = 1
		badge.TextTransparency = 1
		badge.ZIndex = 3
		badge.Parent = bb
		Instance.new("UICorner", badge).CornerRadius = UDim.new(0.5, 0)
		local bs = Instance.new("UIStroke")
		bs.Thickness = 2
		bs.Color = T.ink
		bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		bs.Parent = badge
	end

	-- tap / click: hold the prompt (keyboard and gamepad are handled by the engine)
	local hit = Instance.new("TextButton")
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 4
	hit.Parent = bb
	local holding = false
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			holding = true
			prompt:InputHoldBegin()
		end
	end)
	hit.InputEnded:Connect(function(input)
		if holding and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
			holding = false
			prompt:InputHoldEnd()
		end
	end)

	local conns = {}
	table.insert(conns, prompt.PromptButtonHoldBegan:Connect(function()
		fill.Size = UDim2.fromScale(1, 0)
		TweenService:Create(fill, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) }):Play()
	end))
	table.insert(conns, prompt.PromptButtonHoldEnded:Connect(function()
		TweenService:Create(fill, TweenInfo.new(0.12), { Size = UDim2.fromScale(1, 0) }):Play()
	end))
	table.insert(conns, prompt.Triggered:Connect(function()
		circle.Size = UDim2.fromOffset(d * 1.12, d * 1.12)
		TweenService:Create(circle, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(d, d) }):Play()
		fill.Size = UDim2.fromScale(1, 0)
	end))
	table.insert(conns, prompt:GetAttributeChangedSignal("Short"):Connect(function()
		local s = prompt:GetAttribute("Short") or ""
		label.Text = s
		circle.BackgroundColor3 = COLORS[s] or T.madder
	end))

	-- pop in
	local fade = TweenInfo.new(0.15)
	circle.Size = UDim2.fromOffset(d * 0.6, d * 0.6)
	TweenService:Create(circle, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(d, d), GroupTransparency = 0 }):Play()
	TweenService:Create(outer, fade, { Transparency = 0 }):Play()
	TweenService:Create(brass, fade, { Transparency = 0 }):Play()
	if badge then
		TweenService:Create(badge, fade, { BackgroundTransparency = 0, TextTransparency = 0 }):Play()
	end
	return function()
		for _, c in conns do
			c:Disconnect()
		end
		if holding then
			prompt:InputHoldEnd()
		end
		bb:Destroy()
	end
end

function PromptController.start()
	local gui = Instance.new("Folder") -- BillboardGuis live straight under PlayerGui (not inside a ScreenGui)
	gui.Name = "KervanPrompts"
	gui.Parent = player:WaitForChild("PlayerGui")
	ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
		if prompt.Style ~= Enum.ProximityPromptStyle.Custom then
			return
		end
		if open[prompt] then
			open[prompt]()
		end
		open[prompt] = build(prompt, inputType, gui)
		prompt.PromptHidden:Once(function()
			if open[prompt] then
				open[prompt]()
				open[prompt] = nil
			end
		end)
	end)
end

return PromptController
