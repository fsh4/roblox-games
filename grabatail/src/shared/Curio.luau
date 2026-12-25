--!strict
local Animals = require(script.Parent.Animals)
local Catch = require(script.Parent.Catch)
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

Curio.Rows = {
	Size = {
		{ Value = 2, Odds = 0.76 },
		{ Value = 3, Odds = 0.2 },
		{ Value = 4, Odds = 0.036 },
		{ Value = 5, Odds = 0.004 },
	},
	Skin = {
		{ Value = 2, Odds = 0.6 },
		{ Value = 5, Odds = 0.23 },
		{ Value = 3, Odds = 0.11 },
		{ Value = 8, Odds = 0.04 },
		{ Value = 6, Odds = 0.014 },
		{ Value = 4, Odds = 0.0045 },
		{ Value = 7, Odds = 0.0015 },
	},
} :: { [string]: { Row } }

function Curio.roll(rng: Random, kind: string): number
	local rows = Curio.Rows[kind]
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
