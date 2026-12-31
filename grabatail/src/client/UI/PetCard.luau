--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Util = require(Shared.Util)
local Cards = require(script.Parent.Cards)
local Kit = require(script.Parent.Kit)
local PetInfo = require(script.Parent.PetInfo)
local Theme = require(script.Parent.Theme)

local PetCard = {}

export type Card = { Key: string, Root: TextButton, Ring: UIStroke, Mix: ImageLabel, Barn: ImageLabel, Pen: Frame, Check: ImageLabel, Money: TextLabel }
export type Look = { Order: number, Chosen: boolean, Selling: boolean, Picked: boolean, Mix: boolean }

local PICK = Util.hex("6dff3c")

function PetCard.key(pet: Catch.Pet): string
	return pet.Name .. pet.Variant .. "." .. pet.Size
end

function PetCard.new(parent: Instance, pet: Catch.Pet, tap: (number) -> ()): Card
	local root = Kit.new("TextButton", { Name = "Pet" .. pet.Id, Text = "", AutoButtonColor = false, ZIndex = 4, Parent = parent })
	local plate = Cards.plate(root, Cards.rank(pet.Name), 18, { Size = UDim2.fromScale(1, 1), Lip = 7 })
	Kit.round(root, 18)
	local ring = Kit.stroke(root, 11, Theme.Gold, true)
	Cards.animal(plate, pet.Name, pet.Variant, 158, UDim2.new(0.5, 0, 0, 78), true, 4)
	local mix = Kit.icon(plate, "CrateMix", 70, UDim2.new(0, 30, 1, -66), nil, 7)
	if pet.Size > 1 then
		local size = Catch.Sizes[pet.Size]
		Kit.text(plate, { Text = size.Name, Size = 32, Color = Util.hex(size.Color), X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(9, 2), Box = UDim2.new(1, -12, 0, 34), Z = 6 })
	end
	local barn = Kit.icon(plate, "Barn", 58, UDim2.new(1, -24, 0, 24), nil, 6)
	local pen = Kit.card(plate, Theme.Paint.Lime.Face, 14, 4, { Name = "InPen", Size = UDim2.fromOffset(92, 34), Position = UDim2.new(1, -98, 0, 6), ZIndex = 6 })
	Kit.text(pen, { Text = "In pen", Size = 27, Z = 7 })
	local check = Kit.icon(plate, "Check", 84, UDim2.new(0.5, 0, 0, 78), nil, 8)
	local money = Kit.text(plate, { Text = "", Size = 42, At = UDim2.new(0, 2, 1, -54), Box = UDim2.new(1, -4, 0, 44), Z = 5 })
	local id = pet.Id
	PetInfo.hold(root, pet, function()
		tap(id)
	end)
	return { Key = PetCard.key(pet), Root = root, Ring = ring, Mix = mix, Barn = barn, Pen = pen, Check = check, Money = money }
end

function PetCard.show(card: Card, pet: Catch.Pet, look: Look)
	card.Root.LayoutOrder = look.Order
	card.Ring.Enabled = look.Picked or (look.Chosen and not look.Selling)
	card.Ring.Color = if look.Picked then PICK else Theme.Gold
	card.Mix.Visible = look.Mix
	card.Barn.Visible = pet.Barn == true
	card.Pen.Visible = not pet.Barn
	card.Check.Visible = look.Picked
	card.Money.Text = if look.Selling then Util.short(Catch.price(pet)) else Cards.rate(Catch.income(pet))
	card.Money.TextColor3 = if look.Selling then Theme.Gold elseif pet.Barn then Theme.Soft else Theme.Cash
end

return PetCard
