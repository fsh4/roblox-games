local Play = require("./play")
local Random = require("./engine").Random
local args = require("@lune/process").args
local shared = Play.shared
local Worlds, Story, Animals, Config, Grip, Rebirth, Catch = shared("Worlds"), shared("Story"), shared("Animals"), shared("Config"), shared("Grip"), shared("Rebirth"), shared("Catch")
local skill, count = tonumber(args[1]) or 0.6, tonumber(args[2]) or 24
local function pay(name, variant)
	return Animals.ByName[name].Income * Animals.Variants[variant].Pay
end
for _, ease in { 1, 2, 4, 8 } do
	for _, index in { Story.Index - 1, Story.Index } do
		local w = Worlds.List[index]
		local base = Config.Grip.Drain * Worlds.List[Story.Index].Drain * 6 * ease
		local low, high = 0, 1e16
		for _ = 1, 60 do
			local mid = (low + high) / 2
			if Grip.max(mid, {}, false, {}) < base then low = mid else high = mid end
		end
		local rng = Random.new(ease * 7 + index)
		local far, clock, pages, rate, coins = {}, 0, 0, 0, 0
		for seed = 1, count do
			local sim = Play.run(seed * 41 + ease, skill, { trained = high, tails = {}, glove = "Rainbow", best = w.From + 10, births = 8 }, w.From, false)
			local long = sim.Top - w.From
			table.insert(far, long)
			clock += sim.Clock
			coins += sim.Coins
			local held = pay(sim.Last.Name, sim.Last.Variant)
			if index == Story.Index then
				for page = 1, 40 do
					if Story.place(page) <= sim.Top then
						pages += 1
						local name, variant = Story.call(rng, 2, page, 0, 1)
						held = math.max(held, pay(name, variant))
					end
				end
			end
			rate += held
		end
		table.sort(far)
		print(string.format("grip %.1e  %-6s middle %5d m  best %6d m  ride %3d s  pages %.1f  pet %.0f/s  coins %.0f", base, w.Name, far[count // 2], far[count], clock / count, pages / count, rate / count, coins / count))
	end
end
