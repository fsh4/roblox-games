local Play = require("./play")
local Worlds, Sim = Play.shared("Worlds"), Play.shared("Sim")
for _, case in { { 1, 0 }, { 1, 300 }, { 2, 2500 }, { 1, 9000 }, { 4, 34000 }, { 1, 110000 }, { 6, 420000 } } do
	local start = Worlds.List[case[1]].From
	local tames, lost, most, time, far, hist = 0, 0, 0, 0, 0, {}
	for seed = 1, 30 do
		local tame, count = Sim.tame, 0
		Sim.tame = function(self, ...)
			count += 1
			return tame(self, ...)
		end
		local sim = Play.run(seed, 0.6, { trained = case[2], tails = { Pig = 1, Cow = 1, Zebra = 1 }, glove = "Bare" }, start, false)
		Sim.tame = tame
		tames += count / 30
		lost += (count - #sim.Cart) / 30
		most = math.max(most, count)
		time += sim.Clock / 30
		far += (sim.Top - start) / 30
		table.insert(hist, count)
	end
	table.sort(hist)
	print(string.format("zone %d trained %6d: far %5.0f time %3.0f tamed %.1f (median %d, most %d) silently lost %.1f", case[1], case[2], far, time, tames, hist[15], most, lost))
end
