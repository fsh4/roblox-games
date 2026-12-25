local Play = require("./play")
local Random = require("./engine").Random
local Sim, Road, Grip, Ease = Play.shared("Sim"), Play.shared("Road"), Play.shared("Grip"), Play.shared("Ease")
local function ride(seed, delay, helped)
	local rng = Random.new(seed)
	local sim = Sim.new({ Road = Road.new(seed), Seed = seed * 17 + 3, Start = -34, Name = "Pig", Variant = 1, Max = 500, Glove = "Bare", Luck = { Boost = 1, First = false, Calm = true }, Tails = {} })
	local ease = Ease.new()
	ease:start(if helped then 0 else 99)
	local dt, rate, want, real = 1 / 60, 1, 1, 0
	local past, leaps, caught, slow = {}, 0, 0, 0
	local steer, aimed = 0, 0
	while sim.Phase ~= "Over" and real < 90 and leaps < 6 do
		real += dt
		rate += (want - rate) * math.min(1, dt * 14)
		slow += if rate < 0.95 and helped then dt else 0
		local lock = sim.Lock
		table.insert(past, { P = sim.Phase, Side = if lock then lock.U - sim.U else nil, Cool = sim.Cool })
		local seen = past[math.max(1, #past - math.floor(delay / dt))]
		if rng:NextNumber() < dt * 6 then
			local side = (seen.Side or 0) + (rng:NextNumber() - 0.5) * 7
			steer = if side > 2 then 1 elseif side < -2 then -1 else 0
		end
		if seen.P == "Aim" and sim.Phase == "Aim" and sim.T > 1.6 then
			sim:tap()
		elseif sim.Phase == "Drag" and seen.P == "Drag" and seen.Side and seen.Cool == 0 and math.abs(seen.Side) < 13 then
			aimed += dt
			if aimed > 0.25 and rng:NextNumber() < dt * 3 then
				local before = sim.Phase
				sim:tap()
				if sim.Phase == "Leap" and before ~= "Leap" then
					leaps += 1
					aimed = 0
				end
			end
		elseif sim.Phase == "Tumble" and seen.P == "Tumble" and seen.Side and rng:NextNumber() < dt * 3 then
			sim:tap()
		end
		local was = sim.Leaps
		sim:step(dt * rate, steer)
		caught += sim.Leaps - was
		table.clear(sim.Events)
		local next = ease:step({ Phase = sim.Phase, Cool = sim.Cool, T = sim.T, Side = if sim.Lock then math.abs(sim.Lock.U - sim.U) else nil }, dt)
		want = next or want
	end
	for _ = 1, 90 do
		if sim.Phase ~= "Leap" then break end
		local was = sim.Leaps
		sim:step(dt * rate, steer)
		caught += sim.Leaps - was
	end
	return leaps, caught, slow
end
local fair = true
for _, delay in { 0.25, 0.45, 0.65 } do
	local line = {}
	for _, helped in { false, true } do
		local leaps, caught, slow = 0, 0, 0
		for seed = 1, 120 do
			local a, b, c = ride(seed, delay, helped)
			leaps += a
			caught += b
			slow += c
		end
		line[#line + 1] = caught / leaps
		print(string.format("delay %.2f %s  leaps %.1f  caught %.0f%%  slow time %.1fs a ride", delay, if helped then "eased" else "plain", leaps / 120, caught / leaps * 100, slow / 120))
	end
	fair = fair and line[2] > line[1]
end
print(if fair then "ease ok" else "1 failed")
