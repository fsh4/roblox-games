--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Fuse = require(Shared.Fuse)
local Util = require(Shared.Util)
local Worth = require(Shared.Worth)
local Audio = require(script.Parent.Parent.Sound)
local Cards = require(script.Parent.Cards)
local Kit = require(script.Parent.Kit)
local Shine = require(script.Parent.Shine)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local PetSide = {}

export type Acts = { Move: (Catch.Pet) -> (), Sell: ({ Catch.Pet }) -> (), Mix: (Catch.Pet) -> (), Potion: ((Catch.Pet) -> ())? }

local function empty(side: Instance, text: string): Frame
	local card = Kit.card(side, Theme.White, 20, 5, { Size = UDim2.fromScale(1, 1) })
	Kit.fade(card, Theme.Paint.Grey.Top, Theme.Paint.Grey.Face)
	Kit.icon(card, "Paw", 230, UDim2.new(0.5, 0, 0, 170))
	Kit.text(card, { Text = text, Size = 42, Wrap = true, Y = Enum.TextYAlignment.Top, At = UDim2.fromOffset(20, 300), Box = UDim2.new(1, -40, 0, 190) })
	return card
end

local function sheet(side: Instance, pet: Catch.Pet, price: boolean): Frame
	local rank = Cards.rank(pet.Name)
	local card = Cards.plate(side, rank, 20, { Size = UDim2.fromScale(1, 1) })
	Shine.spin(Kit.art(card, "Rays", 360, UDim2.new(0.5, 0, 0, 132), Theme.White, 0.5, 2), 0)
	local title = Catch.title(pet)
	local long = #title > 15
	Cards.animal(card, pet.Name, pet.Variant, 226, UDim2.new(0.5, 0, 0, 126), true, 4)
	Kit.text(card, { Text = rank.Name, Size = 36, Color = Util.hex(rank.Top), X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(14, 8), Box = UDim2.new(1, -20, 0, 38), Z = 6 })
	local label = Cards.title(card, pet, if long then 42 else math.min(54, 640 / #title), UDim2.fromOffset(6, 232), UDim2.new(1, -12, 0, if long then 88 else 56), nil, 5)
	label.TextWrapped = long
	local y = if long then 322 else 292
	Kit.text(card, { Text = Cards.chance(pet), Size = 40, At = UDim2.fromOffset(6, y), Box = UDim2.new(1, -12, 0, 42), Z = 5 })
	Kit.text(card, { Text = if price then Util.short(Catch.price(pet)) else Cards.rate(Catch.income(pet)), Size = 60, Color = if price then Theme.Gold else Theme.Cash, At = UDim2.fromOffset(6, y + 40), Box = UDim2.new(1, -12, 0, 62), Z = 5 })
	return card
end

function PetSide.show(side: Instance, pet: Catch.Pet?, profile: any, sure: boolean, acts: Acts)
	Kit.clear(side)
	if not pet then
		empty(side, if #profile.Pets == 0 then "Go for a ride! The animal you bring home lives here." else "Pick an animal")
		return
	end
	local card = sheet(side, pet, false)
	local pour, secret = acts.Potion, Animals.hidden(pet.Name)
	if pour and not secret then
		Kit.button(card, { W = 78, H = 78, Paint = "Purple", Icon = "PotionMutation", IconSize = 66, IconAt = UDim2.fromOffset(39, 35), At = UDim2.new(1, -90, 0, 12), Name = "Potion", Z = 7 }, function()
			pour(pet)
		end)
	end
	local next = Fuse.next(pet.Variant)
	local mates = #Fuse.mates(profile.Pets, pet)
	local able = mates >= Fuse.Need
	local _ = not secret and Kit.button(card, { W = 332, H = 76, Paint = if able then "Yellow" else "Grey", Text = if not next then "Best skin!" elseif able then "Mix 3 pets" else "Mix " .. mates .. "/" .. Fuse.Need, TextSize = 46, Icon = "CrateMix", IconSize = 92, IconAt = UDim2.fromOffset(46, 34), TextAt = UDim2.fromOffset(84, -1), TextBox = UDim2.new(1, -96, 1, 0), At = UDim2.new(0.5, 0, 1, -110), Anchor = Vector2.new(0.5, 1), Name = "Mix" }, function()
		if able and next then
			acts.Mix(pet)
		else
			Audio.play("No")
			Toast.say(if next then "Get 3 " .. Catch.title(pet) .. " to make it " .. Animals.Variants[next].Name else "This is the best skin", true)
		end
	end)
	Kit.button(card, { W = 160, H = 82, Paint = "Purple", Text = if pet.Barn then "To pen" else "To barn", TextSize = 33, Icon = if pet.Barn then "BarnOut" else "BarnIn", IconSize = 54, IconAt = UDim2.fromOffset(28, 36), TextAt = UDim2.fromOffset(50, -1), TextBox = UDim2.new(1, -54, 1, 0), At = UDim2.new(0, 18, 1, -18), Anchor = Vector2.new(0, 1), Name = "Move", Quiet = true }, function()
		acts.Move(pet)
	end)
	Kit.button(card, { W = 162, H = 82, Paint = if sure then "Orange" else "Lime", Text = if sure then "Sure?" else "Sell " .. Util.short(Catch.price(pet)), TextSize = if sure then 44 else 36, At = UDim2.new(1, -18, 1, -18), Anchor = Vector2.new(1, 1), Name = "Sell", Quiet = true }, function()
		acts.Sell({ pet })
	end)
end

function PetSide.sell(side: Instance, pet: Catch.Pet?, picked: { Catch.Pet }, sure: boolean, owned: number, sell: ({ Catch.Pet }) -> ())
	Kit.clear(side)
	local card = if pet and #picked > 0 then sheet(side, pet, true) else empty(side, if owned == 0 then "Go for a ride first!" elseif #picked > 0 then "These are weak for your power" else "Tap the animals you want to sell")
	if #picked == 0 then
		return
	end
	Kit.text(card, { Text = if #picked == 1 then "1 animal" else #picked .. " animals", Size = 44, At = UDim2.new(0, 6, 1, -190), Box = UDim2.new(1, -12, 0, 46), Z = 5 })
	Kit.button(card, { W = 332, H = 100, Paint = if sure then "Orange" else "Lime", Text = if sure then "Sure?" else "Sell " .. Util.short(Worth.sum(picked)), TextSize = 54, At = UDim2.new(0.5, 0, 1, -18), Anchor = Vector2.new(0.5, 1), Name = "Sell", Quiet = true }, function()
		sell(picked)
	end)
end

return PetSide
