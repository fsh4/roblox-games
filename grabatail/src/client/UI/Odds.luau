--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Curio = require(Shared.Curio)
local Gloves = require(Shared.Gloves)
local Herd = require(Shared.Herd)
local Rarity = require(Shared.Rarity)
local Rift = require(Shared.Rift)
local Story = require(Shared.Story)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Theme = require(script.Parent.Theme)

local me = Players.LocalPlayer :: Player
local Odds = {}
local panel = Modal.new("Odds", "Odds", "Dice", 1240, 760)
local body = panel.Body
local mine, blocks = false, false
local WIDE, GAP, ROW, SLIM, RANK = 382, 19, 68, 46, 61
type Cell = { Value: TextLabel, Head: TextLabel? }

local function percent(value: number): string
	local hundred = value * 100
	local digits = if hundred > 0 and hundred < 100 then math.clamp(4 - math.floor(math.log10(hundred)), 0, 9) else 0
	return string.format("%." .. digits .. "f%%", hundred)
end

local function column(index: number, title: string, look: string): (Frame, TextLabel)
	local paint = Theme.Paint[look]
	local card = Kit.card(body, Theme.White, 20, 5, { Name = title, Size = UDim2.new(0, WIDE, 1, -96), Position = UDim2.fromOffset(2 + (index - 1) * (WIDE + GAP), 4) })
	Kit.fade(card, paint.Top, paint.Face)
	return card, Kit.text(card, { Text = title, Size = 46, At = UDim2.fromOffset(0, 6), Box = UDim2.new(1, 0, 0, 52) })
end

local function line(card: Frame, index: number, name: string, color: string, pay: string?, slim: boolean?, high: number?): TextLabel
	local tall, size = high or if slim then SLIM else ROW, if slim then 28 else 34
	local row = Kit.card(card, Util.hex(color), 12, 4, { Size = UDim2.new(1, -24, 0, tall - (if slim then 5 else 8)), Position = UDim2.fromOffset(12, 60 + (index - 1) * tall) })
	Kit.text(row, { Text = name, Size = size, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(12, 0), Box = UDim2.new(0, 210, 1, 0) })
	if pay then
		Kit.text(row, { Text = pay, Size = 26, Color = Theme.Cash, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(if slim then 134 else 170, 0), Box = UDim2.new(0, 80, 1, 0) })
	end
	return Kit.text(row, { Text = "", Size = if slim then 21 else 28, X = Enum.TextXAlignment.Right, Box = UDim2.new(1, -12, 1, 0) })
end

local looks, sizes, ranks = {}, {}, {}
local lookCard = column(1, "Look", "Purple")
for step, variant in Animals.Ladder do
	local kind = Animals.Variants[variant]
	looks[step] = line(lookCard, step, if variant == 1 then "Normal" else kind.Name, if variant == 1 then "aab2c4" else kind.Color, "x" .. kind.Pay, true)
end
local sizeCard = column(2, "Size", "Orange")
for index, size in Catch.Sizes do
	sizes[index] = line(sizeCard, index, if index == 1 then "Normal" else size.Name, if index == 1 then "aab2c4" else size.Color, "x" .. size.Pay)
end
local tip = Kit.text(sizeCard, { Text = "", Size = 30, Font = Theme.Body, Wrap = true, At = UDim2.fromOffset(16, 66 + #Catch.Sizes * ROW), Box = UDim2.new(1, -32, 0, 128) })
local rankCard, rankHead = column(3, "On the road", "Blue")
for index, rank in Rarity.List do
	ranks[index] = line(rankCard, index, rank.Name, rank.Low, nil, false, RANK)
end

local foot = Kit.text(body, { Text = "", Size = 32, Font = Theme.Body, Wrap = true, X = Enum.TextXAlignment.Left, At = UDim2.new(0, 6, 1, -84), Box = UDim2.new(1, -640, 0, 78) })

local function times(): number
	return (me:GetAttribute("LuckX") :: any) or 1
end

local function luck(): number
	local profile = Store.Profile
	local glove = Gloves.ByName[profile.Glove]
	return Catch.luck({ Metres = 0, Perfects = 0, Glove = if glove then glove.Luck else 0, Friends = 0, Pass = profile.Passes.Luck == true, Stampede = false, Fell = false, Times = times() })
end

local toggle: Kit.Button
local source: Kit.Button
local function block(kind: string, world: number, value: number): { [number]: number }
	local out = {}
	for _, row in Curio.odds(kind, world, value) do
		out[if kind == "Size" then row.Value else Animals.Step[row.Value]] = row.Odds
	end
	return out
end

local function fill()
	local value = if mine then luck() else 1
	local world = Worlds.at(Store.Profile.Best or 0)
	local skins = if blocks then block("Skin", world, value) else Catch.chances(true, value, world)
	local bodies = if blocks then block("Size", world, value) else Catch.chances(false, value, world)
	for step, label in looks do
		label.Text = if skins[step] then percent(skins[step]) else "-"
	end
	for index, label in sizes do
		label.Text = if bodies[index] then percent(bodies[index]) else "-"
	end
	source.Say(if blocks then "Blocks" else "Crates")
	source.Paint(if blocks then "Orange" else "Purple")
	rankHead.Text = Worlds.List[world].Show
	local own = Worlds.List[world].Own
	for index, share in Herd.shares(world) do
		ranks[index].Text = if share > 0 then percent(share) else "-"
	end
	if own then
		for _, info in Animals.List do
			if info.Called and info.World == Worlds.List[world].Name then
				local boost = math.sqrt(if mine then times() * (if Store.Profile.Passes.Luck then 2 else 1) else 1)
				ranks[info.Rarity].Text = if info.Name == Rift.Pet then percent(Rift.Rare * boost) .. " of calls" elseif info.Name == Story.Pet then percent(Story.Rare * boost) .. " of last pages" elseif info.World == Story.World then "Star page" else "Call only"
			end
		end
	end
	toggle.Say(if mine then "My luck" else "Base luck")
	toggle.Paint(if mine then "Lime" else "Grey")
	foot.Text = if mine then "Your luck is x" .. string.format("%.3g", value) .. " before a ride starts" elseif blocks then "A Curiosity Block rolls one look or one size" elseif world == Story.Index then "Run through a page to call an animal" elseif own then "Five perfect leaps call a rare animal" else "Every crate rolls one look and one size"
	foot.Text ..= ". Numbers are rounded."
	tip.Text = if blocks then "Blocks use the luck you see on the ride. Rarer pets add up to x2.5. The rarest looks have a top limit." else "Far zones hold rarer looks. Long rides, perfect leaps, gloves and friends add luck."
end

source = Kit.button(body, { W = 290, H = 82, Paint = "Purple", Text = "Crates", TextSize = 48, At = UDim2.new(1, -316, 1, 0), Anchor = Vector2.new(1, 1), Name = "Source" }, function()
	Odds.turn()
end)

toggle = Kit.button(body, { W = 300, H = 82, Paint = "Grey", Text = "Base luck", TextSize = 48, At = UDim2.new(1, -4, 1, 0), Anchor = Vector2.new(1, 1), Name = "Luck" }, function()
	Odds.flip()
end)

function Odds.flip()
	mine = not mine
	fill()
end

function Odds.turn()
	blocks = not blocks
	fill()
end

function Odds.open()
	fill()
	panel.Open()
end

return Odds
