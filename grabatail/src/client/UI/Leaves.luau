--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Story = require(Shared.Story)
local Util = require(Shared.Util)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

-- five small book pages: each one takes the colour of the gate that was picked
local Leaves = {}
local GAP, WIDE, TALL = 50, 38, 50
local BLANK = Util.hex("3a3566")
local TONES = { Util.hex("ffcf2e"), Util.hex("ff8fd0") }

local row = Kit.group("Leaves", Vector2.zero, UDim2.new(0, 14, 0, if Kit.Phone then 62 else 66), 470, 128)
row.Visible = false
local cards: { Frame } = {}
for index = 1, Story.Need do
	cards[index] = Kit.card(row, BLANK, 8, 5, { Name = "Leaf" .. index, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(30 + (index - 1) * GAP, 42), Size = UDim2.fromOffset(WIDE, TALL), ZIndex = 4 })
end
local tip = Kit.text(row, { Text = "", Size = 34, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(12, 80), Box = UDim2.fromOffset(450, 42), Z = 5 })
tip.TextColor3 = Theme.White

function Leaves.turn(read: number, side: number)
	local at = (read - 1) % Story.Need + 1
	if at == 1 then
		for _, card in cards do
			card.BackgroundColor3 = BLANK
		end
	end
	cards[at].BackgroundColor3 = TONES[side]
	Kit.pop(cards[at], 1.7, 0.25)
end

function Leaves.live(on: boolean, read: number)
	if on ~= row.Visible then
		row.Visible = on
		if on then
			Kit.pop(row, 0.5)
		end
	end
	if on then
		local left = Story.Need - read % Story.Need
		tip.Text = if read == 0 then "Run through a page" elseif left == 1 then "Next page is the last one" else left .. " pages to the end"
	end
end

function Leaves.reset()
	row.Visible = false
	for _, card in cards do
		card.BackgroundColor3 = BLANK
	end
end

return Leaves
