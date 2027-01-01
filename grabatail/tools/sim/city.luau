local Play = require("./play")
local process = require("@lune/process")
local SETS = { now = Play.shared("Config").Ease, none = {} }
local TRAINED, TAILS = { 0, 20, 45, 110, 180, 250 }, { "Pig", "Cow", "Duck", "Horse", "Sheep", "Goat", "Squirrel" }
local COUNT = 24
for _, key in { "none", "now" } do
	local line, reach = {}, 0
	local bests = table.create(COUNT, 0)
	for ride = 1, 6 do
		local tops = {}
		for seed = 1, COUNT do
			local tails = {}
			for index = 1, math.min(ride, #TAILS) do tails[TAILS[index]] = 1 end
			local profile = { trained = TRAINED[ride], tails = tails, glove = if ride > 3 then "Garden" else "Bare", best = 0, ease = SETS[key][ride] }
			local sim = Play.run(seed * 31 + ride * 7, tonumber(process.args[1]) or 0, profile, 0, ride == 1)
			table.insert(tops, sim.Top)
			bests[seed] = math.max(bests[seed], sim.Top)
		end
		table.sort(tops)
		local there = 0
		for _, best in bests do there += if best >= 3000 then 1 else 0 end
		table.insert(line, string.format("%d m, %d%%", tops[COUNT // 2], 100 * there / COUNT))
	end
	print(key, "middle ride and share that has seen City, rides 1 to 6:", table.concat(line, " | "))
end
