--!strict
local Worlds = require(script.Parent.Worlds)

export type Step = { Coins: number, World: number }

local Rebirth = { First = 0.5, More = 0.5, Old = 6, Keep = 0.5, Rest = 0.1, Most = 11 }
local ROWS: { { any } } = { { "Savanna", 10000 }, { "Jungle", 150000 }, { "Reef", 2000000 }, { "Snow", 40000000 }, { "Toy", 600000000 }, { "Moon", 9000000000 }, { "Myth", 120000000000 }, { "Myth", 1000000000000 } }
local STEPS: { Step } = {}
for index, row in ROWS do
	STEPS[index] = { Coins = row[2], World = Worlds.Index[row[1]] }
end

function Rebirth.step(count: number): Step?
	if count >= Rebirth.Most then
		return nil
	end
	local last = #STEPS
	return STEPS[count + 1] or { Coins = STEPS[last].Coins * 4 ^ (count + 1 - last), World = STEPS[last].World }
end

function Rebirth.coins(count: number): number
	return if count < 1 then 1 else 1 + Rebirth.First + (count - 1) * Rebirth.More
end
Rebirth.train = Rebirth.coins

function Rebirth.keep(count: number): number
	return if count == 0 then Rebirth.Keep else Rebirth.Rest
end

function Rebirth.ready(count: number, coins: number, best: number): boolean
	local step = Rebirth.step(count)
	return step ~= nil and coins >= step.Coins and best >= Worlds.List[step.World].From
end

function Rebirth.lock(world: number, count: number, best: number): number?
	local need = Worlds.List[world].Rebirth
	if not need or count >= need or (best >= Worlds.List[world].From and (not Worlds.List[world].Own or count >= Rebirth.Old)) then
		return nil
	end
	return need
end

function Rebirth.opens(count: number, best: number): (Worlds.World?, number)
	local found: Worlds.World?, least = nil, math.huge
	for index, world in Worlds.List do
		local need = Rebirth.lock(index, count, best)
		if need and need < least then
			found, least = world, need
		end
	end
	return found, least
end

function Rebirth.gate(start: number, count: number, best: number): number?
	for index = Worlds.at(math.max(start, 0)) + 1, #Worlds.List do
		if Rebirth.lock(index, count, best) then
			return Worlds.List[index].From
		end
	end
	return nil
end

return Rebirth
