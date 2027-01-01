local Play = require("./play")
local Grip, Worlds = Play.shared("Grip"), Play.shared("Worlds")
local from, to = tonumber(require("@lune/process").args[1]) or 2, tonumber(require("@lune/process").args[2]) or #Worlds.List
local function median(list)
	table.sort(list)
	return list[math.ceil(#list / 2)]
end
for index = from, to do
	local start = Worlds.List[index].From
	local line = {}
	for _, part in { 0.25, 0.5, 0.75, 0.95, 1, 1.5, 2.5 } do
		local far, time = {}, {}
		for seed = 1, 11 do
			local sim = Play.run(seed, 0.6, { trained = Grip.need(start) * part, tails = {}, glove = "Bare", births = 12, best = 200000 }, start + 12, false)
			table.insert(far, sim.Top - start)
			table.insert(time, sim.Clock)
		end
		table.insert(line, string.format("%.2f: %dm %ds", part, median(far), median(time)))
	end
	print(Worlds.List[index].Name, table.concat(line, " | "))
end
