local process = require("@lune/process")
local Play = require("./play")
local Worlds, Grip, Gloves = Play.shared("Worlds"), Play.shared("Grip"), Play.shared("Gloves")
local skill = tonumber(process.args[1] or 0.6)
local from, to = tonumber(process.args[2] or 1), tonumber(process.args[3] or 10)
local GLOVE = { "Bare", "Garden", "Oven", "Cowboy", "Boxing", "Goo", "Diver", "Claw", "King", "Robot", "Rainbow" }
for world = from, to do
	local start, goal = Worlds.List[world].From, Worlds.List[world + 1].From
	local need = Grip.need(goal)
	local out = {}
	for _, times in { 0.5, 1, 1.5, 2, 3, 4, 6 } do
		local made, far = 0, {}
		for seed = 1, 16 do
			local sim = Play.run(seed * 31, skill, { trained = need * times - 500, tails = {}, glove = GLOVE[world] }, start, false)
			if sim.Top >= goal then
				made += 1
			end
			table.insert(far, (sim.Top - start) / (goal - start) * 100)
		end
		table.sort(far)
		table.insert(out, string.format("x%.1f %3d%% (%d)", times, made / 16 * 100, far[8]))
	end
	print(string.format("%-8s needs %.3g  %s", Worlds.List[world].Name, need, table.concat(out, "  ")))
end
