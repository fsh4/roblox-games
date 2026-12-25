--!strict
local Animals = require(script.Parent.Animals)
local Rarity = require(script.Parent.Rarity)
local Stampede = require(script.Parent.Stampede)
local Worlds = require(script.Parent.Worlds)

local Herd = {}

export type Entry = { Name: string, Weight: number, Rank: number }
export type Luck = { Boost: number, Gold: string?, First: boolean?, Stampede: boolean?, Wild: number?, Treat: number?, Guest: string?, Meteor: number? }

local BEFORE, AFTER, SECRET, OWN, GUEST, SERPENT = 0.22, 0.05, 1 / 700, 2.6, 1 / 45, 1 / 420

local pools: { { Entry } } = {}
local sums: { number } = {}
for index, world in Worlds.List do
	local pool, sum = {}, 0
	for _, info in Animals.List do
		if not info.Rare then
			local home = Worlds.Index[info.World]
			local share = if world.Any then (if home == index then OWN else (home / 9) ^ 2) elseif home == index then 1 elseif home == index - 1 then BEFORE elseif home == index + 1 then AFTER else 0
			if share > 0 then
				local weight = Rarity.List[info.Rarity].Weight * share
				sum += weight
				table.insert(pool, { Name = info.Name, Weight = weight, Rank = info.Rarity })
			end
		end
	end
	pools[index], sums[index] = pool, sum
end
Herd.Pools = pools

function Herd.chance(name: string, world: number): number
	local info = Animals.ByName[name]
	if info.Rare then
		return if info.Season then GUEST elseif info.Home then SERPENT else SECRET
	end
	for _, entry in pools[world] do
		if entry.Name == name then
			return entry.Weight / sums[world]
		end
	end
	return pools[world][1].Weight / sums[world]
end

local function draw(pool: { Entry }, roll: number, boost: number): string
	local sum = 0
	for _, entry in pool do
		sum += entry.Weight * (if entry.Rank >= 4 then boost else 1)
	end
	local at = roll * sum
	for _, entry in pool do
		at -= entry.Weight * (if entry.Rank >= 4 then boost else 1)
		if at < 0 then
			return entry.Name
		end
	end
	return pool[#pool].Name
end

function Herd.pick(seed: number, k: number, world: number, luck: Luck): (string, number)
	local rng = Random.new(seed * 5 + k * 613)
	local name = draw(pools[world], rng:NextNumber(), luck.Boost)
	local rare = rng:NextNumber()
	local roll = rng:NextNumber()
	if k > 2 and rare < SECRET * luck.Boost then
		name = "Unicorn"
	elseif k > 2 and world == Worlds.Index.Myth and rare < (SECRET + SERPENT) * luck.Boost then
		name = "WorldSerpent"
	elseif k > 2 and luck.Guest and 1 - rare < GUEST * math.min(luck.Boost, 4) then
		name = luck.Guest
	end
	local variant = 1
	local edge = 0
	for step = #Animals.Ladder, 2, -1 do
		local index = Animals.Ladder[step]
		local odds = Animals.Variants[index].Odds * luck.Boost
		if index == 2 and luck.Gold == name then
			odds *= 5
		end
		if luck.Stampede and Stampede.Luck[luck.Wild or 1] then
			odds *= 3
		end
		if luck.Stampede and Stampede.Look[luck.Wild or 1] == index then
			odds *= Stampede.Times
		end
		if Worlds.List[world].Lucky then
			odds *= 2
		end
		edge += odds
		if roll < edge then
			variant = index
			break
		end
	end
	if luck.Meteor == k then
		variant = 7
	end
	if luck.Treat == k then
		variant = Animals.better(variant, 4)
	end
	if luck.First then
		if k == 4 then
			variant = 2
		elseif k < 4 then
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
