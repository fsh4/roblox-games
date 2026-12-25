--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local Input = require(script.Parent.Parent.Input)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Theme = require(script.Parent.Theme)

local Help = {}
local WIDE, HIGH, GAP = 540, 196, 16
local panel = Modal.new("Help", "How to play", "Leap", WIDE * 2 + GAP + 60, HIGH * 2 + GAP + 122)

type Row = { Icon: string, Paint: string, Title: string, Say: string }
local STEPS: { Row } = {
	{ Icon = "Hand", Paint = "Blue", Title = "1. Grab", Say = "%s when the glove is on green" },
	{ Icon = "Leap", Paint = "Lime", Title = "2. Leap", Say = "%s to swap tails before grip runs out" },
	{ Icon = "Chance", Paint = "Orange", Title = "3. Fell off?", Say = "%s fast to grab a tail and get back on" },
	{ Icon = "Home", Paint = "Purple", Title = "4. Go home", Say = "After " .. Config.Home.Metres .. " m, press Home. Your " .. Config.Cart.Room .. " best animals come to your pen" },
}
local lines: { TextLabel } = {}
for index, step in STEPS do
	local paint = Theme.Paint[step.Paint]
	local card = Kit.card(panel.Body, Theme.White, 20, 5, { Name = "Step" .. index, Size = UDim2.fromOffset(WIDE, HIGH), Position = UDim2.fromOffset(4 + (index - 1) % 2 * (WIDE + GAP), 4 + (index - 1) // 2 * (HIGH + GAP)) })
	Kit.fade(card, paint.Top, paint.Face)
	Kit.icon(card, step.Icon, 140, UDim2.fromOffset(88, HIGH / 2))
	Kit.text(card, { Text = step.Title, Size = 56, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(176, 16), Box = UDim2.new(1, -192, 0, 60) })
	lines[index] = Kit.text(card, { Text = "", Size = 36, Font = Theme.Body, Wrap = true, X = Enum.TextXAlignment.Left, Y = Enum.TextYAlignment.Top, At = UDim2.fromOffset(178, 80), Box = UDim2.new(1, -194, 0, 104) })
end

function Help.open()
	local press = if Input.Kind == "Touch" then "Tap" elseif Input.Kind == "Pad" then "Press A" else "Press Space"
	for index, step in STEPS do
		lines[index].Text = string.format(step.Say, press)
	end
	panel.Open()
end

function Help.close()
	panel.Close()
end

return Help
