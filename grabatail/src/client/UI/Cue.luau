--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Util = require(ReplicatedStorage:WaitForChild("Shared").Util)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Cue = {}
local WARN, GOOD = Util.hex("ffcf2e"), Util.hex("7dff2a")
local HOT = Util.hex("ff4a4a")

local pull = Kit.group("Buck", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.42), 520, 372)
pull.Visible = false
local glow = Kit.art(pull, "Glow", 470, UDim2.fromScale(0.5, 0.38), HOT, 0.25, 1)
local arrows = {}
for index = 1, 2 do
	arrows[index] = Kit.icon(pull, "Up", 236, UDim2.fromScale(0.5, 0.38), nil, 5 - index)
end
local label = Kit.text(pull, { Text = "", Size = 88, Color = Theme.Gold, At = UDim2.new(0, -60, 0, 254), Box = UDim2.new(1, 120, 0, 90), Z = 6 })
local bar = Kit.bar(pull, 320, 32, UDim2.new(0.5, 0, 0, 346), WARN, Vector2.new(0.5, 0))

function Cue.buck(side: number, left: number, held: number, long: number?)
	pull.Visible = side ~= 0
	if side == 0 then
		return
	end
	local on = held > 0
	local beat = math.abs(math.sin(left * 9))
	pull.Position = UDim2.new(0.5 + side * 0.2, 0, 0.42, 0)
	for index, arrow in arrows do
		arrow.Rotation = side * 90
		arrow.Position = UDim2.new(0.5, side * (beat * 42 + (index - 1) * -92), 0.38, 0)
		arrow.ImageTransparency = (index - 1) * 0.45
	end
	glow.ImageColor3 = if on then GOOD else HOT
	glow.ImageTransparency = 0.2 + beat * 0.35
	label.Text = if side < 0 then "Pull left!" else "Pull right!"
	label.TextColor3 = if on then GOOD else Theme.Gold
	local k = left / math.max(long or 1.5, 0.1)
	bar.Set(k)
	bar.Paint(if on then GOOD elseif k < 0.45 then HOT else WARN)
end

function Cue.hide()
	pull.Visible = false
end

return Cue
