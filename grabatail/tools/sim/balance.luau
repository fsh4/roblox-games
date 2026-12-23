local Play = require("./play")
local shared, play = Play.shared, Play.run
local function median(list)
	table.sort(list)
	return list[math.ceil(#list / 2)]
end

local MODE, SKILL = require("@lune/process").args[1], tonumber(require("@lune/process").args[2])
local VIEW, LUCK = 0, 0
for _, skill in if MODE == "first" then { SKILL } else {} do
	local more = { 0, 0, 0, 0, 0 }
	local dist, time, coins, leaps, hits = {}, {}, {}, {}, { Grip = 0, Miss = 0 }
	for seed = 1, 40 do
		local sim, why, view = play(seed, skill, { trained = 0, tails = {}, glove = "Bare" }, 0, true)
		VIEW += view / 40; LUCK += sim:luck() / 40
		more[1] += sim.Misses; more[2] += sim.Bonks; more[3] += sim.Saves; more[4] += sim.Longest; more[5] += sim.Perfects
		table.insert(dist, sim.Top); table.insert(time, sim.Clock); table.insert(coins, sim.Coins); table.insert(leaps, sim.Leaps)
		hits[why or "Grip"] += 1
	end
	print(string.format("first run skill %.2f  dist med %d (max %d)  time %.0fs  coins %d  leaps %d  grip/miss %d/%d", skill, median(dist), dist[#dist], median(time), median(coins), median(leaps), hits.Grip, hits.Miss), string.format("miss %.1f bonk %.1f save %.1f chain %.1f perfect %.1f | p10 %d p90 %d", more[1] / 40, more[2] / 40, more[3] / 40, more[4] / 40, more[5] / 40, dist[4], dist[36]), string.format("in view %.1f luck %.2f", VIEW, LUCK))
end
