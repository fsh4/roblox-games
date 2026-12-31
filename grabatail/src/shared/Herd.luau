--!strict
local Animals = require(script.Parent.Animals)
local Rarity = require(script.Parent.Rarity)
local Mutate = require(script.Parent.Mutate)
local Stampede = require(script.Parent.Stampede)
local Worlds = require(script.Parent.Worlds)

local Herd = {}

export type Entry = { Name: string, Weight: number, Rank: number }
export type Luck = { Boost: number, Gold: string?, First: boolean?, Shut: { [string]: boolean }?, Ease: number?, Stampede: boolean?, Wild: number?, Treat: number?, Guest: string?, Meteor: number? }

local HARD = 0.1
local CAPS = { 0, 0.3, 0.18, 0.14, 0.1, 0.075, 0.05, 0.035, 0.025, 0.025, 0.015 }
local BEFORE, AFTER, SECRET, OWN, GUEST, SERPENT = 0.22, 0.05, 1 / 1500, 2.6, 1 / 90, 1 / 900
local PLAIN, DOZE, DREAM = 5, 3, 4
local GUESTS = { Reindeer = "Snow" } :: { [string]: string }

local kin: { [string]: { [number]: number } } = {}
for _, info in Animals.List do
	if not info.Rare then
		local row = kin[info.World] or {}
		row[info.Rarity] = (row[info.Rarity] or 0) + 1
		kin[info.World] = row
	end
end

local pools: { { Entry } } = {}
local calm: { { Entry } } = {}
local sums: { number } = {}
for index, world in Worlds.List do
	local pool, sum = {}, 0
	for _, info in Animals.List do
		if not info.Rare then
			local home = Worlds.Index[info.World]
			local share = if world.Own or Worlds.List[home] and Worlds.List[home].Own then (if home == index then 1 else 0) elseif world.Any then (if home == index then OWN else (home / 9) ^ 2) elseif home == index then 1 elseif home == index - 1 then BEFORE elseif home == index + 1 then AFTER else 0
			if share > 0 then
				local weight = Rarity.List[info.Rarity].Weight / kin[info.World][info.Rarity] * share
				sum += weight
				table.insert(pool, { Name = info.Name, Weight = weight, Rank = info.Rarity })
			end
		end
	end
	pools[index], sums[index] = pool, sum
	local low = math.huge
	for _, entry in pool do
		low = math.min(low, entry.Rank)
	end
	calm[index] = {}
	for _, entry in pool do
		if entry.Rank <= low + 1 then
			table.insert(calm[index], entry)
		end
	end
end
Herd.Pools = pools
Herd.Plain = PLAIN

function Herd.guest(guest: string?, world: number): string?
	return if guest and GUESTS[guest] == Worlds.List[world].Name then guest else nil
end

function Herd.shares(world: number): { number }
	local shares = table.create(#Rarity.List, 0)
	if Worlds.List[world].Own then
		for _, entry in pools[world] do
			shares[entry.Rank] += entry.Weight / sums[world]
		end
		return shares
	end
	local rest = 1 - SECRET
	shares[Animals.ByName.Unicorn.Rarity] += SECRET
	if world == Worlds.Index.Myth then
		rest -= SERPENT
		shares[Animals.ByName.WorldSerpent.Rarity] += SERPENT
	end
	for _, entry in pools[world] do
		shares[entry.Rank] += entry.Weight / sums[world] * rest
	end
	return shares
end

function Herd.chance(name: string, world: number): number
	local info = Animals.ByName[name]
	if info.Called then
		return info.Called
	elseif info.Rare then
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

function Herd.dozes(k: number, luck: Luck): boolean
	return k > PLAIN and k % DOZE == 0 and Stampede.slumber(luck.Wild)
end

function Herd.pick(seed: number, k: number, world: number, luck: Luck): (string, number)
	local rng = Random.new(seed * 5 + k * 613)
	local name = draw(if k <= PLAIN then calm[world] else pools[world], rng:NextNumber(), luck.Boost * (if Herd.dozes(k, luck) then DREAM else 1))
	local rare = rng:NextNumber()
	local roll = rng:NextNumber()
	if luck.First and k >= 4 and k <= 6 then
		return name, 2
	elseif k <= PLAIN then
		return name, 1
	end
	local own = Worlds.List[world].Own
	if not own then
		if rare < SECRET * luck.Boost then
			name = "Unicorn"
		elseif world == Worlds.Index.Myth and rare < (SECRET + SERPENT) * luck.Boost then
			name = "WorldSerpent"
		elseif 1 - rare < GUEST * math.min(luck.Boost, 2) then
			name = Herd.guest(luck.Guest, world) or name
		end
	end
	local variant = 1
	local edge = 0
	for step = #Animals.Ladder, 2, -1 do
		local index = Animals.Ladder[step]
		local odds = Animals.Variants[index].Odds * (if own then HARD else luck.Boost * Mutate.rate(world, step))
		if own then
			edge += odds
			if roll < edge then
				variant = index
				break
			end
			continue
		end
		if index == 2 and luck.Gold == name then
			odds *= 5
		end
		if Stampede.lucky(luck.Wild) then
			odds *= 3
		end
		odds *= Stampede.heat(luck.Wild, index)
		if Worlds.List[world].Lucky then
			odds *= 2
		end
		odds = math.min(odds, CAPS[step])
		edge += odds
		if roll < edge then
			variant = index
			break
		end
	end
	if luck.Meteor == k then
		variant = Mutate.star(world)
	end
	if luck.Treat == k then
		variant = Animals.better(variant, 5)
	end
	return name, variant
end

function Herd.goldOfDay(day: number): string
	local list = {}
	for _, info in Animals.List do
		if not info.Rare and info.World ~= "Rift" then
			table.insert(list, info.Name)
		end
	end
	return list[(day * 7) % #list + 1]
end

return Herd
