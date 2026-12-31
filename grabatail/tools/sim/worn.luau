local Play = require("./play")
local shared = Play.shared
local Grip, Animals, Worlds, Rarity = shared("Grip"), shared("Animals"), shared("Worlds"), shared("Rarity")
print("power per tail in %, plain / golden / rainbow / void, then the need of the zone")
for index, world in Worlds.List do
	local low, high = nil, nil
	for _, info in Animals.List do
		if info.World == world.Name and not info.Season then
			if not low or info.Bonus < low.Bonus then
				low = info
			end
			if not high or info.Bonus > high.Bonus then
				high = info
			end
		end
	end
	local function row(info)
		local out = {}
		for _, variant in { 1, 2, 4, 11 } do
			table.insert(out, string.format("%.1f", Grip.power(info.Name, variant) * 100))
		end
		return info.Name .. " " .. Rarity.List[info.Rarity].Name .. " " .. table.concat(out, " / ")
	end
	print(index, world.Name, row(low), "|", row(high), "| need", math.floor(Grip.need(world.From)))
end
