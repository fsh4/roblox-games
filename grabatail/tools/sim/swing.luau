local Random = require("./engine").Random
local Pure = require("./pure")
local shared = Pure.load()
local Swing, Sim, Road, Animals, Config, Worlds = shared("Swing"), shared("Sim"), shared("Road"), shared("Animals"), shared("Config"), shared("Worlds")
local fails = 0
local function check(name, ok, got)
	if not ok then
		fails += 1
		print("FAIL", name, got)
	end
end

for _, calm in { false, true } do
	local tag = if calm then "calm " else "fast "
	local shares, level, last, whole = {}, 0, nil, 0
	for i = 0, 9000 do
		local t = i / 1000
		local x, now, _, gone = Swing.at(t, calm)
		if gone then
			whole = t
			break
		end
		check(tag .. "tail stays in range", x >= -1 and x <= 1, x)
		check(tag .. "tail never jumps", last == nil or math.abs(x - last) < 0.02, t)
		check(tag .. "level only grows", now >= level, t)
		level, last = now, x
		local how = Swing.judge(t, calm)
		shares[now] = shares[now] or { Perfect = 0, Good = 0, Slip = 0, All = 0 }
		shares[now][how] += 1
		shares[now].All += 1
		if x == 0 then
			check(tag .. "centre is perfect", how == "Perfect", t)
		end
	end
	check(tag .. "three levels", level == 3, level)
	for k, row in shares do
		print(string.format("%slevel %d: perfect %.0f%% good %.0f%% slip %.0f%% (%.2f s)", tag, k, row.Perfect / row.All * 100, row.Good / row.All * 100, row.Slip / row.All * 100, row.All / 1000))
	end
	print(tag .. "whole swing", whole)
end
check("better level pays more", Swing.reward(3, true) > Swing.reward(2, true) and Swing.reward(2, false) > Swing.reward(1, false))
check("perfect beats good", Swing.reward(1, true) > Swing.reward(1, false))

local road = Road.new(5)
local worst, who = -1e9, ""
for _, info in Animals.List do
	local index = 1
	for i, world in Worlds.List do
		if world.Name == info.World or world.Key == info.World then
			index = i
		end
	end
	local begin = Worlds.List[index].At or 0
	local sim = Sim.new({ Road = road, Seed = 7, Start = begin, Name = info.Name, Variant = 1, Max = 1e9, Glove = "Bare", Luck = { Boost = 1, First = false }, Tails = {} })
	local from, clock, done = sim.S, 0, false
	while clock < 9 do
		if sim.Phase == "Aim" and not done and sim.Level == 3 and math.abs(sim.Swing) < 0.15 then
			done = true
			sim:tap()
		end
		sim:step(1 / 60, 0)
		clock += 1 / 60
		local over = (sim.S - from) - Config.Speed.Limit * clock
		if over > worst then
			worst, who = over, info.Name
		end
	end
	check("boost starts " .. info.Name, done, sim.Phase)
end
check("server accepts the fastest start", worst < Config.Speed.Slack * 0.6, worst)
print("fastest start is", math.floor(worst), "over the limit line of", Config.Speed.Slack, who)
print(if fails == 0 then "swing ok" else fails .. " failed")
