local process = require("@lune/process")
local Play = require("./play")
local start, trained, first, skill = tonumber(process.args[1]), tonumber(process.args[2]), process.args[3] == "first", tonumber(process.args[4] or 0.6)
local far, coins, time, cubes, loot = {}, {}, {}, 0, 0
local COUNT = 24
for seed = 1, COUNT do
	local sim = Play.run(seed, skill, { trained = trained, tails = {}, glove = "Bare" }, start, first)
	table.insert(far, sim.Top - start)
	table.insert(coins, sim.Coins)
	table.insert(time, sim.Clock)
	cubes += sim.Cubed or 0
	loot += sim.Looted or 0
end
table.sort(far)
table.sort(coins)
table.sort(time)
local mid = COUNT // 2
print(string.format("from %6d grip %8d skill %.1f: far %5d (p10 %d p90 %d) time %3ds coins %6d cubes %.1f loot %.2f", start, trained, skill, far[mid], far[3], far[22], time[mid], coins[mid], cubes / COUNT, loot / COUNT))
