--!strict
local Animals = require(script.Parent.Animals)
local Config = require(script.Parent.Config)
local Herd = require(script.Parent.Herd)
local Mutate = require(script.Parent.Mutate)
local Stampede = require(script.Parent.Stampede)
local Worlds = require(script.Parent.Worlds)

export type Pet = { Id: number, Name: string, Variant: number, Size: number, Odds: number, Barn: boolean?, Tag: string? }
export type Count = { Metres: number, Perfects: number, Glove: number, Friends: number, Pass: boolean, Stampede: boolean, Fell: boolean, Tenth: boolean?, Giant: boolean?, Times: number? }

local Catch = {}

Catch.Sizes = {
	{ Name = "", Pay = 1, Odds = 0, Scale = 1, Color = "ffffff" },
	{ Name = "Big", Pay = 2, Odds = 1 / 5, Scale = 1.35, Color = "8dff5a" },
	{ Name = "Huge", Pay = 5, Odds = 1 / 24, Scale = 1.75, Color = "ffb52e" },
	{ Name = "Massive", Pay = 15, Odds = 1 / 160, Scale = 2.4, Color = "ff5fa2" },
	{ Name = "Titanic", Pay = 50, Odds = 1 / 1500, Scale = 3.1, Color = "b06bff" },
}
Catch.Caps = { 0, 0.6, 0.35, 0.28, 0.2, 0.15, 0.1, 0.07, 0.05, 0.05, 0.03 }
local HARD, RICH = 0.15, 600
local ALL = { 1, 2, 3, 4, 5 }

function Catch.luck(c: Count): number
	local value = 1 + math.max(c.Metres, 0) * Config.Luck.Metre + c.Perfects * Config.Luck.Perfect + c.Glove + math.min(c.Friends, 5) * Config.Luck.Friend
	return value * (if c.Pass then 2 else 1) * (if c.Stampede then 2 else 1) * (if c.Fell then 0.5 else 1) * (if c.Tenth then 2 else 1) * (c.Times or 1)
end

function Catch.share(skins: boolean, step: number, luck: number, world: number): number
	local odds = if skins then Animals.Variants[Animals.Ladder[step]].Odds * Mutate.rate(world, step) else Catch.Sizes[step].Odds * Mutate.body(world, step)
	return math.min(odds * (if skins then Catch.hard(world, luck) else luck), Catch.Caps[step])
end

local function roll(rng: Random, skins: boolean, luck: number, world: number, hot: number?): number
	local order = if skins then Animals.Ladder else ALL
	local dice, edge = Mutate.best(rng:NextNumber(), luck, RICH), 0
	for step = #order, 2, -1 do
		edge += Catch.share(skins, step, luck * (if skins then Stampede.heat(hot, order[step]) else 1), world)
		if dice < edge then
			return order[step]
		end
	end
	return 1
end

function Catch.hard(world: number?, luck: number): number
	local home = if world then Worlds.List[world] else nil
	return if home and home.Own then (1 + math.max(luck - 1, 0) * HARD) / 2 else luck
end

function Catch.chances(skins: boolean, luck: number, world: number): { number }
	local order = if skins then Animals.Ladder else ALL
	local out, left, tries = {}, 1, Mutate.tries(luck, RICH)
	local rest = 1
	for step = #order, 2, -1 do
		rest = math.max(rest - Catch.share(skins, step, luck, world), 0)
		out[step] = left - rest ^ tries
		left = rest ^ tries
	end
	out[1] = left
	return out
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

function Catch.open(rng: Random, id: number, name: string, variant: number, world: number, luck: number, first: boolean?, least: number?, giant: boolean?, hot: number?, big: number?): Pet
	local size = math.max(roll(rng, false, luck * (if giant then 3 else 1), world), big or 1)
	local skin = Animals.better(Animals.better(variant, roll(rng, true, luck, world, if Worlds.List[world].Own then nil else hot)), least or 1)
	if first then
		size = math.max(size, 2)
	end
	return { Id = id, Name = name, Variant = skin, Size = size, Odds = Catch.odds(name, skin, size, world) }
end

function Catch.income(pet: Pet): number
	local info = Animals.ByName[pet.Name]
	return if info then info.Income * Animals.Variants[pet.Variant].Pay * Catch.Sizes[pet.Size].Pay else 0
end

function Catch.price(pet: Pet): number
	return Catch.income(pet) * Config.Pen.Sell
end

function Catch.title(pet: Pet): string
	local parts = {}
	local show = Animals.ByName[pet.Name].Show
	local variant = Animals.Variants[pet.Variant].Name
	if pet.Variant > 1 and string.sub(show, 1, #variant + 1) ~= variant .. " " then
		table.insert(parts, variant)
	end
	if pet.Size > 1 then
		table.insert(parts, Catch.Sizes[pet.Size].Name)
	end
	table.insert(parts, show)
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
