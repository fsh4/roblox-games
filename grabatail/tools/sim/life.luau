local Random = require("./engine").Random
local Play = require("./play")
local args = require("@lune/process").args
local shared = Play.shared
local Grip, Worlds, Catch, Cart, Config, Layout, Animals = shared("Grip"), shared("Worlds"), shared("Catch"), shared("Cart"), shared("Config"), shared("Pens"), shared("Animals")
local Stations, Intro = shared("Stations"), shared("Intro")
local Eggs, Goals, Fuse, Rebirth, Album = shared("Eggs"), shared("Goals"), shared("Fuse"), shared("Rebirth"), shared("Album")
local born = require("@lune/process").env.NOBIRTH == nil
local plain = require("@lune/process").env.PLAIN ~= nil
local gloves = shared("Gloves").List
local skill, hours, from, to = tonumber(args[1]), tonumber(args[2]), tonumber(args[3]), tonumber(args[4])
local loud = args[5] == "loud"
local env = require("@lune/process").env
local Stampede, Tug = shared("Stampede"), shared("Tug")
local EPOCH = 1766534400
local function road(at, kind)
	local lane = Stampede.Lanes.Road
	local t = EPOCH + at - lane.Shift
	return env.NOEVENTS == nil and t % lane.Every < Stampede.Kinds[kind].Long and Stampede.pick("Road", t // lane.Every) == kind
end
local function golden(at)
	return road(at, 2)
end
local lucky, rich, strong = tonumber(env.LUCK) or 1, tonumber(env.COIN) or 1, env.GRIP2 ~= nil
local work = tonumber(env.TRAIN) or 25
if env.GAIN then
	for index, value in string.split(env.GAIN, ",") do
		Config.Train.Gain[index] = tonumber(value)
	end
end
if env.PER then
	Config.Grip.PerMetre = tonumber(env.PER)
end
local function worn(p)
	return if p.births > 0 or env.WORNFREE then Grip.best(p.tails) else {}
end
local MARKS = { 5, 10, 20, 30, 45, 60, 90, 120, 180, 240, 360, 480, 720, 960, 1200, 1440 }

for seed = from, to do
	local p = { trained = 0, tails = {}, glove = "Bare", coins = 0, best = 0, pets = {}, slots = Layout.Least, bar = 1, world = 1, births = 0, album = {}, strong = strong }
	local rng = Random.new(seed * 77)
	local egg, goal, fused, gifts, paid = { Day = 0, Play = 0, Step = 1, Dream = 0, First = false, Hatched = 0 }, 1, 0, 0, 0
	local owned = { Bare = true }
	local total, mark, crates, seen, run, record = 0, 1, 0, table.create(#shared("Animals").Variants, 0), 0, 0
	while total < hours * 3600 do
		run += 1
		local start = 0
		for _, w in Worlds.List do
			if p.best >= w.From and not Rebirth.lock(Worlds.Index[w.Name], p.births, p.best) and Grip.max(p.trained, p.tails, strong, worn(p)) > 6 * Config.Grip.Drain * w.Drain then
				start = w.From
			end
		end
		p.worn = worn(p)
		p.ease = if p.births == 0 then (if env.EASE then ({ 0.5, 0.5, 0.55, 0.65, 0.75, 0.88 })[run] else Config.Ease[run]) else nil
		p.treat = if run == 4 then 6 else nil
		p.wild = if env.NOCONGA == nil and road(total, Stampede.Conga) then 2 ^ (Stampede.Conga - 1) else nil
		local sim = Play.run(run * 37 + seed * 1013, skill, p, start, run == 1)
		if sim.Danced then
			p.danced = (p.danced or 0) + 1
		end
		local safe = rng:NextNumber() < 0.45 and sim.Top - start > Config.Home.Metres
		local list, plains = sim.Cart, {}
		if #list == 0 then
			list = { Cart.cargo(0, sim.Last.Name, sim.Last.Variant, sim.Last.World) }
		elseif not safe then
			local top = Cart.best(list)
			for index, cargo in list do
				if index ~= top and not (cargo.Sure and sim.Danced) then
					table.insert(plains, cargo)
				end
			end
			local kept = { list[top] }
			for index, cargo in list do
				if cargo.Sure and index ~= top and sim.Danced then
					table.insert(kept, cargo)
				end
			end
			list = kept
		end
		local train = if run > 2 then work else 0
		for index, cargo in plains do
			local pet = { Id = 200000 + run * 20 + index, Name = cargo.Name, Variant = cargo.Variant, Size = cargo.Size, Odds = Catch.odds(cargo.Name, cargo.Variant, cargo.Size, cargo.World) }
			table.insert(p.pets, pet)
		end
		local spent = sim.Clock + 20 + #list * 2 + train
		total += spent
		local lift = rich * Rebirth.coins(p.births) * (if plain then 1 else Album.coins(p.album))
		for s = start, sim.Top, 50 do
			p.trained += Grip.train(s, s + 50) * Rebirth.train(p.births)
			p.rode = (p.rode or 0) + Grip.train(s, s + 50) * Rebirth.train(p.births)
		end
		p.gym = (p.gym or 0) + train * Config.Train.Gain[p.bar] / Stations.beat(p.bar).Slow * 1.3 * Rebirth.train(p.births)
		p.trained += train * Config.Train.Gain[p.bar] / Stations.beat(p.bar).Slow * 1.3 * Rebirth.train(p.births)
		local ride = Catch.total(p.pets) * Config.Ride.Share * (if golden(total - spent) then Config.Ride.Gold else 1) * math.min(sim.Clock, (sim.Top - start) / Config.Ride.Pace)
		p.from = p.from or { 0, 0, 0, 0 }
		p.from[1] += sim.Coins * lift
		p.from[2] += ride * lift
		p.from[3] += Catch.total(p.pets) * spent * lift
		p.coins += (sim.Coins + ride + Catch.total(p.pets) * spent) * lift
		local lobby = Stampede.Lanes.Lobby
		local turn = (EPOCH + total - lobby.Shift) // lobby.Every
		if env.NOEVENTS == nil and p.turn and turn ~= p.turn and Stampede.pick("Lobby", turn) == Stampede.Tug then
			for index in Tug.Rounds do
				p.tug = (p.tug or 0) + Tug.pay(Catch.total(p.pets) * lift, index)
				p.coins += Tug.pay(Catch.total(p.pets) * lift, index)
			end
			total += Stampede.Kinds[Stampede.Tug].Long
			p.coins += Catch.total(p.pets) * lift * Stampede.Kinds[Stampede.Tug].Long
			p.from[3] += Catch.total(p.pets) * lift * Stampede.Kinds[Stampede.Tug].Long
			p.tugs = (p.tugs or 0) + 1
		end
		p.turn = turn
		p.made = (p.made or 0) + (ride + Catch.total(p.pets) * spent) * lift
		p.best = math.max(p.best, sim.Top)
		if p.best >= 100000 and not p.heart then
			p.heart = true
			print(string.format("H %d", total / 60))
		end
		while p.world < Worlds.at(p.best) do
			p.world += 1
			print(string.format("W %d %d %d %d %d gym %d worn %.0f all %.0f", p.world, Grip.max(p.trained, p.tails, strong, worn(p)), total / 60, p.trained, p.bar, 100 * p.gym / (p.gym + p.rode), Grip.worn(p.tails, worn(p)) * 100, Grip.bonus(p.tails) * 100))
		end
		local bar = Config.Train.Price[p.bar + 1]
		if bar and p.coins >= bar then
			p.coins -= bar
			p.bar += 1
		end
		p.tails = sim.Tails
		for index, cargo in list do
			crates += 1
			local luck = sim:luck() * lucky * (if safe then 1 else 0.5) * (if crates % 10 == 0 then 2 else 1) * Album.luck(p.album)
			local least = if run >= 3 and index == #list and crates - 1 - seen[1] == 0 then 2 else 1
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
				owned[g.Id] = true
			end
		end
		local cost = Layout.price(p.slots)
		if cost and p.coins >= cost then
			p.coins -= cost
			p.slots = Layout.grow(p.slots)
		end
		while not plain and run >= Intro.from("Nest") and Eggs.now(egg) and total - (egg.Late or 0) >= Eggs.now(egg).At do
			local item = Eggs.now(egg)
			local name, world = Eggs.pick(rng, item, p.best)
			local pet = Catch.open(rng, 100000 + egg.Hatched, name, 1, world, item.Luck, false, item.Skin)
			egg.Hatched += 1
			if egg.First then
				egg.Step += 1
			end
			if not egg.First then
				egg.Late = total
			end
			egg.First = true
			p.tails[name] = bit32.bor(p.tails[name] or 0, bit32.lshift(1, pet.Variant - 1))
			gifts += Catch.income(pet)
			table.insert(p.pets, pet)
			if loud then
				print(string.format("egg %s %.1f min %s %d size %d %d/s of %d/s", item.Key, total / 60, name, pet.Variant, pet.Size, Catch.income(pet), Catch.total(p.pets)))
			end
		end
		local mix = if plain then nil else Fuse.first(p.pets)
		if mix then
			local mates = Fuse.mates(p.pets, mix)
			for index = 1, 3 do
				table.remove(p.pets, table.find(p.pets, mates[index]))
			end
			fused += 1
			mix.Variant = Fuse.next(mix.Variant)
			table.insert(p.pets, mix)
		end
		while #p.pets > p.slots do
			table.sort(p.pets, function(a, b) return Catch.income(a) > Catch.income(b) end)
			p.coins += Catch.price(table.remove(p.pets))
		end
		while not plain and Goals.List[goal] do
			local item = Goals.List[goal]
			local view = { Runs = run, Best = p.best, Tails = p.tails, Gloves = owned, Crates = crates, Slots = p.slots, Egg = egg, Bar = p.bar, Pets = p.pets, Rebirths = p.births, Fused = fused, Luckiest = record }
			if Goals.have(view, item.Kind) < item.Need then
				break
			end
			local pay = Goals.pay(item, Catch.total(p.pets) * lift)
			p.coins += pay
			p.from[4] += pay
			paid += pay
			goal += 1
			if loud then
				print(string.format("goal %d %.1f min %s +%d", goal - 1, total / 60, item.Text, pay))
			end
		end
		if loud and (run <= 8 or run % 15 == 0) then
			print(string.format("run %d %.0f min start %d to %d in %.0fs grip %d coins %d pen %d/s cart %d %s slots %d", run, total / 60, start, sim.Top, sim.Clock, Grip.max(p.trained, p.tails, strong, worn(p)), p.coins, Catch.total(p.pets), #list, p.glove, p.slots))
		end
		local step = if born then Rebirth.step(p.births) else nil
		if step and p.coins >= step.Coins * 1.2 and p.best >= Worlds.List[step.World].From then
			p.coins = 0
			p.trained *= Rebirth.keep(p.births)
			p.births += 1
			local all = p.from[1] + p.from[2] + p.from[3] + p.from[4]
			print(string.format("S road %d ride %d pen %d goals %d", 100 * p.from[1] / all, 100 * p.from[2] / all, 100 * p.from[3] / all, 100 * p.from[4] / all))
			p.from = nil
			p.from = { 0, 0, 0, 0 }
			print(string.format("R %d %d %d", p.births, total / 60, Grip.max(p.trained, p.tails, strong, worn(p))))
		end
		if not plain then
			for _, w in Worlds.List do
				p.album[w.Name] = Album.reach(p.tails, w.Name)
			end
			p.album.All = Album.reach(p.tails, "All")
		end
		while MARKS[mark] and total >= MARKS[mark] * 60 do
			print(string.format("M %d %d %d %d %d %d %d %s %d %d", MARKS[mark], Catch.total(p.pets) * lift, p.best, Grip.max(p.trained, p.tails, strong, worn(p)), p.slots, crates, shared("Gloves").Index[p.glove], table.concat(seen, " "), record, run), p.bar)
			mark += 1
		end
	end
	print(string.format("T tail tug %d times, %.1f%% of pen and ride pay", p.tugs or 0, 100 * (p.tug or 0) / math.max(p.made or 1, 1)))
end
