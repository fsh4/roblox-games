local Play = require("./play")
local Random = require("./engine").Random
local shared = Play.shared
local Rift, Story, Animals = shared("Rift"), shared("Story"), shared("Animals")
local function pay(name, variant)
	return Animals.ByName[name].Income * Animals.Variants[variant].Pay
end
local rng = Random.new(5)
local function show(title, roll)
	local list, all = {}, 0
	for i = 1, 20000 do
		local value = roll(i)
		list[i] = value
		all += value
	end
	table.sort(list)
	print(string.format("%-12s middle %9.0f/s  mean %9.0f/s  top 1%% %10.0f/s", title, list[10000], all / 20000, list[19800]))
end
show("rift call", function(i) return pay(Rift.call(rng, i * 37, Rift.From + 12000, 0, 1)) end)
show("rift deep", function(i) return pay(Rift.call(rng, i * 37, Rift.From + 24000, 0, 1)) end)
show("gold page", function() local n, v = Story.call(rng, Story.Gold, 1, 0, 1) return pay(n, v) end)
show("star page", function() local n, v = Story.call(rng, Story.Star, 1, 0, 1) return pay(n, v) end)
show("fifth page", function() local n, v = Story.call(rng, Story.Star, 5, 0, 1) return pay(n, v) end)
