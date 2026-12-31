--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Rarity = require(Shared.Rarity)
local Util = require(Shared.Util)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Cards = {}

function Cards.rank(name: string): Rarity.Rank
	return if Animals.hidden(name) then Rarity.Hidden else Rarity.List[Animals.ByName[name].Rarity]
end

function Cards.rate(value: number): string
	return "$" .. Util.short(value) .. "/s"
end

function Cards.odds(value: number): string
	return "1 in " .. Util.short(value)
end

function Cards.chance(pet: Catch.Pet): string
	return if Animals.hidden(pet.Name) then "1 in ???" else Cards.odds(pet.Odds)
end

function Cards.plate(parent: Instance, rank: Rarity.Rank, radius: number, props: { [string]: any }): Frame
	local lip = props.Lip or 0
	local frame = Kit.card(parent, if lip > 0 then Util.hex(rank.Dark) else Theme.White, radius, props.Line or 5, { Size = props.Size, Position = props.Position, LayoutOrder = props.LayoutOrder or 0, ZIndex = props.ZIndex or 3, AnchorPoint = props.AnchorPoint or Vector2.zero, Name = props.Name or "Plate" })
	local face = frame
	if lip > 0 then
		face = Kit.card(frame, Theme.White, radius, 0, { Name = "Face", Size = UDim2.new(1, 0, 1, -lip), ZIndex = 1 })
	end
	Kit.fade(face, Util.hex(rank.Top), Util.hex(rank.Low))
	if lip > 0 then
		Kit.round(Kit.studs(face, 40, 0.74, 1), radius)
	end
	return frame
end

function Cards.animal(parent: Instance, name: string, variant: number, size: number, at: UDim2, known: boolean, z: number?): ImageLabel
	local image = Kit.icon(parent, Icons.animal(name, variant), size, at, nil, z)
	if not known then
		image.ImageColor3 = Util.hex(Cards.rank(name).Dark):Lerp(Theme.Ink, 0.55)
	end
	return image
end

function Cards.title(parent: Instance, pet: Catch.Pet, size: number, at: UDim2, box: UDim2, x: Enum.TextXAlignment?, z: number?): TextLabel
	local label = Kit.text(parent, { Text = Catch.title(pet), Size = size, At = at, Box = box, X = x, Z = z })
	if pet.Variant > 1 or Animals.hidden(pet.Name) then
		Cards.dye(label, pet)
	end
	return label
end

local DYES: { [number]: { string } } = {
	[4] = { "ff6b7c", "ffc94a", "8dff5a", "5fd0ff", "d18bff" },
	[5] = { "ffffff", "ff9fd2", "ffffff", "8fe3ff" },
	[6] = { "ffe66b", "ff9a2e", "ff3d1f" },
	[7] = { "8fe8ff", "a57bff", "ff7fd8" },
	[8] = { "e8ff7a", "7dff2a", "2fbf3a" },
	[9] = { "fffbd0", "ffd21f", "7fb8ff", "ffd21f" },
	[10] = { "ffffff", "ffffff", "7c86a8", "7c86a8" },
	[11] = { "ff9cf0", "b04bff", "6a2bff" },
}

function Cards.dye(label: TextLabel, pet: Catch.Pet)
	local old = label:FindFirstChildOfClass("UIGradient")
	if old then
		old:Destroy()
	end
	local dye = if Animals.hidden(pet.Name) then DYES[4] else DYES[pet.Variant]
	if dye then
		local keys = {}
		for index, hex in dye do
			keys[index] = ColorSequenceKeypoint.new((index - 1) / (#dye - 1), Color3.fromHex(hex))
		end
		Kit.new("UIGradient", { Color = ColorSequence.new(keys), Rotation = if pet.Variant == 6 or pet.Variant == 8 then 90 else 0, Parent = label })
	elseif pet.Variant > 1 then
		Kit.fade(label, Theme.White, Util.hex(Animals.Variants[pet.Variant].Color))
	else
		local rank = Cards.rank(pet.Name)
		Kit.fade(label, Util.hex(rank.Top), Util.hex(rank.Low):Lerp(Util.hex(rank.Top), 0.35))
	end
end

function Cards.chip(parent: Instance, icon: string, text: string, color: Color3, h: number, order: number?): (Frame, TextLabel)
	local chip = Kit.new("Frame", { Name = "Chip" .. icon, Size = UDim2.fromOffset(0, h), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = order or 0, ZIndex = 4, Parent = parent })
	Kit.icon(chip, icon, h * 1.12, UDim2.new(0, h * 0.5, 0.5, 0), nil, 4)
	local label = Kit.text(chip, { Text = text, Size = h * 0.9, Color = color, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(h * 1.1, 0), Box = UDim2.new(0, 0, 1, 0), Z = 4 })
	label.AutomaticSize = Enum.AutomaticSize.X
	return chip, label
end

return Cards
