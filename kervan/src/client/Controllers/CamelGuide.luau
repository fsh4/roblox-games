-- Journey: tells a player which camel is theirs. "YOUR CAMEL" with a bobbing arrow floats over your own riding camel
-- (hidden while you ride it); the pack camel shows "PACK CAMEL / follows you" up close. Client-only, journey only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Ui"):WaitForChild("Theme"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local player = Players.LocalPlayer
local CamelGuide = {}

local function label(parent, text, size, y, color)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, 0, 0, size + 6)
	t.Position = UDim2.new(0, 0, 0, y)
	t.FontFace = T.title
	t.Text = text
	t.TextSize = size
	t.TextColor3 = color
	t.TextStrokeColor3 = T.ink
	t.TextStrokeTransparency = 0.1
	t.Parent = parent
	return t
end

local function arrow(parent)
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.new(0, 30, 0, 30)
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.new(0.5, 0, 0, 44)
	holder.Parent = parent
	local d = Instance.new("Frame")
	d.Size = UDim2.new(0, 20, 0, 20)
	d.AnchorPoint = Vector2.new(0.5, 0.5)
	d.Position = UDim2.new(0.5, 0, 0.3, 0)
	d.Rotation = 45
	d.BackgroundColor3 = T.gold
	d.BorderSizePixel = 0
	d.Parent = holder
	local s = Instance.new("UIStroke")
	s.Color = T.ink
	s.Thickness = 3
	s.Parent = d
	return holder
end

local function board(root, name, top, mine)
	local b = Instance.new("BillboardGui")
	b.Name = name
	b.Adornee = root
	b.Size = if mine then UDim2.new(0, 220, 0, 80) else UDim2.new(0, 200, 0, 56)
	b.StudsOffsetWorldSpace = Vector3.new(0, top, 0)
	b.AlwaysOnTop = mine
	b.MaxDistance = if mine then 400 else 60
	b.LightInfluence = 0
	b.ResetOnSpawn = false
	if mine then
		label(b, "YOUR CAMEL", 30, 0, T.gold)
		b:SetAttribute("Bob", true)
		arrow(b)
	else
		label(b, "PACK CAMEL", 22, 0, T.cream)
		label(b, "follows you", 16, 26, T.cream)
	end
	b.Parent = player:WaitForChild("PlayerGui")
	return b
end

local boards = {}

local function scan()
	local folder = Workspace:FindFirstChild("Camels")
	if not folder then
		return
	end
	for _, m in folder:GetChildren() do
		local root = m:FindFirstChild("Root")
		if root and not boards[m] then
			if m:GetAttribute("OwnerId") == player.UserId then
				boards[m] = board(root, "YourCamelTag", 7.5, true)
			elseif m:GetAttribute("Tether") then
				boards[m] = board(root, "PackCamelTag", 7, false)
			end
		end
	end
	for m, b in boards do
		if not m.Parent then
			b:Destroy()
			boards[m] = nil
		end
	end
end

function CamelGuide.start()
	if not Config.isJourney() then
		return
	end
	local t, scanT = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		t += dt
		scanT -= dt
		if scanT <= 0 then
			scanT = 1
			scan()
		end
		for m, b in boards do
			if b:GetAttribute("Bob") then
				local riding = m:GetAttribute("RiderId") == player.UserId
				b.Enabled = not riding
				b.StudsOffsetWorldSpace = Vector3.new(0, 7.5 + math.sin(t * 3) * 0.5, 0)
			else
				b.Enabled = m:GetAttribute("RiderId") == 0 or m:GetAttribute("RiderId") == nil
			end
		end
	end)
end

CamelGuide.boards = boards
return CamelGuide
