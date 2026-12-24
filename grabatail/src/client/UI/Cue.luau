--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Riddles = require(Shared.Riddles)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Cue = {}

local ask = Kit.group("Riddle", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.13, 0), 620, 210)
ask.Visible = false
local question = Kit.text(ask, { Text = "", Size = 50, Color = Theme.Gold, At = UDim2.fromOffset(-140, 0), Box = UDim2.fromOffset(900, 60) })

type Side = { Icon: ImageLabel, Name: TextLabel, Root: Frame }
local function half(at: number): Side
	local root = Kit.new("Frame", { Name = "Side", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, at * 190, 0, 62), Size = UDim2.fromOffset(170, 148), Parent = ask })
	return { Root = root, Icon = Kit.icon(root, "Cow:N", 116, UDim2.fromOffset(85, 52)), Name = Kit.text(root, { Text = "", Size = 36, At = UDim2.fromOffset(-60, 104), Box = UDim2.fromOffset(290, 40) }) }
end
local left, right = half(-1), half(1)
local shown = 0

function Cue.names(who: number, side: string): (string, string, string)
	local row = Riddles[who]
	if side == "Left" then
		return row[1], row[2], row[3]
	end
	return row[1], row[3], row[2]
end

function Cue.ask(key: number, who: number, side: string)
	if shown == key then
		return
	end
	shown = key
	if key == 0 then
		ask.Visible = false
		return
	end
	local text, a, b = Cue.names(who, side)
	question.Text = text
	for index, name in { a, b } do
		local spot = if index == 1 then left else right
		Icons.set(spot.Icon, Icons.animal(name, 1))
		spot.Name.Text = Animals.ByName[name].Show
		spot.Name.TextSize = math.min(36, 460 / #spot.Name.Text)
	end
	ask.Visible = true
	Kit.pop(ask, 0.6)
end

local pull = Kit.group("Buck", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), 170, 170)
pull.Visible = false
local arrow = Kit.icon(pull, "Up", 150, UDim2.fromScale(0.5, 0.5))
local label = Kit.text(pull, { Text = "Hold on!", Size = 46, Color = Theme.Gold, At = UDim2.new(0, -100, 1, -12), Box = UDim2.new(1, 200, 0, 50) })

function Cue.buck(side: number, left: number, held: number)
	pull.Visible = side ~= 0
	if side ~= 0 then
		local beat = math.abs(math.sin(left * 9))
		pull.Position = UDim2.new(0.5 + side * (0.17 + beat * 0.02), 0, 0.5, 0)
		arrow.Rotation = side * 90
		arrow.ImageTransparency = if held > 0 then 0 else 0.1
		label.TextColor3 = if held > 0 then Theme.Clover else Theme.Gold
	end
end

function Cue.hide()
	Cue.ask(0, 1, "Left")
	pull.Visible = false
end

return Cue
