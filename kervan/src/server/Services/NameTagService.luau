--!strict
-- The class over each head (as Dead Rails shows its classes): a calligraphic name in the class's colour, set on the
-- server so everybody sees it (the owner too, like Dead Rails), hidden while the body lies dead.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Progress = require(Shared.Progress)
local Theme = require(Shared.Ui.Theme)

local NameTagService = {}

NameTagService.FONT = Font.new("rbxasset://fonts/families/Fondamento.json", Enum.FontWeight.Bold)
NameTagService.COLORS = {
	Traveler = Color3.fromRGB(238, 222, 190),
	Cameleer = Color3.fromRGB(240, 186, 92),
	Scout = Color3.fromRGB(150, 214, 140),
	Guard = Color3.fromRGB(226, 112, 92),
	Healer = Color3.fromRGB(150, 204, 236),
}

-- the class's logo (the same sticker the shop shows)
function NameTagService.icon(classId: any): string
	local by: any = Progress.BY
	local c: any = (type(classId) == "string" and by.Classes[classId]) or Progress.CLASSES[1]
	return Theme.IMG[c.icon] or ""
end

-- what the tag says and its colour for a class id (unknown ids read as the first class)
function NameTagService.label(classId: any): (string, Color3)
	local by: any = Progress.BY
	local c: any = (type(classId) == "string" and by.Classes[classId]) or Progress.CLASSES[1]
	return string.upper(c.name), NameTagService.COLORS[c.id] or NameTagService.COLORS.Traveler
end

function NameTagService.build(player: any): BillboardGui
	local g = Instance.new("BillboardGui")
	g.Name = "KervanClassTag"
	g.Size = UDim2.new(0, 300, 0, 70)
	g.StudsOffset = Vector3.new(0, 3.1, 0)
	g.MaxDistance = 80
	g.LightInfluence = 0
	g.AlwaysOnTop = false
	g.ResetOnSpawn = false

	local t = Instance.new("TextLabel")
	t.Name = "Class"
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.Position = UDim2.new(0.5, 0, 0, 0)
	t.Size = UDim2.new(0, 0, 0, 32)
	t.AutomaticSize = Enum.AutomaticSize.X
	t.BackgroundColor3 = Color3.fromRGB(18, 13, 9)
	t.BackgroundTransparency = 0.4
	t.FontFace = NameTagService.FONT
	t.TextSize = 25
	t.TextStrokeTransparency = 1
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 38)
	pad.PaddingRight = UDim.new(0, 14)
	pad.Parent = t
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 16)
	round.Parent = t
	local stroke = Instance.new("UIStroke")
	stroke.Name = "Rim"
	stroke.Thickness = 1.5
	stroke.Transparency = 0.35
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = t
	local logo = Instance.new("ImageLabel")
	logo.Name = "Logo"
	logo.AnchorPoint = Vector2.new(0, 0.5)
	logo.Position = UDim2.new(0, -32, 0.5, 0)
	logo.Size = UDim2.new(0, 24, 0, 24)
	logo.BackgroundTransparency = 1
	logo.ScaleType = Enum.ScaleType.Fit
	logo.Parent = t
	t.Parent = g

	local n = Instance.new("TextLabel")
	n.Name = "Name"
	n.AnchorPoint = Vector2.new(0.5, 0)
	n.Position = UDim2.new(0.5, 0, 0, 36)
	n.Size = UDim2.new(1, 0, 0, 30)
	n.BackgroundTransparency = 1
	n.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)
	n.TextSize = 24
	n.TextColor3 = Color3.fromRGB(255, 252, 245)
	n.TextTruncate = Enum.TextTruncate.AtEnd
	n.Text = if type(player) == "table" or typeof(player) == "Instance" then tostring((player :: any).DisplayName or "") else ""
	local ns = Instance.new("UIStroke")
	ns.Thickness = 2
	ns.Color = Color3.fromRGB(18, 13, 9)
	ns.Transparency = 0.1
	ns.Parent = n
	n.Parent = g
	return g
end

function NameTagService.paint(g: BillboardGui, classId: any, dead: boolean?)
	local text, color = NameTagService.label(classId)
	local t = g:FindFirstChild("Class") :: TextLabel?
	if t then
		t.Text = text
		t.TextColor3 = color
		local rim = t:FindFirstChild("Rim") :: UIStroke?
		if rim then
			rim.Color = color
		end
		local logo = t:FindFirstChild("Logo") :: ImageLabel?
		if logo then
			logo.Image = NameTagService.icon(classId)
			logo.ImageColor3 = color
		end
	end
	g.Enabled = dead ~= true
end

local function attach(player: Player, character: Model)
	local head = character:WaitForChild("Head", 10)
	if not head or not head:IsA("BasePart") then
		return
	end
	if character.Parent == nil then
		character.AncestryChanged:Wait()
		if character.Parent == nil then
			return
		end
	end
	local hum = character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local g = NameTagService.build(player)
	g.Adornee = head
	NameTagService.paint(g, player:GetAttribute("Class"), player:GetAttribute("Dead") == true)
	g.Parent = head
	local function repaint()
		if g.Parent then
			NameTagService.paint(g, player:GetAttribute("Class"), player:GetAttribute("Dead") == true)
		end
	end
	local a = player:GetAttributeChangedSignal("Class"):Connect(repaint)
	local b = player:GetAttributeChangedSignal("Dead"):Connect(repaint)
	g.Destroying:Connect(function()
		a:Disconnect()
		b:Disconnect()
	end)
end

function NameTagService.start()
	local function added(player: Player)
		player.CharacterAdded:Connect(function(c)
			attach(player, c)
		end)
		if player.Character then
			task.spawn(attach, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(added)
	for _, p in Players:GetPlayers() do
		added(p)
	end
end

return NameTagService
