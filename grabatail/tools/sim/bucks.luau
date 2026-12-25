local process = require("@lune/process")
local Play = require("./play")
local shared = Play.shared
local skill = tonumber(process.args[1]) or 0.6
local rows = { {0, 60, 0}, {0, 700, 3000}, {0, 9000, 14000}, {0, 200000, 33000} }
for index, row in rows do
	local far, bucks, lost, n = {}, 0, 0, 14
	for seed = 1, n do
		local tails = {}
		local sim = Play.run(seed * 31 + index, skill, { trained = row[2], tails = tails, glove = if index == 1 then "Bare" elseif index == 2 then "Cowboy" else "Goo", treat = 0 }, 0, false)
		table.insert(far, sim.S)
		bucks += sim.Bucks or 0
		lost += sim.Thrown or 0
	end
	table.sort(far)
	print(string.format("skill %.1f trained %d  median %d  p25 %d  p75 %d  bucks %.1f thrown %.1f", skill, row[2], far[n // 2], far[n // 4 + 1], far[n * 3 // 4], bucks / n, lost / n))
end
