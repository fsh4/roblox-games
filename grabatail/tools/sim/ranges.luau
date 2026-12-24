local process = require("@lune/process")
local Play = require("./play")
local Grip = Play.shared("Grip")
local skill = tonumber(process.args[1]) or 0.6
local quick, own = process.args[2] == "quick", {}
if process.args[3] == "own" then
	for _, info in Play.shared("Animals").List do own[info.Name] = 127 end
end
local function median(list)
	table.sort(list)
	return list[math.ceil(#list / 2)]
end
for _, row in { { 3012, 1500 }, { 8512, 6000 }, { 16512, 20000 }, { 27012, 60000 }, { 40012, 170000 }, { 0, 1500 }, { 0, 6000 }, { 0, 60000 }, { 0, 600000 } } do
	local tops, clocks, perfects, leaps, misses, coins = {}, {}, {}, {}, {}, {}
	for seed = 1, 13 do
		local sim = Play.run(seed, skill, { trained = row[2], tails = table.clone(own), glove = "Bare", quick = quick }, row[1], false)
		table.insert(tops, sim.Top); table.insert(clocks, sim.Clock); table.insert(perfects, sim.Perfects); table.insert(leaps, sim.Leaps); table.insert(misses, sim.Misses); table.insert(coins, sim.Coins)
	end
	print(string.format("skill %.2f from %d grip %d: top %d (max %d) %ds, leaps %d perfect %d miss %d coins %d, need at top %d", skill, row[1], row[2], median(tops), tops[13], median(clocks), median(leaps), median(perfects), median(misses), median(coins), Grip.need(median(tops))))
end
