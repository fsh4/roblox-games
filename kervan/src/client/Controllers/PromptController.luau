-- Custom proximity prompts, v5 "dots": every usable thing near you shows only a tiny cream dot. The one you can
-- use right now grows into a small key disc with one word beside it ("[E] Take"); on touch a small disc with the
-- word inside, big enough for a thumb. A brass fill rises while holding. Replaces Roblox's big grey cards.
-- v8: the prompt floats just above the thing (never over it) and the thing gets a thin cream outline.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Ui"):WaitForChild("Theme"))

local player = Players.LocalPlayer
local PromptController = {}

local KEY_NAMES = { ButtonX = "X", ButtonY = "Y", ButtonA = "A", ButtonB = "B" }
local open = {} -- prompt -> cleanup
local known = {} -- every custom prompt in the world
local dots = {} -- prompt -> BillboardGui
PromptController.DOT_RANGE = 2.6 -- dots show out to this many times the prompt's activation distance
PromptController.MAX_DOTS = 12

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
-- a loose thing or a chest: the model to outline and the height of its top above the prompt's part
local function thingOf(prompt)
	local part = prompt.Parent
	local m = part and part:FindFirstAncestorOfClass("Model")
	if not m or not (m:GetAttribute("Item") or m.Name == "Chest") then
		return nil, nil
	end
	local cf, size = m:GetBoundingBox()
	local at = if part:IsA("BasePart") then part.Position else cf.Position
	return m, cf.Position.Y + size.Y / 2 - at.Y
end

local function build(prompt, inputType, gui)
	local touch = inputType == Enum.ProximityPromptInputType.Touch
	local d = touch and 36 or 24
	local thing, top = thingOf(prompt)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Prompt_" .. prompt.Name
	bb.Adornee = prompt.Parent
	bb.AlwaysOnTop = true
	bb.Size = UDim2.fromOffset(touch and d + 8 or 150, d + 8)
	-- the disc's bottom sits a little above the thing's top, so the thing stays in full view
	bb.StudsOffsetWorldSpace = Vector3.new(0, (top or 1) + 0.5, 0)
	bb.SizeOffset = Vector2.new(0, 0.5)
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
	key.TextSize = touch and 10 or 13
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
		word.TextSize = 15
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

	local outline
	if thing and not thing:FindFirstChildOfClass("Highlight") then
		outline = Instance.new("Highlight")
		outline.Name = "Near"
		outline.FillTransparency = 1
		outline.OutlineColor = T.cream
		outline.OutlineTransparency = 1
		outline.DepthMode = Enum.HighlightDepthMode.Occluded
		outline.Adornee = thing
		outline.Parent = thing
		TweenService:Create(outline, TweenInfo.new(0.15), { OutlineTransparency = 0.15 }):Play()
	end

	local fade = TweenInfo.new(0.15)
	disc.Size = UDim2.fromOffset(8, 8)
	TweenService:Create(disc, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(d, d) }):Play()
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
		if outline then
			outline:Destroy()
		end
		bb:Destroy()
	end
end

-- the dots: tiny, always the same size on screen, fading in at the edge of their range
local function dotFor(prompt, gui)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Dot_" .. prompt.Name
	bb.Adornee = prompt.Parent
	bb.AlwaysOnTop = true
	bb.Size = UDim2.fromOffset(12, 12)
	local _, top = thingOf(prompt)
	bb.StudsOffsetWorldSpace = Vector3.new(0, (top or 1) + 0.5, 0)
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	local f = Instance.new("Frame")
	f.Name = "Dot"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromOffset(8, 8)
	f.BackgroundColor3 = T.cream
	f.BackgroundTransparency = 0.1
	f.Parent = bb
	Instance.new("UICorner", f).CornerRadius = UDim.new(0.5, 0)
	local st = Instance.new("UIStroke")
	st.Thickness = 1.5
	st.Color = T.ink
	st.Transparency = 0.2
	st.Parent = f
	bb.Parent = gui
	return bb
end

local function where(prompt)
	local p = prompt.Parent
	if p and p:IsA("Attachment") then
		return p.WorldPosition
	elseif p and p:IsA("BasePart") then
		return p.Position
	end
	return nil
end

local function track(d)
	if d:IsA("ProximityPrompt") then
		known[d] = true
		d.AncestryChanged:Connect(function()
			if not d:IsDescendantOf(Workspace) then
				known[d] = nil
				if dots[d] then
					dots[d]:Destroy()
					dots[d] = nil
				end
			end
		end)
	end
end

local function stepDots(gui)
	local ch = player.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local want = {}
	if hrp then
		local list = {}
		for prompt in known do
			if prompt.Enabled and prompt.Style == Enum.ProximityPromptStyle.Custom and not open[prompt] then
				local pos = where(prompt)
				if pos then
					local dist = (pos - hrp.Position).Magnitude
					if dist <= prompt.MaxActivationDistance * PromptController.DOT_RANGE then
						table.insert(list, { prompt = prompt, d = dist, r = prompt.MaxActivationDistance * PromptController.DOT_RANGE })
					end
				end
			end
		end
		table.sort(list, function(a, b)
			return a.d < b.d
		end)
		for i = 1, math.min(#list, PromptController.MAX_DOTS) do
			want[list[i].prompt] = list[i]
		end
	end
	for prompt, bb in dots do
		if not want[prompt] then
			bb:Destroy()
			dots[prompt] = nil
		end
	end
	for prompt, e in want do
		local bb = dots[prompt]
		if not bb then
			bb = dotFor(prompt, gui)
			dots[prompt] = bb
		end
		local edge = math.clamp((e.r - e.d) / (e.r * 0.25), 0, 1)
		local f = bb:FindFirstChild("Dot")
		if f then
			f.BackgroundTransparency = 1 - 0.9 * edge
			f:FindFirstChildOfClass("UIStroke").Transparency = 1 - 0.8 * edge
		end
	end
end

function PromptController.start()
	-- BillboardGuis live straight under PlayerGui (not inside a ScreenGui). A respawn (a revive) can clear PlayerGui,
	-- so the holder is made again when it goes, else no Take / Revive button would show after getting up
	local gui: Folder
	local function holder()
		if gui and gui.Parent then
			return gui
		end
		for prompt, bb in dots do
			bb:Destroy()
			dots[prompt] = nil
		end
		for prompt, close in open do
			pcall(close)
			open[prompt] = nil
		end
		gui = Instance.new("Folder")
		gui.Name = "KervanPrompts"
		gui.Parent = player:WaitForChild("PlayerGui")
		return gui
	end
	holder()
	for _, d in Workspace:GetDescendants() do
		track(d)
	end
	Workspace.DescendantAdded:Connect(track)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.12 then
			acc = 0
			stepDots(holder())
		end
	end)
	ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
		if prompt.Style ~= Enum.ProximityPromptStyle.Custom then
			return
		end
		if dots[prompt] then
			dots[prompt]:Destroy()
			dots[prompt] = nil
		end
		if open[prompt] then
			open[prompt]()
		end
		open[prompt] = build(prompt, inputType, holder())
		prompt.PromptHidden:Once(function()
			if open[prompt] then
				open[prompt]()
				open[prompt] = nil
			end
		end)
	end)
end

return PromptController
