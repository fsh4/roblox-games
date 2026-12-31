local Play = require("./play")
local Worlds, Herd, Animals, Catch, Rarity, Rebirth, Stations, Grip = Play.shared("Worlds"), Play.shared("Herd"), Play.shared("Animals"), Play.shared("Catch"), Play.shared("Rarity"), Play.shared("Rebirth"), Play.shared("Stations"), Play.shared("Grip")
local LUCK = { 2, 3, 3, 4, 5, 6, 7, 9, 11, 14, 18 }
local before = 0
for index, world in Worlds.List do
	local shares, text = Herd.shares(index), {}
	for rank, share in shares do
		table.insert(text, string.format("%s %.3g", string.sub(Rarity.List[rank].Name, 1, 3), share * 100))
	end
	local function skins(luck)
		local pay = 0
		for step, share in Catch.chances(true, luck, index) do
			pay += share * Animals.Variants[Animals.Ladder[step]].Pay
		end
		local size = 0
		for step, share in Catch.chances(false, luck, index) do
			size += share * Catch.Sizes[step].Pay
		end
		return pay, size
	end
	local plain = 0
	for _, entry in Herd.Pools[index] do
		plain += Herd.chance(entry.Name, index) * Animals.ByName[entry.Name].Income
	end
	local a, b = skins(1)
	local c, d = skins(LUCK[index])
	local pay = plain * c * d
	print(string.format("%-8s %s | plain %.4g skin %.2f size %.2f | luck %d: skin %.2f size %.2f crate %.4g (x%.1f)", world.Name, table.concat(text, " "), plain, a, b, LUCK[index], c, d, pay, pay / math.max(before, 1)))
	before = pay
end
