local Play = {}
local Random = require("./engine").Random
local Pure = require("./pure")
local shared = Pure.load()
Play.shared = shared
local Sim, Road, Herd, Grip, Worlds, Animals, Config = shared("Sim"), shared("Road"), shared("Herd"), shared("Grip"), shared("Worlds"), shared("Animals"), shared("Config")
local Curio = shared("Curio")

function Play.run(seed, skill, profile, start, first)
	local road = Road.new(seed)
	local pool = Herd.Pools[Worlds.at(start)]
	local sim = Sim.new({ Road = road, Seed = seed * 17 + 3, Start = start, Name = if start == 0 then "Chicken" else pool[1].Name, Variant = 1, Max = Grip.max(profile.trained, profile.tails, profile.strong == true, profile.worn or Grip.best(profile.tails)), Glove = profile.glove, Luck = { Boost = tonumber(require("@lune/process").env.LUCK) or 1, First = first, Treat = profile.treat, Wild = profile.wild, Ease = profile.ease }, Tails = profile.tails, Gate = shared("Rebirth").gate(start, profile.births or 0, profile.best or 0) })
	local rng = Random.new(seed * 3)
	local dt = if first then 1 / 30 else 1 / 20
	local react = 0
	local steer = 0
	local bucks, dodge, wake = 0, true, 0
	local why
	local firstLeap
	local seen, looks = 0, 0
	local rolls = {}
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
								if item.Kind == "Rock" and math.abs(Road.where(item, sim.Clock + ahead / 70) - goal) < item.Half + 2 then value -= 5 * skill * (1.2 - ahead / 75) end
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
		if sim.Buck ~= 0 then
			if sim.Bucks ~= bucks then bucks, dodge, wake = sim.Bucks, rng:NextNumber() < 0.5 + 0.5 * skill, sim.BuckT - 0.55 + skill * 0.3 end
			if dodge and sim.BuckT < wake then steer = sim.Buck elseif steer * sim.Buck > 0 then steer = 0 end
		end
		if sim.Phase == "Aim" and sim.T > 0.6 and math.abs(sim.Swing) < 0.9 - skill * 0.6 and rng:NextNumber() < dt * (0.8 + skill * 4) then
			sim:tap()
		end
		if sim.Phase == "Drag" and sim.Lock and rng:NextNumber() < dt * (1.2 + skill * 5) * (if profile.quick then 4 elseif sim.Mount.Age > 2.5 or sim.Grip < sim.Max * 0.6 then 1 else 0.15) then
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
			if event[1] == "Lit" and event[2] == shared("Rift").Need then
				profile.calls = (profile.calls or 0) + 1
				local name, variant = shared("Rift").call(rng, rng:NextNumber() * 600, sim.S, profile.calls, sim.Luck.Boost)
				sim:call(900000 + profile.calls, name, variant)
			end
			if event[1] == "Grab" then
				sim.Fastest = math.min(sim.Fastest or math.huge, sim.Clock - (sim.Before or -9))
				sim.Before = sim.Clock
			end
			if event[1] == "Line" and event[2] >= shared("Conga").Need and not sim.Danced then
				local held = sim.Mount
				local value = Curio.roll(rng, "Skin", shared("Worlds").at(sim.S), 1)
				local size, variant = Curio.apply("Skin", value, held.Size, held.Variant)
				sim:prize(held.K, size, variant)
			end
			if event[1] == "Cube" then
				local kind = if event[2].Name == "CubeSize" then "Size" else "Skin"
				rolls[#rolls + 1] = { At = sim.Clock + 2.2, K = event[3].K, Kind = kind, Mount = event[3], Value = Curio.roll(rng, kind, shared("Worlds").at(sim.S), Curio.luck(sim:luck(), event[3].Name)) }
			end
		end
		table.clear(sim.Events)
		for index = #rolls, 1, -1 do
			local r = rolls[index]
			if sim.Clock >= r.At then
				table.remove(rolls, index)
				local size, variant = Curio.apply(r.Kind, r.Value, r.Mount.Size, r.Mount.Variant)
				sim:grow(r.K, size, variant, size == r.Mount.Size and variant == r.Mount.Variant)
			end
		end
		if sim.Phase == "Over" and sim.T > 0.5 then break end
	end
	return sim, why, seen / looks
end


return Play
