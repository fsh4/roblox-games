--!strict
local Animals = require(script.Parent.Animals)
local Grip = require(script.Parent.Grip)

export type Goal = { Kind: string, Need: number, Text: string, Icon: string, Coins: number, Minutes: number, Luck: number? }

local every = 0
for _, info in Animals.List do
	every += if info.Season then 0 else 1
end

local Goals = { Share = 0.4, Every = every }

local function g(kind: string, need: number, text: string, icon: string, coins: number, minutes: number, luck: number?): Goal
	return { Kind = kind, Need = need, Text = text, Icon = icon, Coins = coins, Minutes = minutes, Luck = luck }
end

Goals.List = {
	g("Runs", 1, "Grab a tail", "Hand", 100, 0.5),
	g("Crates", 3, "Open 3 crates", "Crate", 250, 0.5),
	g("Gloves", 2, "Buy a new glove", "GloveGarden", 300, 0.5),
	g("Slots", 8, "Make your pen bigger", "Barn", 400, 0.5),
	g("Best", 3000, "Reach the City", "Road", 500, 1, 3),
	g("Kinds", 7, "Find 7 different tails", "Tails", 1000, 1),
	g("Best", 6500, "Reach the Savanna", "Road", 1500, 1, 5),
	g("Rebirths", 1, "Rebirth once", "Crown", 2500, 1, 5),
	g("Hatched", 1, "Hatch your egg", "EggLucky", 4000, 1),
	g("Bar", 3, "Get a better pull up bar", "PullUp", 5000, 1),
	g("Hatched", 3, "Hatch 3 eggs", "EggStripe", 8000, 1, 5),
	g("Kinds", 16, "Find 16 different tails", "Tails", 10000, 1.5),
	g("Crates", 30, "Open 30 crates", "Crate", 12000, 1),
	g("Best", 11000, "Reach the Jungle", "Road", 20000, 1.5, 5),
	g("Fused", 1, "Mix 3 of the same pet", "CrateMix", 30000, 1),
	g("Luckiest", 1000, "Catch a 1 in 1,000", "Clover", 40000, 1),
	g("Gloves", 6, "Own 6 gloves", "GloveBoxing", 60000, 1),
	g("Hatched", 5, "Hatch 5 eggs", "EggGolden", 80000, 1.5),
	g("Best", 16500, "Reach the Coral Reef", "Road", 120000, 1.5, 5),
	g("Luckiest", 10000, "Catch a 1 in 10,000", "Clover", 150000, 1),
	g("Fused", 5, "Mix pets 5 times", "CrateMix", 200000, 1.5),
	g("Slots", 12, "Pen for 12 pets", "Barn", 250000, 1.5),
	g("Best", 23000, "Reach Snow Peaks", "Road", 400000, 1.5, 5),
	g("Kinds", 28, "Find 28 different tails", "Tails", 500000, 1.5),
	g("Shiny", 6, "Own 6 shiny pets", "Spark", 600000, 2, 5),
	g("Shiny", 10, "Own 10 shiny pets", "Spark", 1000000, 1.5),
	g("Best", 30500, "Reach Dino Valley", "Road", 2000000, 1.5, 5),
	g("Luckiest", 100000, "Catch a 1 in 100,000", "Clover", 3000000, 2),
	g("Hatched", 15, "Hatch 15 eggs", "EggCosmic", 5000000, 2),
	g("Kinds", 42, "Find 42 different tails", "Tails", 8000000, 2),
	g("Best", 39000, "Reach the Toy Box", "Road", 15000000, 2, 10),
	g("Crates", 80, "Open 80 crates", "Crate", 20000000, 2),
	g("Slots", 14, "Pen for 14 pets", "Barn", 25000000, 2),
	g("Fused", 10, "Mix pets 10 times", "CrateMix", 40000000, 2),
	g("Best", 48500, "Reach the Moon", "Road", 80000000, 2, 10),
	g("Kinds", 60, "Find 60 different tails", "Tails", 100000000, 2),
	g("Rebirths", 6, "Rebirth 6 times", "Crown", 200000000, 3, 15),
	g("Best", 59000, "Reach the Myth Temple", "Road", 500000000, 2, 15),
	g("Luckiest", 1000000, "Catch a 1 in 1,000,000", "Clover", 700000000, 3),
	g("Hatched", 25, "Hatch 25 eggs", "EggRainbow", 1000000000, 3),
	g("Kinds", 80, "Find 80 different tails", "Tails", 2000000000, 3),
	g("Rebirths", 7, "Rebirth 7 times", "Crown", 3000000000, 3, 15),
	g("Best", 75000, "Reach the Crystal Rift", "Road", 5000000000, 3, 20),
	g("Kinds", 90, "Find 90 different tails", "Tails", 10000000000, 4, 25),
	g("Best", 100000, "Reach the Storybook", "Road", 30000000000, 4, 25),
	g("Kinds", every, "Find every tail", "Tails", 60000000000, 5, 30),
	g("Best", 113500, "Read five pages", "Road", 120000000000, 5, 30),
} :: { Goal }

function Goals.have(profile: any, kind: string): number
	if kind == "Kinds" then
		local _, species = Grip.count(profile.Tails)
		return species
	elseif kind == "Gloves" then
		local count = 0
		for _ in profile.Gloves do
			count += 1
		end
		return count
	elseif kind == "Shiny" then
		local count = 0
		for _, pet in profile.Pets do
			count += if pet.Variant > 1 then 1 else 0
		end
		return count
	elseif kind == "Hatched" then
		return profile.Egg.Hatched
	end
	return profile[kind] or 0
end

function Goals.pay(goal: Goal, income: number): number
	return math.max(goal.Coins, math.floor(income * goal.Minutes * 60 * Goals.Share))
end

function Goals.skip(profile: any): number
	for index, goal in Goals.List do
		if Goals.have(profile, goal.Kind) < goal.Need then
			return index
		end
	end
	return #Goals.List + 1
end

return Goals
