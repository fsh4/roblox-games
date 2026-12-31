--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Banner = require(script.Parent.Banner)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local HeistBar = {}
local WIDE = 660
local LOOKS: { [string]: { any } } = {
	Sleep = { "GO!", "4fd63a", "It is asleep" },
	Stir = { "Careful...", "ffc62a", "Get ready to stop" },
	Look = { "FREEZE!", "ff4b4b", "Do not move" },
}
local root = Kit.group("HeistBar", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.15, 0), WIDE, 122)
root.Visible = false
local card = Kit.card(root, Theme.White, 24, 7, { Name = "Card", Size = UDim2.fromOffset(WIDE, 122), ZIndex = 3 })
Kit.round(Kit.studs(card, 40, 0.82, 3), 24)
local word = Kit.text(root, { Text = "", Size = 76, At = UDim2.fromOffset(0, 4), Box = UDim2.fromOffset(WIDE - 220, 74), Z = 6 })
local line = Kit.text(root, { Text = "", Size = 32, At = UDim2.fromOffset(0, 74), Box = UDim2.fromOffset(WIDE - 220, 38), Z = 6 })
local slots: { ImageLabel } = {}
Kit.card(root, Theme.Empty, 18, 5, { Name = "Slots", Size = UDim2.fromOffset(216, 84), Position = UDim2.fromOffset(WIDE - 232, 14), ZIndex = 5 })
for index, icon in { "Coin", "Clover", "EggGolden" } do
	slots[index] = Kit.icon(root, icon, 58, UDim2.fromOffset(WIDE - 178 + (index - 1) * 68, 58), nil, 6)
end
local was = ""

function HeistBar.show(state: string?, won: number, egg: boolean)
	Banner.hold("Heist", state ~= nil)
	if not state then
		root.Visible = false
		was = ""
		return
	end
	local look = LOOKS[state]
	if was ~= state then
		if not root.Visible or state == "Look" then
			Kit.pop(root, 0.8, 0.2)
		end
		was = state
		word.Text = look[1]
		card.BackgroundColor3 = Util.hex(look[2])
	end
	root.Visible = true
	line.Text = if state == "Look" then look[3] elseif egg then "Bring the egg to the line!" elseif state == "Sleep" then "Sneak in, grab an egg" else look[3]
	for index, icon in slots do
		icon.ImageTransparency = if index <= won then 0 else 0.3
		icon.ImageColor3 = if index <= won then Theme.White else Color3.new(0.45, 0.45, 0.52)
	end
end

return HeistBar
