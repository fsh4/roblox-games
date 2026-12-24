local Play = {}
local Random = require("./engine").Random
local Pure = require("./pure")
local shared = Pure.load()
Play.shared = shared
local Sim, Road, Herd, Grip, Worlds, Animals, Config = shared("Sim"), shared("Road"), shared("Herd"), shared("Grip"), shared("Worlds"), shared("Animals"), shared("Config")

function Play.run(seed, skill, profile, start, first)
	local road = Road.new(seed)
	local pool = Herd.Pools[Worlds.at(start)]
	local sim = Sim.new({ Road = road, Seed = seed * 17 + 3, Start = start, Name = if start == 0 then "Chicken" else pool[1].Name, Variant = 1, Max = Grip.max(profile.trained, profile.tails, false, Grip.best(profile.tails)), Glove = profile.glove, Luck = { Boost = 1, First = first, Treat = profile.treat }, Tails = profile.tails })
	local rng = Random.new(seed * 3)
	local dt = if first then 1 / 30 else 1 / 20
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
			if sim.Buck ~= 0 and rng:NextNumber() < skill then steer = sim.Buck end
			for i = 0, 1 do
				for _, item in road:items((sim.S // 200) + i) do
					if item.Kind == "Riddle" and not sim.Taken[item.Key] and item.S > sim.S and item.S - sim.S < 160 then
						local right = rng:NextNumber() < 0.6 + skill * 0.4
						local side = if (item.Name == "Left") == right then -11 else 11
						steer = math.clamp((side - u) / 4, -1, 1)
					end
				end
			end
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
		end
		table.clear(sim.Events)
		if sim.Phase == "Over" and sim.T > 0.5 then break end
	end
	return sim, why, seen / looks
end


return Play
