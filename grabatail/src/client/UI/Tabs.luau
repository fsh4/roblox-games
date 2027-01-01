--!strict
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Tabs = {}

export type Tabs = { Set: (string) -> (), Dot: (string, boolean) -> () }
export type Row = { Key: string, Text: string, Icon: string, Paint: string }
local W, IN = 196, -16

function Tabs.new(root: Frame, rows: { Row }, pick: (string) -> ()): Tabs
	local many = #rows > 8
	local full = #rows > 11
	local H, GAP, ART = if #rows > 12 then 50 elseif full then 55 elseif many then 64 else 88, if full then 7 elseif many then 9 else 15, if #rows > 12 then 64 elseif full then 70 elseif many then 80 else 106
	local rail = Kit.new("Frame", { Name = "Tabs", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, 44, 0.5, 26), Size = UDim2.fromOffset(W, #rows * (H + GAP) - GAP), ZIndex = 6, Parent = root })
	local buttons: { [string]: { Button: Kit.Button, Ring: UIStroke, Dot: Frame, Y: number } } = {}
	local self = {} :: Tabs
	for index, row in rows do
		local y = (index - 1) * (H + GAP)
		local button = Kit.button(rail, {
			W = W, H = H, Paint = row.Paint, Text = row.Text, TextSize = math.min(if many then 31 else 40, 226 / #row.Text), Icon = row.Icon, IconSize = ART, IconAt = UDim2.fromOffset(26, if full then 22 elseif many then 25 else 34), TextAt = UDim2.fromOffset(70, -1), TextBox = UDim2.new(1, -76, 1, 0),
			At = UDim2.fromOffset(0, y), Name = row.Key,
		}, function()
			self.Set(row.Key)
			pick(row.Key)
		end)
		local dot = Kit.badge(button.Root, "!", 38, UDim2.fromOffset(24, 5))
		dot.Visible = false
		buttons[row.Key] = { Button = button, Ring = Kit.stroke(button.Face, 5, Theme.White, true), Dot = dot, Y = y }
	end
	self.Set = function(key)
		for name, item in buttons do
			local on = name == key
			item.Ring.Enabled = on
			Kit.tween(item.Button.Root, 0.18, { Position = UDim2.fromOffset(if on then IN else 0, item.Y) }, Enum.EasingStyle.Back)
		end
	end
	self.Dot = function(key: string, on: boolean)
		local dot = buttons[key].Dot
		if on and not dot.Visible then
			Kit.pop(dot, 0.3, 0.3)
		end
		dot.Visible = on
	end
	return self
end

return Tabs
