--!strict
local Audio = require(script.Parent.Parent.Sound)
local Kit = require(script.Parent.Kit)

local Spray = {}
local COUNT = 12
local pool: { ImageLabel } = {}
local round = 0

function Spray.coins(from: GuiObject, icon: string?)
	round += 1
	local mine = round
	local top = Kit.Top.AbsolutePosition
	local at = from.AbsolutePosition + from.AbsoluteSize / 2 - top
	local scale = Kit.size("Panel")
	local goal = UDim2.new(0, 60 * scale, 1, -60 * scale)
	for index = 1, COUNT do
		local item = pool[index]
		if not item then
			item = Kit.icon(Kit.Top, icon or "Coin", 80, UDim2.new(), nil, 60)
			item.Name = "Spray"
			pool[index] = item
		end
		local turn = index / COUNT * math.pi * 2
		local far = (70 + index % 3 * 34) * scale
		local start = UDim2.fromOffset(at.X, at.Y)
		item.Position = start
		item.Size = UDim2.fromOffset(74 * scale, 74 * scale)
		item.Rotation = index * 30
		item.Visible = true
		Kit.tween(item, 0.22, { Position = start + UDim2.fromOffset(math.cos(turn) * far, math.sin(turn) * far) })
		task.delay(0.24 + index * 0.03, function()
			if round ~= mine then
				return
			end
			Kit.tween(item, 0.42, { Position = goal, Size = UDim2.fromOffset(40 * scale, 40 * scale), Rotation = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.42)
			if round == mine then
				item.Visible = false
				if index % 3 == 0 then
					Audio.play("Coin", 0.9 + index * 0.03, 0.5)
				end
			end
		end)
	end
end

return Spray
