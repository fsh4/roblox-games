local Random = require("./engine").Random
local Play = require("./play")
local Worlds, Herd, Animals, Catch, Rarity = Play.shared("Worlds"), Play.shared("Herd"), Play.shared("Animals"), Play.shared("Catch"), Play.shared("Rarity")
local N = 40000
local fails = 0
local function road(world, boost)
	local names, looks, income = {}, {}, 0
	for k = 1, N do
		local name, variant = Herd.pick(k * 31, 6 + k % 40, world, { Boost = boost })
		names[name] = (names[name] or 0) + 1
		local step = Animals.Step[variant]
		looks[step] = (looks[step] or 0) + 1
		income += Animals.ByName[name].Income
	end
	return names, looks, income / N
end
local function check(name, good, extra)
	if not good then
		fails += 1
		print("FAIL " .. name, extra)
	end
end
for _, world in { Worlds.Index.Rift, Worlds.Index.Myth, Worlds.Index.Dino } do
	local before, high = 0, 0
	for _, boost in { 1, 2, 10, 30, 100, 1000 } do
		local names, looks, income = road(world, boost)
		local list = {}
		for _, entry in Herd.Pools[world] do
			if world == Worlds.Index.Rift then
				table.insert(list, string.format("%s(%d) %.1f", entry.Name, entry.Rank, (names[entry.Name] or 0) / N * 100))
			end
		end
		local great = 0
		for step = 7, #Animals.Ladder do
			great += (looks[step] or 0) / N
		end
		print(string.format("%s x%d income %.0f best looks %.1f%% %s", Worlds.List[world].Name, boost, income, great * 100, table.concat(list, " ")))
		check("more luck never gives worse animals", income >= before * 0.98, boost)
		check("more luck never gives worse looks", great >= high - 0.004, boost)
		before, high = income, great
	end
end
for _, luck in { 30, 60, 300, 600, 3000, 30000 } do
	local skins, bodies = Catch.chances(true, luck, 11), Catch.chances(false, luck, 11)
	local line, pay = {}, 0
	for step, share in skins do
		pay += share * Animals.Variants[Animals.Ladder[step]].Pay
		table.insert(line, string.format("%s %.1f", string.sub(Animals.Variants[Animals.Ladder[step]].Name, 1, 5), share * 100))
	end
	local size = {}
	for step, share in bodies do
		table.insert(size, string.format("%.0f", share * 100))
	end
	print("rift crate luck " .. luck, string.format("pay %.1fx", pay), table.concat(line, " "), "sizes", table.concat(size, "/"))
end
local Rift = Play.shared("Rift")
for _, luck in { 1, 2, 10, 100 } do
	local rng, stag, calls, any, great = Random.new(4), 0, 0, 0, 0
	for index = 1, N do
		calls += 1
		local name, variant = Rift.call(rng, index * 7, Rift.From + 9000, calls, luck)
		if name == Rift.Pet then
			stag, calls = stag + 1, 0
		end
		any += if variant > 1 then 1 else 0
		great += if Animals.Step[variant] >= 7 then 1 else 0
	end
	print(string.format("rift chime x%d Star Stag %.1f%% any look %.1f%% best looks %.1f%%", luck, stag / N * 100, any / N * 100, great / N * 100))
end
print("lucky fails " .. fails)
