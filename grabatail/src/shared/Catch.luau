--!strict
local Animals = require(script.Parent.Animals)
local Config = require(script.Parent.Config)
local Herd = require(script.Parent.Herd)

export type Pet = { Id: number, Name: string, Variant: number, Size: number, Odds: number, Barn: boolean? }
export type Count = { Metres: number, Perfects: number, Glove: number, Friends: number, Pass: boolean, Stampede: boolean, Fell: boolean }

local Catch = {}

Catch.Sizes = {
	{ Name = "", Pay = 1, Odds = 0, Scale = 1, Color = "ffffff" },
	{ Name = "Big", Pay = 2, Odds = 1 / 5, Scale = 1.35, Color = "8dff5a" },
	{ Name = "Huge", Pay = 5, Odds = 1 / 24, Scale = 1.75, Color = "ffb52e" },
	{ Name = "Massive", Pay = 15, Odds = 1 / 160, Scale = 2.4, Color = "ff5fa2" },
}
Catch.Cap = 0.6

function Catch.luck(c: Count): number
	local value = 1 + math.max(c.Metres, 0) * Config.Luck.Metre + c.Perfects * Config.Luck.Perfect + c.Glove + math.min(c.Friends, 5) * Config.Luck.Friend
	return value * (if c.Pass then 2 else 1) * (if c.Stampede then 2 else 1) * (if c.Fell then 0.5 else 1)
end

local function roll(rng: Random, rows: { any }, luck: number): number
	local dice, edge = rng:NextNumber(), 0
	for index = #rows, 2, -1 do
		edge += math.min(rows[index].Odds * luck, Catch.Cap / (index - 1))
		if dice < edge then
			return index
		end
	end
	return 1
end

function Catch.odds(name: string, variant: number, size: number, world: number): number
	local chance = Herd.chance(name, world)
	if variant > 1 then
		chance *= Animals.Variants[variant].Odds
	end
	if size > 1 then
		chance *= Catch.Sizes[size].Odds
	end
	local value = 1 / chance
	local step = 10 ^ math.max(0, math.floor(math.log10(value)) - 1)
	return math.max(2, math.floor(value / step + 0.5) * step)
end

function Catch.open(rng: Random, id: number, name: string, variant: number, world: number, luck: number, first: boolean?): Pet
	local size = roll(rng, Catch.Sizes, luck)
	local skin = math.max(variant, roll(rng, Animals.Variants, luck))
	if first then
		size = math.max(size, 2)
	end
	return { Id = id, Name = name, Variant = skin, Size = size, Odds = Catch.odds(name, skin, size, world) }
end

function Catch.income(pet: Pet): number
	return Animals.ByName[pet.Name].Income * Animals.Variants[pet.Variant].Pay * Catch.Sizes[pet.Size].Pay
end

function Catch.price(pet: Pet): number
	return Catch.income(pet) * Config.Pen.Sell
end

function Catch.title(pet: Pet): string
	local parts = {}
	if pet.Variant > 1 then
		table.insert(parts, Animals.Variants[pet.Variant].Name)
	end
	if pet.Size > 1 then
		table.insert(parts, Catch.Sizes[pet.Size].Name)
	end
	table.insert(parts, Animals.ByName[pet.Name].Show)
	return table.concat(parts, " ")
end

function Catch.total(pets: { any }): number
	local sum = 0
	for _, pet in pets do
		if not pet.Barn then
			sum += Catch.income(pet)
		end
	end
	return sum
end

return Catch
