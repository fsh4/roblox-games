local Random = require("./engine").Random
local Play = require("./play")
local args = require("@lune/process").args
local shared = Play.shared
local Grip, Worlds, Catch, Cart, Config, Layout, Animals = shared("Grip"), shared("Worlds"), shared("Catch"), shared("Cart"), shared("Config"), shared("Pens"), shared("Animals")
local Stations = shared("Stations")
local gloves = shared("Gloves").List
local skill, hours, from, to = tonumber(args[1]), tonumber(args[2]), tonumber(args[3]), tonumber(args[4])
local loud = args[5] == "loud"
local MARKS = { 5, 10, 20, 30, 45, 60, 90, 120, 180, 240 }

for seed = from, to do
	local p = { trained = 0, tails = {}, glove = "Bare", coins = 0, best = 0, pets = {}, slots = Layout.Least, bar = 1, world = 1 }
	local rng = Random.new(seed * 77)
	local total, mark, crates, seen, run, record = 0, 1, 0, { 0, 0, 0, 0, 0, 0, 0 }, 0, 0
	while total < hours * 3600 do
		run += 1
		local start = 0
		for _, w in Worlds.List do
			if p.best >= w.From and Grip.max(p.trained, p.tails, false, Grip.best(p.tails)) > 6 * Config.Grip.Drain * w.Drain then
				start = w.From
			end
		end
		p.treat = if run == 4 then 6 else nil
		local sim = Play.run(run * 37 + seed * 1013, skill, p, start, run == 1)
		local safe = rng:NextNumber() < 0.45 and sim.Top - start > Config.Home.Metres
		local list = sim.Cart
		if #list == 0 then
			list = { Cart.cargo(0, sim.Last.Name, sim.Last.Variant, sim.Last.World) }
		elseif not safe then
			list = { list[Cart.best(list)] }
		end
		local train = if run > 2 then 15 else 0
		local spent = sim.Clock + 20 + #list * 2 + train
		total += spent
		for s = start, sim.Top, 50 do
			p.trained += Grip.train(s, s + 50)
		end
		p.trained += train * Config.Train.Gain[p.bar] / Stations.beat(p.bar).Slow * 1.3
		p.coins += sim.Coins + Catch.total(p.pets) * spent
		p.best = math.max(p.best, sim.Top)
		while p.world < Worlds.at(p.best) do
			p.world += 1
			print(string.format("W %d %d %d", p.world, Grip.max(p.trained, p.tails, false, Grip.best(p.tails)), total / 60))
		end
		local bar = Config.Train.Price[p.bar + 1]
		if bar and p.coins >= bar then
			p.coins -= bar
			p.bar += 1
		end
		p.tails = sim.Tails
		for index, cargo in list do
			crates += 1
			local luck = sim:luck() * (if safe then 1 else 0.5) * (if crates % 10 == 0 then 2 else 1)
			local least = if run >= 3 and index == #list and seen[2] + seen[3] + seen[4] + seen[5] + seen[6] + seen[7] == 0 then 2 else 1
			local pet = Catch.open(rng, crates, cargo.Name, cargo.Variant, cargo.World, luck, run == 1, least)
			seen[pet.Variant] += 1
			record = math.max(record, pet.Odds)
			table.insert(p.pets, pet)
			if #p.pets > p.slots then
				table.sort(p.pets, function(a, b) return Catch.income(a) > Catch.income(b) end)
				p.coins += Catch.price(table.remove(p.pets))
			end
		end
		for i, g in gloves do
			if g.Price <= p.coins and i == shared("Gloves").Index[p.glove] + 1 then
				p.coins -= g.Price
				p.glove = g.Id
			end
		end
		local cost = Layout.price(p.slots)
		if cost and p.coins >= cost then
			p.coins -= cost
			p.slots = Layout.grow(p.slots)
		end
		if loud and (run <= 8 or run % 15 == 0) then
			print(string.format("run %d %.0f min start %d to %d in %.0fs grip %d coins %d pen %d/s cart %d %s slots %d", run, total / 60, start, sim.Top, sim.Clock, Grip.max(p.trained, p.tails, false, Grip.best(p.tails)), p.coins, Catch.total(p.pets), #list, p.glove, p.slots))
		end
		while MARKS[mark] and total >= MARKS[mark] * 60 do
			print(string.format("M %d %d %d %d %d %d %d %s %d %d", MARKS[mark], Catch.total(p.pets), p.best, Grip.max(p.trained, p.tails, false, Grip.best(p.tails)), p.slots, crates, shared("Gloves").Index[p.glove], table.concat(seen, " "), record, run), p.bar)
			mark += 1
		end
	end
end
