--!strict
local Animals = require(script.Parent.Animals)
local Rarity = require(script.Parent.Rarity)
local Worlds = require(script.Parent.Worlds)

export type Egg = { Key: string, Show: string, At: number, Least: number, Ahead: number, Skin: number, Luck: number, Name: string? }
export type State = { Day: number, Play: number, Step: number, Dream: number, First: boolean, Hatched: number }

local LAST = #Worlds.List
while Worlds.List[LAST].Own do
	LAST -= 1
end
local Eggs = { Last = LAST, Sleep = 8 * 3600, Again = 20 * 3600 }

Eggs.First = { Key = "EggLucky", Show = "Lucky Egg", At = 36, Least = 5, Ahead = 0, Skin = 1, Luck = 0, Name = "GoldenPoodle" } :: Egg
Eggs.List = {
	{ Key = "EggSpotty", Show = "Spotty Egg", At = 120, Least = 2, Ahead = 0, Skin = 1, Luck = 1.5 },
	{ Key = "EggStripe", Show = "Stripe Egg", At = 300, Least = 2, Ahead = 0, Skin = 1, Luck = 1.5 },
	{ Key = "EggCandy", Show = "Candy Egg", At = 600, Least = 2, Ahead = 0, Skin = 5, Luck = 1.5 },
	{ Key = "EggGolden", Show = "Golden Egg", At = 1080, Least = 3, Ahead = 0, Skin = 2, Luck = 1.5 },
	{ Key = "EggCrystal", Show = "Crystal Egg", At = 1800, Least = 3, Ahead = 0, Skin = 3, Luck = 1.5 },
	{ Key = "EggCosmic", Show = "Cosmic Egg", At = 2700, Least = 4, Ahead = 0, Skin = 1, Luck = 1.5 },
	{ Key = "EggRainbow", Show = "Rainbow Egg", At = 4200, Least = 4, Ahead = 0, Skin = 2, Luck = 2 },
} :: { Egg }
Eggs.Dream = { Key = "EggDream", Show = "Dream Egg", At = 0, Least = 4, Ahead = 1, Skin = 2, Luck = 3 } :: Egg

function Eggs.now(state: State): Egg?
	return if state.First then Eggs.List[state.Step] else Eggs.First
end

function Eggs.pool(egg: Egg, best: number): ({ Animals.Info }, number)
	if egg.Name then
		local info = Animals.ByName[egg.Name]
		return { info }, Worlds.Index[info.World]
	end
	local world = math.min(Worlds.at(best) + egg.Ahead, LAST)
	local rows: { Animals.Info } = {}
	for least = egg.Least, 1, -1 do
		for _, info in Animals.List do
			if info.World == Worlds.List[world].Name and not info.Rare and not info.Season and info.Rarity >= least and Rarity.List[info.Rarity].Weight > 0 then
				table.insert(rows, info)
			end
		end
		if #rows > 0 then
			break
		end
	end
	return rows, world
end

function Eggs.pick(rng: Random, egg: Egg, best: number): (string, number)
	local rows, world = Eggs.pool(egg, best)
	local sum = 0
	for _, info in rows do
		sum += Rarity.List[info.Rarity].Weight
	end
	local dice = rng:NextNumber() * sum
	for _, info in rows do
		dice -= Rarity.List[info.Rarity].Weight
		if dice <= 0 then
			return info.Name, world
		end
	end
	return rows[#rows].Name, world
end

return Eggs
