local Random = require("./engine").Random
local Pure = require("./pure")
local shared = Pure.load()
local Sim, Road, Herd, Grip, Worlds, Animals, Config = shared("Sim"), shared("Road"), shared("Herd"), shared("Grip"), shared("Worlds"), shared("Animals"), shared("Config")
local Layout = shared("Pens")

local function play(seed, skill, profile, start, first)
	local road = Road.new(seed)
	local pool = Herd.Pools[Worlds.at(start)]
	local sim = Sim.new({ Road = road, Seed = seed * 17 + 3, Start = start, Name = if start == 0 then "Chicken" else pool[1].Name, Variant = 1, Max = Grip.max(profile.trained, profile.tails, false), Glove = profile.glove, Luck = { Boost = 1, First = first }, Tails = profile.tails })
	local rng = Random.new(seed * 3)
	local dt = if first or MODE == 'first' then 1 / 30 else 1 / 20
	local react = 0
	local steer = 0
	local why
	local firstLeap
	local seen, looks = 0, 0
	while sim.Clock < 900 do
		react -= dt
		if react <= 0 then
			react = 0.12 + (1 - skill) * 0.5 * rng:NextNumber()
			local u = if sim.Phase == "Drag" then sim.Mount.U else sim.U
			local want = 0
			if sim.Phase == "Drag" then
				local best = -1e9
				local target
				for _, other in sim.Herd do
					if not other.Free and other.S > sim.Mount.S + 6 and (not target or other.S < target.S) then target = other end
				end
				for goal = -21, 21, 3 do
					local value = -math.abs(goal - u) * 0.05
					if target then value -= math.abs(goal - target.U) * 0.16 end
					for i = 0, 1 do
						for _, item in road:items((sim.S // 200) + i) do
							local ahead = item.S - sim.S
							if not sim.Taken[item.Key] and ahead > -2 and ahead < 75 then
								if item.Kind == "Rock" and math.abs(item.U - goal) < item.Half + 2 then value -= 5 * skill * (1.2 - ahead / 75) end
								if item.Kind ~= "Rock" and item.Kind ~= "Ramp" and math.abs(item.U - goal) < 4 then value += 0.35 end
							end
						end
					end
					if value > best then best, want = value, goal end
				end
			elseif sim.Lock then
				want = sim.Lock.U
			end
			want += (rng:NextNumber() - 0.5) * 10 * (1 - skill)
			steer = math.clamp((want - u) / 4, -1, 1)
			if math.abs(steer) < 0.25 then steer = 0 end
		end
		if sim.Phase == "Aim" and sim.T > 0.6 and math.abs(sim.Swing) < 0.9 - skill * 0.6 and rng:NextNumber() < dt * (0.8 + skill * 4) then
			sim:tap()
		end
		if sim.Phase == "Drag" and sim.Lock and rng:NextNumber() < dt * (1.2 + skill * 5) * (if sim.Mount.Age > 2.5 or sim.Grip < sim.Max * 0.6 then 1 else 0.15) then
			if math.abs(sim.Lock.U - sim.U) < 14 * skill + 4 then
				sim:tap()
				firstLeap = firstLeap or sim.Clock
			end
		elseif sim.Phase == "Tumble" and sim.Lock and rng:NextNumber() < dt * (3 + skill * 6) then
			sim:tap()
		end
		sim:step(dt, steer)
		looks += 1
		for _, other in sim.Herd do
			if other.S > sim.S and other.S < sim.S + 190 then seen += 1 end
		end
		for _, event in sim.Events do
			if event[1] == "Over" then why = event[2] end
		end
		table.clear(sim.Events)
		if sim.Phase == "Over" and sim.T > 0.5 then break end
	end
	return sim, why, seen / looks
end

local function median(list)
	table.sort(list)
	return list[math.ceil(#list / 2)]
end

local MODE, SKILL = require("@lune/process").args[1], tonumber(require("@lune/process").args[2])
local VIEW, LUCK = 0, 0
for _, skill in if MODE == "first" then { SKILL } else {} do
	local more = { 0, 0, 0, 0, 0 }
	local dist, time, coins, leaps, hits = {}, {}, {}, {}, { Grip = 0, Miss = 0 }
	for seed = 1, 40 do
		local sim, why, view = play(seed, skill, { trained = 0, tails = {}, glove = "Bare" }, 0, true)
		VIEW += view / 40; LUCK += sim:luck() / 40
		more[1] += sim.Misses; more[2] += sim.Bonks; more[3] += sim.Saves; more[4] += sim.Longest; more[5] += sim.Perfects
		table.insert(dist, sim.Top); table.insert(time, sim.Clock); table.insert(coins, sim.Coins); table.insert(leaps, sim.Leaps)
		hits[why or "Grip"] += 1
	end
	print(string.format("first run skill %.2f  dist med %d (max %d)  time %.0fs  coins %d  leaps %d  grip/miss %d/%d", skill, median(dist), dist[#dist], median(time), median(coins), median(leaps), hits.Grip, hits.Miss), string.format("miss %.1f bonk %.1f save %.1f chain %.1f perfect %.1f | p10 %d p90 %d", more[1] / 40, more[2] / 40, more[3] / 40, more[4] / 40, more[5] / 40, dist[4], dist[36]), string.format("in view %.1f luck %.2f", VIEW, LUCK))
end

for _, skill in if MODE == "long" then { SKILL } else {} do
	local Catch = shared("Catch")
	local p = { trained = 0, tails = {}, glove = "Bare", coins = 0, best = 0, pets = {}, slots = Layout.Least }
	local gloves = shared("Gloves").List
	local total, longest, seen = 0, 0, 1
	local rng = Random.new(77)
	print("skill", skill)
	local function clock() return string.format("%.0f min", total / 60) end
	for run = 1, 400 do
		local start = 0
		for _, w in Worlds.List do if p.best >= w.From and Grip.max(p.trained, p.tails, false) > 6 * Config.Grip.Drain * w.Drain then start = w.From end end
		local sim = play(run * 37 + 5, skill, p, start, run == 1)
		local spent = sim.Clock + 22
		total += spent
		longest = math.max(longest, sim.Clock)
		for s = start, sim.Top, 50 do p.trained += Grip.train(s, s + 50) end
		p.coins += sim.Coins + Catch.total(p.pets) * spent
		p.best = math.max(p.best, sim.Top)
		p.tails = sim.Tails
		local last = sim.Last
		local pet = Catch.open(rng, run, last.Name, last.Variant, last.World, sim:luck() * (if rng:NextNumber() < 0.5 then 0.5 else 1), run == 1)
		table.insert(p.pets, pet)
		if #p.pets > p.slots then
			table.sort(p.pets, function(a, b) return Catch.income(a) > Catch.income(b) end)
			p.coins += Catch.price(table.remove(p.pets))
		end
		local at = Worlds.at(p.best)
		if at > seen then seen = at; print(string.format("    %s: run %d, %s", Worlds.List[at].Name, run, clock())) end
		for i, g in gloves do
			if g.Price <= p.coins and i == shared("Gloves").Index[p.glove] + 1 then p.coins -= g.Price; p.glove = g.Id; print(string.format("    glove %s: run %d, %s", g.Id, run, clock())) end
		end
		local cost = Layout.price(p.slots)
		if cost and p.coins >= cost then p.coins -= cost; p.slots = Layout.grow(p.slots); print(string.format("    slot %d: run %d, %s", p.slots, run, clock())) end
		if run <= 6 or run == 10 or run % 20 == 0 then
			print(string.format("  run %d %s start %d to %d in %.0fs | grip %d coins %d (+%d) pen %d/s | %s luck %.1f 1 in %d", run, clock(), start, sim.Top, sim.Clock, Grip.max(p.trained, p.tails, false), p.coins, sim.Coins, Catch.total(p.pets), Catch.title(pet), sim:luck(), pet.Odds))
		end
		if total > 8 * 3600 then break end
	end
	print("  longest run", math.floor(longest))
end
