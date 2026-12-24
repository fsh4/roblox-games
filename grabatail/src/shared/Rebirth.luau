--!strict
local Worlds = require(script.Parent.Worlds)

export type Step = { Coins: number, World: number }

local Rebirth = { Coins = 0.5, Train = 0.5, Most = 10 }
local ROWS: { { any } } = { { "Savanna", 50000 }, { "Jungle", 2000000 }, { "Snow", 60000000 }, { "Dino", 1500000000 }, { "Moon", 40000000000 }, { "Myth", 800000000000 } }
local STEPS: { Step } = {}
for index, row in ROWS do
	STEPS[index] = { Coins = row[2], World = Worlds.Index[row[1]] }
end

function Rebirth.step(count: number): Step?
	if count >= Rebirth.Most then
		return nil
	end
	local last = #STEPS
	return STEPS[count + 1] or { Coins = STEPS[last].Coins * 20 ^ (count + 1 - last), World = STEPS[last].World }
end

function Rebirth.coins(count: number): number
	return 1 + count * Rebirth.Coins
end

function Rebirth.train(count: number): number
	return 1 + count * Rebirth.Train
end

function Rebirth.ready(count: number, coins: number, best: number): boolean
	local step = Rebirth.step(count)
	return step ~= nil and coins >= step.Coins and best >= Worlds.List[step.World].From
end

return Rebirth
