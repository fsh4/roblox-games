--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Util = require(Shared.Util)
local Cards = require(script.Parent.Cards)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Reveal = {}
Reveal.Skip = nil :: (() -> ())?

local cover = Kit.new("TextButton", { Name = "SkipArea", Text = "", AutoButtonColor = false, Selectable = false, Size = UDim2.fromScale(1.2, 1.2), Position = UDim2.fromScale(-0.1, -0.1), ZIndex = 1, Visible = false, Parent = Kit.Gui })
cover.Activated:Connect(function()
	local fn = Reveal.Skip
	if fn then
		fn()
	end
end)
local skipBox = Kit.group("SkipHint", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -40), 600, 60)
local skipText = Kit.text(skipBox, { Text = "Tap to open", Size = 44, Color = Theme.Soft })
skipBox.Visible = false

local box = Kit.group("Catch", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.035, 0), 1200, 300)
local odds = Kit.text(box, { Text = "", Size = 124, Line = 10, Box = UDim2.new(1, 0, 0, 126), Drop = 8, Name = "Odds" })
local oddsUnder = box:FindFirstChild("Under") :: TextLabel
local name = Kit.text(box, { Text = "", Size = 82, Line = 8, At = UDim2.fromOffset(0, 128), Box = UDim2.new(1, 0, 0, 86), Name = "Title" })
local row = Kit.new("Frame", { Position = UDim2.fromOffset(0, 222), Size = UDim2.new(1, 0, 0, 60), ZIndex = 4, Parent = box })
Kit.row(row, 34, true, Enum.HorizontalAlignment.Center)
local rank = Kit.text(row, { Text = "", Size = 50, Box = UDim2.new(0, 0, 1, 0) })
rank.AutomaticSize = Enum.AutomaticSize.X
rank.LayoutOrder = 1
local _, rate = Cards.chip(row, "Cash", "", Theme.Cash, 58, 2)
local wentChip, went = Cards.chip(row, "Barn", "", Theme.Soft, 58, 3)
local wentIcon = wentChip:FindFirstChild("Icon") :: ImageLabel
box.Visible = false

function Reveal.wait(text: string)
	cover.Visible = true
	skipText.Text = text
	skipBox.Visible = true
end

function Reveal.show(pet: Catch.Pet, how: string, sold: number)
	skipBox.Visible = false
	local info = Cards.rank(pet.Name)
	odds.Text = Cards.odds(pet.Odds)
	oddsUnder.Text = odds.Text
	odds.TextColor3 = if pet.Odds >= 1000 then Theme.Gold else Theme.White
	local title = string.upper(Catch.title(pet))
	name.Text = title
	name.TextSize = if #title > 24 then 62 else 82
	Cards.dye(name, pet)
	rank.Text = string.upper(info.Name)
	rank.TextColor3 = Util.hex(info.Top)
	rate.Text = Cards.rate(Catch.income(pet))
	wentChip.Visible = how ~= "Pen"
	Icons.set(wentIcon, if how == "Sold" then "Coin" elseif how == "Swap" then "Swap" else "Barn")
	went.Text = if how == "Sold" then "Sold " .. Util.short(sold) elseif how == "Swap" then "Swapped in" else "To the barn"
	box.Visible = true
	Kit.pop(box, 0.3, 0.34)
end

function Reveal.done()
	cover.Visible = false
	skipBox.Visible = false
end

function Reveal.hide()
	Reveal.done()
	box.Visible = false
end

return Reveal
