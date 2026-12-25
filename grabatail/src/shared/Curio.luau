--!strict
local Animals = require(script.Parent.Animals)
local Catch = require(script.Parent.Catch)
local Mutate = require(script.Parent.Mutate)
local Rigs = require(script.Parent.Data.AnimalRigs)

export type Row = { Value: number, Odds: number }

local Curio = {
	Heal = 0.32,
	Same = 45,
	Rage = 4.2,
	Fast = 0.24,
	Smash = 3,
	Reach = 260,
	Grow = 0.75,
}

local SCALE = { 1, 1.4, 1.85, 2.4, 3.1 }
local TALL, LONG = 19, 30
local GLOVE, MOST = 0.25, 0.5

Curio.Rows = {
	Size = {
		{ Value = 2, Odds = 0.857 },
		{ Value = 3, Odds = 0.12 },
		{ Value = 4, Odds = 0.02 },
		{ Value = 5, Odds = 0.003 },
	},
	Skin = {
		{ Value = 2, Odds = 0.7122 },
		{ Value = 5, Odds = 0.18 },
		{ Value = 3, Odds = 0.07 },
		{ Value = 8, Odds = 0.025 },
		{ Value = 6, Odds = 0.009 },
		{ Value = 4, Odds = 0.003 },
		{ Value = 7, Odds = 0.0008 },
	},
} :: { [string]: { Row } }

function Curio.luck(boost: number, glove: number): number
	return math.max(boost, 1) * (1 + glove * GLOVE)
end

function Curio.odds(kind: string, world: number, luck: number): { Row }
	local rows: { Row } = {}
	local rare = 0
	for index, row in Curio.Rows[kind] do
		local odds = if index == 1 then 0 else row.Odds * luck * (if kind == "Size" then Mutate.body(world, row.Value) else Mutate.rate(world, Animals.Step[row.Value]))
		rows[index] = { Value = row.Value, Odds = odds }
		rare += odds
	end
	if rare > MOST then
		for _, row in rows do
			row.Odds *= MOST / rare
		end
	end
	rows[1].Odds = 1 - math.min(rare, MOST)
	return rows
end

function Curio.roll(rng: Random, kind: string, world: number, luck: number): number
	local rows = Curio.odds(kind, world, luck)
	local dice = rng:NextNumber()
	for index = #rows, 2, -1 do
		dice -= rows[index].Odds
		if dice < 0 then
			return rows[index].Value
		end
	end
	return rows[1].Value
end

function Curio.apply(kind: string, value: number, size: number, variant: number): (number, number)
	if kind == "Size" then
		return math.max(size, value), variant
	end
	return size, Animals.better(variant, value)
end

function Curio.scale(size: number, tall: number, long: number): number
	if size <= 1 then
		return 1
	end
	return math.max(1.12 + size * 0.06, math.min(SCALE[size], TALL / math.max(tall, 1), LONG / math.max(long, 1)))
end

function Curio.of(name: string, size: number): number
	local body = Rigs[name].parts.Body
	return Curio.scale(size, body.pivot.Y + body.centre.Y + body.size.Y / 2, body.size.Z)
end

function Curio.name(kind: string, value: number): (string, string)
	if kind == "Size" then
		local row = Catch.Sizes[value]
		return row.Name, row.Color
	end
	local row = Animals.Variants[value]
	return row.Name, row.Color
end

function Curio.at(index: number, seed: number): boolean
	if index < 3 then
		return false
	end
	local group = index // 4
	return index % 4 == (if group == 0 then 3 else Random.new(seed * 5 + group * 311):NextInteger(2, 3))
end

return Curio
