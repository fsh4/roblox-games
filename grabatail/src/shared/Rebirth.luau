--!strict
local Worlds = require(script.Parent.Worlds)

export type Step = { Coins: number, World: number }

local Rebirth = { Coins = 0.5, Train = 0.5, Most = 10 }
local STEPS: { Step } = {
	{ Coins = 50000, World = 2 },
	{ Coins = 2000000, World = 3 },
	{ Coins = 60000000, World = 4 },
	{ Coins = 1500000000, World = 5 },
	{ Coins = 40000000000, World = 6 },
}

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
