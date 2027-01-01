local Play = require("./play")
local Worlds, Herd, Animals, Catch = Play.shared("Worlds"), Play.shared("Herd"), Play.shared("Animals"), Play.shared("Catch")
local CRATE = { 2, 3, 3, 4, 5, 6, 7, 9, 11, 14, 18, 22 }
local ROWS = { { "free", 1 }, { "pass", 2 }, { "pass+2x", 4 }, { "pass+5x", 10 } }
local N = 60000
for index, world in Worlds.List do
	for _, row in ROWS do
		local seen, any, late, rare = {}, 0, 0, 0
		for k = 1, N do
			local name, variant = Herd.pick(k * 31, 6 + k % 40, index, { Boost = row[2] })
			local step = Animals.Step[variant]
			seen[step] = (seen[step] or 0) + 1
			if step > 1 then
				any += 1
			end
			if step >= 6 then
				late += 1
			end
			if Animals.ByName[name].Rarity >= 5 then
				rare += 1
			end
		end
		local text = {}
		for step = 2, #Animals.Ladder do
			table.insert(text, string.format("%s %.2f", string.sub(Animals.Variants[Animals.Ladder[step]].Name, 1, 4), (seen[step] or 0) / N * 100))
		end
		local chances = Catch.chances(true, CRATE[index] * row[2], index)
		print(string.format("%-8s %-8s road any %5.1f%% lava+ %5.2f%% leg+ %5.2f%% | crate any %5.1f%% | %s", world.Name, row[1], any / N * 100, late / N * 100, rare / N * 100, (1 - chances[1]) * 100, table.concat(text, " ")))
	end
end
