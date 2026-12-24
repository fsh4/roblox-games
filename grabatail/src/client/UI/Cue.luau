--!strict
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Cue = {}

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
	pull.Visible = false
end

return Cue
