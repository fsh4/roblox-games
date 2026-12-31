--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Perks = require(Shared.Perks)
local Potions = require(Shared.Potions)
local Util = require(Shared.Util)
local Week = require(Shared.Week)
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Reveal = require(script.Parent.Reveal)
local Shine = require(script.Parent.Shine)
local Spray = require(script.Parent.Spray)
local Theme = require(script.Parent.Theme)

type Extra = { Key: string, Count: number }

local Champ = {}
local panel = Modal.new("Champ", "You won the week!", "Trophy", 820, 500, nil, true)
Kit.text(panel.Body, { Text = "Farthest ride of last week", Size = 40, Box = UDim2.new(1, 0, 0, 44) })
local row = Kit.new("Frame", { Name = "Prizes", Size = UDim2.new(1, 0, 0, 266), Position = UDim2.fromOffset(0, 58), ZIndex = 4, Parent = panel.Body })
Kit.row(row, 18, true, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
local take: Kit.Button
take = Kit.button(panel.Body, { W = 320, H = 92, Paint = "Lime", Text = "Yay!", TextSize = 58, At = UDim2.new(0.5, 0, 1, 2), Anchor = Vector2.new(0.5, 1), Name = "Take", Shine = 3 }, function()
	Spray.coins(take.Root)
	panel.Close()
end)
panel.First = take.Root

local function tile(paint: string, icon: string, big: string, small: string, index: number)
	local look = Theme.Paint[paint]
	local card = Kit.card(row, Theme.White, 20, 5, { Size = UDim2.fromOffset(236, 256), LayoutOrder = index })
	Kit.fade(card, look.Top, look.Face)
	Kit.round(Kit.studs(card, 40, 0.72, 1), 20)
	Shine.spin(Kit.art(card, "Rays", 230, UDim2.fromScale(0.5, 0.42), Theme.White, 0.45, 2), index)
	Kit.icon(card, icon, 150, UDim2.fromScale(0.5, 0.36), nil, 5)
	Kit.text(card, { Text = big, Size = 42, At = UDim2.new(0, 6, 1, -92), Box = UDim2.new(1, -12, 0, 46), Z = 6 })
	Kit.text(card, { Text = small, Size = 30, Color = Theme.Gold, At = UDim2.new(0, 6, 1, -46), Box = UDim2.new(1, -12, 0, 34), Z = 6 })
end

local function extra(item: Extra, index: number)
	local kind = Potions.ByKey[item.Key]
	if kind then
		local early = (Store.Profile.Rebirths or 0) < Potions.Births
		tile("Purple", kind.Icon, kind.Name .. (if item.Count > 1 then " x" .. item.Count else ""), if early then "At Rebirth " .. Potions.Births else "Potion", index)
	else
		tile("Yellow", "CoinPile", "+" .. Util.short(item.Count), "Coins", index)
	end
end

function Champ.show(list: { Extra })
	Kit.clear(row)
	extra(list[1], 1)
	tile("Lime", "Clover", Perks.Mega .. "x Luck", Week.Prize.Minutes .. " minutes", 2)
	extra(list[2], 3)
	panel.Open()
	Kit.cascade(row)
	Audio.play("New")
end

function Champ.start()
	Net.on("Champ", function(list: { Extra })
		while Store.Running or not Store.Profile or Modal.Current or Reveal.shown() do
			task.wait(0.5)
		end
		Champ.show(list)
	end)
end

return Champ
