--!strict
local Kit = require(script.Parent.Kit)

local Tabs = {}

export type Tabs = { Set: (string) -> () }

local function fit(text: string, box: number, most: number): number
	return math.min(most, box / math.max(#text, 3) * 1.55)
end

function Tabs.new(parent: Instance, rows: { { string } }, w: number, h: number, pick: (string) -> (), look: string?, small: number?): Tabs
	local bar = Kit.new("Frame", { Name = "Tabs", Size = UDim2.new(1, 0, 0, h), ZIndex = 5, Parent = parent })
	Kit.row(bar, 16, true)
	local buttons: { [string]: Kit.Button } = {}
	local self = {} :: Tabs
	for index, row in rows do
		buttons[row[1]] = Kit.button(bar, {
			W = w, H = h, Paint = "Dark", Text = row[2], TextSize = fit(row[2], w - 24 - h, h * 0.54), Icon = row[3], IconSize = h * 0.94, IconAt = UDim2.new(0, h * 0.62, 0.5, 0), TextAt = UDim2.new(0, h * 1.02, 0, -1), TextBox = UDim2.new(1, -h * 1.02 - 16, 1, 0),
			Name = row[1], Order = index, Radius = 22, Lip = 8,
		}, function()
			self.Set(row[1])
			pick(row[1])
		end)
	end
	self.Set = function(key)
		for name, button in buttons do
			local on = name == key
			button.Paint(if on then look or "Lime" else "Dark")
			if small then
				button.Root.Size = UDim2.fromOffset(if on then w else small :: number, h)
				if button.Label then
					button.Label.Visible = on
				end
				if button.Icon then
					button.Icon.Position = if on then UDim2.new(0, h * 0.62, 0.5, 0) else UDim2.fromScale(0.5, 0.5)
				end
			end
		end
	end
	return self
end

return Tabs
