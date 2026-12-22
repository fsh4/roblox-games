--!strict
local Animals = require(script.Parent.Animals)
local Worlds = require(script.Parent.Worlds)

local Herd = {}

local pools: { { string } } = {}
for index, world in Worlds.List do
	local pool = {}
	for _, info in Animals.List do
		if not info.Rare then
			local home = Worlds.Index[info.World]
			if world.Any then
				table.insert(pool, info.Name)
			elseif home == index then
				for _ = 1, 4 do
					table.insert(pool, info.Name)
				end
			elseif home == index - 1 then
				table.insert(pool, info.Name)
			end
		end
	end
	pools[index] = pool
end
Herd.Pools = pools

export type Luck = { Boost: number, Gold: string?, First: boolean? }

function Herd.pick(seed: number, k: number, world: number, luck: Luck): (string, number)
	local rng = Random.new(seed * 5 + k * 613)
	local pool = pools[world]
	local name = pool[rng:NextInteger(1, #pool)]
	local rare = rng:NextNumber()
	local roll = rng:NextNumber()
	if k > 2 and rare < luck.Boost / 300 then
		name = "Unicorn"
	end
	local variant = 1
	local edge = 0
	for index = #Animals.Variants, 2, -1 do
		local odds = Animals.Variants[index].Odds * luck.Boost
		if index == 2 and luck.Gold == name then
			odds *= 5
		end
		if world > 5 then
			odds *= 2
		end
		edge += odds
		if roll < edge then
			variant = index
			break
		end
	end
	if luck.First then
		if k == 5 then
			variant = 2
		elseif k < 5 then
			variant = 1
		end
	end
	return name, variant
end

function Herd.goldOfDay(day: number): string
	local list = {}
	for _, info in Animals.List do
		if not info.Rare then
			table.insert(list, info.Name)
		end
	end
	return list[(day * 7) % #list + 1]
end

return Herd
