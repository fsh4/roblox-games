--!strict
-- The class over each head (as Dead Rails shows its classes): a calligraphic name in the class's colour, set on the
-- server so everybody sees it, hidden from its own player and while the body lies dead.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Progress = require(Shared.Progress)

local NameTagService = {}

NameTagService.FONT = Font.new("rbxasset://fonts/families/Fondamento.json", Enum.FontWeight.Bold)
NameTagService.COLORS = {
	Traveler = Color3.fromRGB(238, 222, 190),
	Cameleer = Color3.fromRGB(240, 186, 92),
	Scout = Color3.fromRGB(150, 214, 140),
	Guard = Color3.fromRGB(226, 112, 92),
	Healer = Color3.fromRGB(150, 204, 236),
}

-- what the tag says and its colour for a class id (unknown ids read as the first class)
function NameTagService.label(classId: any): (string, Color3)
	local by: any = Progress.BY
	local c: any = (type(classId) == "string" and by.Classes[classId]) or Progress.CLASSES[1]
	return string.upper(c.name), NameTagService.COLORS[c.id] or NameTagService.COLORS.Traveler
end

function NameTagService.build(player: any): BillboardGui
	local g = Instance.new("BillboardGui")
	g.Name = "KervanClassTag"
	g.Size = UDim2.new(0, 220, 0, 30)
	g.StudsOffset = Vector3.new(0, 3.1, 0)
	g.MaxDistance = 70
	g.LightInfluence = 0
	g.AlwaysOnTop = false
	if typeof(player) == "Instance" then
		g.PlayerToHideFrom = player :: Player
	end
	local t = Instance.new("TextLabel")
	t.Name = "Class"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.FontFace = NameTagService.FONT
	t.TextScaled = true
	t.TextStrokeTransparency = 1
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(34, 20, 12)
	stroke.Transparency = 0.1
	stroke.Parent = t
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 26
	limit.MinTextSize = 12
	limit.Parent = t
	t.Parent = g
	return g
end

function NameTagService.paint(g: BillboardGui, classId: any, dead: boolean?)
	local text, color = NameTagService.label(classId)
	local t = g:FindFirstChild("Class") :: TextLabel?
	if t then
		t.Text = text
		t.TextColor3 = color
	end
	g.Enabled = dead ~= true
end

local function attach(player: Player, character: Model)
	local head = character:WaitForChild("Head", 10)
	if not head or not head:IsA("BasePart") or character.Parent == nil then
		return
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
