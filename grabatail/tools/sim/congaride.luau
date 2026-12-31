local process = require("@lune/process")
local Play = require("./play")
local Conga, Stampede = Play.shared("Conga"), Play.shared("Stampede")
local function median(list)
	table.sort(list)
	return list[math.ceil(#list / 2)]
end
for _, skill in { 0.35, 0.6, 0.85 } do
	for _, row in { { 0, 1500 }, { 3012, 1500 }, { 8512, 6000 }, { 16512, 30000 }, { 40012, 170000 } } do
		for _, on in { false, true } do
			local got = { top = {}, clock = {}, leaps = {}, perfect = {}, miss = {}, gap = {}, coins = {}, luck = {} }
			local prizes, quickest = 0, math.huge
			for seed = 1, 15 do
				local sim = Play.run(seed, skill, { trained = row[2], tails = {}, glove = "Bare", wild = if on then 2 ^ (Stampede.Conga - 1) else nil }, row[1], false)
				table.insert(got.top, sim.Top - row[1])
				table.insert(got.clock, sim.Clock)
				table.insert(got.leaps, sim.Leaps)
				table.insert(got.perfect, sim.Perfects)
				table.insert(got.miss, sim.Misses)
				table.insert(got.coins, sim.Coins)
				table.insert(got.luck, sim:luck())
				prizes += if sim.Danced then 1 else 0
				quickest = math.min(quickest, sim.Fastest or math.huge)
			end
			print(string.format("%.2f from %5d %s  metres %5d  %3d s  leaps %2d  perfect %2d  miss %d  coins %d  luck %.1f  prize %d/15  fastest %.2f s", skill, row[1], if on then "CONGA" else "plain", median(got.top), median(got.clock), median(got.leaps), median(got.perfect), median(got.miss), median(got.coins), median(got.luck), prizes, quickest))
		end
	end
end
