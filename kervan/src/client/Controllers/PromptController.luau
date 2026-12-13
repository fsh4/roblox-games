-- Custom proximity prompts: a small brass-rimmed key disc with the action word beside it (keyboard / gamepad),
-- one thumb-sized disc on touch; a brass fill rises while holding. Replaces Roblox's big grey prompt cards.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Ui"):WaitForChild("Theme"))

local player = Players.LocalPlayer
local PromptController = {}

local KEY_NAMES = { ButtonX = "X", ButtonY = "Y", ButtonA = "A", ButtonB = "B" }
local open = {} -- prompt -> cleanup

local function keyText(prompt, inputType)
	if inputType == Enum.ProximityPromptInputType.Gamepad then
		local n = prompt.GamepadKeyCode.Name
		return KEY_NAMES[n] or n
	end
	return prompt.KeyboardKeyCode.Name
end

local function caption(prompt)
	local s = prompt:GetAttribute("Short") or prompt.ActionText
	return string.upper(string.sub(s, 1, 1)) .. string.lower(string.sub(s, 2))
end

-- keyboard / gamepad: a small dark key disc with a brass rim and the action beside it ("[E] Ride")
-- touch: one 46 px disc with the action inside, big enough for a thumb and nothing else
local function build(prompt, inputType, gui)
	local touch = inputType == Enum.ProximityPromptInputType.Touch
	local d = touch and 46 or 30
	local bb = Instance.new("BillboardGui")
	bb.Name = "Prompt_" .. prompt.Name
	bb.Adornee = prompt.Parent
	bb.AlwaysOnTop = true
	bb.Size = UDim2.fromOffset(touch and d + 8 or 110, d + 8)
	bb.StudsOffset = Vector3.new(0, 1.2, 0)
	bb.LightInfluence = 0
	bb.Active = true
	bb.ResetOnSpawn = false
	bb.Parent = gui

	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromScale(1, 1)
	row.Parent = bb
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 6)
	list.Parent = row

	local disc = Instance.new("CanvasGroup") -- clips the hold fill to the round shape
	disc.Name = "Disc"
	disc.Size = UDim2.fromOffset(d, d)
	disc.BackgroundColor3 = T.ink
	disc.BackgroundTransparency = 0.15
	disc.GroupTransparency = 1
	disc.Parent = row
	Instance.new("UICorner", disc).CornerRadius = UDim.new(0.5, 0)
	local rim = Instance.new("UIStroke")
	rim.Thickness = 2
	rim.Color = T.brassLight
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Transparency = 1
	rim.Parent = disc
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.Size = UDim2.fromScale(1, 0)
	fill.BackgroundColor3 = T.brass
	fill.BackgroundTransparency = 0.2
	fill.BorderSizePixel = 0
	fill.Parent = disc
	local key = Instance.new("TextLabel")
	key.BackgroundTransparency = 1
	key.Size = UDim2.fromScale(1, 1)
	key.FontFace = touch and T.label or T.num
	key.Text = touch and string.upper(caption(prompt)) or keyText(prompt, inputType)
	key.TextSize = touch and 11 or 17
	key.TextColor3 = T.cream
	key.ZIndex = 2
	key.Parent = disc

	local word
	if not touch then
		word = Instance.new("TextLabel")
		word.BackgroundTransparency = 1
		word.AutomaticSize = Enum.AutomaticSize.X
		word.Size = UDim2.fromOffset(0, d)
		word.FontFace = T.title
		word.Text = caption(prompt)
		word.TextSize = 19
		word.TextColor3 = T.cream
		word.TextTransparency = 1
		word.Parent = row
		local ws = Instance.new("UIStroke")
		ws.Thickness = 1.5
		ws.Color = T.ink
		ws.Transparency = 1
		ws.Parent = word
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
		fill.Size = UDim2.fromScale(1, 0)
	end))
	table.insert(conns, prompt:GetAttributeChangedSignal("Short"):Connect(function()
		if word then
			word.Text = caption(prompt)
		else
			key.Text = string.upper(caption(prompt))
		end
	end))

	local fade = TweenInfo.new(0.15)
	TweenService:Create(disc, fade, { GroupTransparency = 0 }):Play()
	TweenService:Create(rim, fade, { Transparency = 0 }):Play()
	if word then
		TweenService:Create(word, fade, { TextTransparency = 0 }):Play()
		TweenService:Create(word:FindFirstChildOfClass("UIStroke"), fade, { Transparency = 0.2 }):Play()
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
