local Random = require("./engine").Random
local Play = require("./play")
local Worlds, Animals, Mutate, Herd = Play.shared("Worlds"), Play.shared("Animals"), Play.shared("Mutate"), Play.shared("Herd")
local OLD = { Share = { 0, 0, 64, 28, 8, 0, 0, 0 }, Skin = { 1 / 16, 1 / 45, 1 / 120, 1 / 240, 1 / 500, 1 / 1200, 1 / 3000 } }
local NEW = { Share = { 0, 0, 45, 34, 16, 4.5, 0.5, 0 }, Skin = { 1 / 9, 1 / 25, 1 / 65, 1 / 130, 1 / 270, 1 / 650, 1 / 1600 } }
local function value(rule, index)
	local home, sum, pay = Worlds.List[index].Name, 0, 0
	for _, info in Animals.List do
		if info.World == home and not info.Rare then
			sum += rule.Share[info.Rarity]
			pay += rule.Share[info.Rarity] * info.Income
		end
	end
	local own, left, skin = if Worlds.List[index].Own then 8 else 1, 1, 0
	local before = 0
	for step = #rule.Skin, 1, -1 do
		local edge = math.max(before, rule.Skin[step] * Mutate.rate(index, step + 1) / own)
		skin += (edge - before) * Animals.Variants[Animals.Ladder[step + 1]].Pay
		before = edge
	end
	left -= before
	return pay / sum, skin + left, before
end
for index, world in Worlds.List do
	local plain = 0
	for _, entry in Herd.Pools[index] do
		plain += Herd.chance(entry.Name, index) * Animals.ByName[entry.Name].Income
	end
	local ranks = {}
	for _, info in Animals.List do
		if info.World == world.Name and not info.Rare then
			ranks[info.Rarity] = (ranks[info.Rarity] or 0) + 1
		end
	end
	local a, b = value(OLD, index)
	local c, d, any = value(NEW, index)
	local text = ""
	for rank = 1, 8 do
		text ..= (ranks[rank] or 0) .. " "
	end
	print(string.format("%-8s %s| common ride animal %.3g | old nap %.1fx (one zone lower for half) new nap %.1fx, special look %.0f%%", world.Name, text, plain, a * b / plain, c * d / plain, any * 100))
end
