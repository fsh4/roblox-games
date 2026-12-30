local process = require("@lune/process")
local World = require("./world")
local CFrame = require("@lune/roblox").CFrame
local Suite = require("./suite")
local phone, part = process.args[1] == "phone", process.args[2] or "size"
Suite.Game = World.load("build/game.rbxl", if phone then { 844, 390 } else nil, phone)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(0.6)
local c1 = World.client(p1)
World.run(2.5)
local Run = World.module(c1, "Run")
do
	local profile, mine = World.server("Data").get(p1), World.module(c1, "Store").Profile
	profile.Runs, profile.Best, mine.Runs, mine.Best = 5, 9000, 5, 9000
	profile.Trained, mine.Trained = 1500, 1500
end
World.within(c1, function()
	Run.begin(1, true)
end)
World.run(1)
Run.now().Luck.First = false
World.run(2)
World.within(c1, Run.tap)
World.run(3)
local sim = Run.now()
local road = sim.Road
sim.Luck.First, sim.Luck.Calm, sim.Luck.Boost = false, false, 3.4
sim.Luck.Shut = nil
World.server("Runs").Live[p1].Luck.Shut = nil
local Curio = Suite.shared("Curio")
local real = Curio.roll
local force = nil
Curio.roll = function(rng, kind)
	return force or real(rng, kind)
end
local function hold()
	sim.Grip = sim.Max
	sim.Buck, sim.BuckWait = 0, 5
	if sim.Mount then
		sim.Mount.Age, sim.Mount.Mad = 0, false
	end
	return true
end
local function run(seconds)
	World.run(seconds, 60, hold)
end
local function find(name)
	for index = sim.S // Suite.shared("Road").Length + 1, 400 do
		for _, item in road:items(index) do
			if item.Kind == "Cube" and item.Name == name and not sim.Taken[item.Key] then
				return item
			end
		end
	end
end
local function reach(item, back)
	local by = item.S - back - sim.S
	if by > 0 then
		sim.S += by
		if sim.Mount then
			sim.Mount.S += by
		end
		for _, other in sim.Herd do
			if other ~= sim.Mount then
				other.S += by
			end
		end
		sim.Top = sim.S
		World.server("Runs").Live[p1].At -= by / Suite.shared("Config").Fair.Speed
		World.server("Runs").Live[p1].S = sim.S
		World.server("Runs").Live[p1].Top = sim.S
		local fair = World.server("Runs").Live[p1].Fair
		fair.S, fair.Far, fair.Reach = sim.S, sim.S + 260, 1e5
	end
end
local tag = if phone then "m" else ""
local function collect(name, value, shots, label)
	force = value
	local item = find(name)
	local old = sim.Mount.Variant
	reach(item, 120)
	run(0.7)
	World.snapshot(label .. "a", p1)
	for _ = 1, 400 do
		if sim.Taken[item.Key] then
			break
		end
		if sim.Mount then
			sim.Mount.U = sim.Mount.U + math.clamp(item.U - sim.Mount.U, -1.5, 1.5)
			sim.U = sim.Mount.U
		end
		run(1.5 / 60)
	end
	print(label, "at", item.S // 1, item.U // 1, "me", sim.S // 1, sim.Mount and sim.Mount.S // 1, sim.Mount and sim.Mount.U // 1, sim.Mount and sim.Mount.V // 1)
	print(label, "taken", sim.Taken[item.Key] == true, sim.Phase)
	local last = 0
	for index, at in shots do
		run(at - last)
		last = at
		World.snapshot(label .. string.char(97 + index), p1)
	end
	print(label, "size", sim.Mount and sim.Mount.Size, "variant", sim.Mount and sim.Mount.Variant, "scale", sim.Mount and sim.Mount.Scale, "server", World.server("Runs").Live[p1].Held.Size, World.server("Runs").Live[p1].Held.Variant, "boost", sim.Boost)
	local held, mount = World.server("Runs").Live[p1].Held, sim.Mount
	local got = if name == "CubeSize" then held.Size else held.Variant
	local want = if name == "CubeSize" then value else Suite.shared("Animals").better(old, value)
	if mount and (got ~= want or (if name == "CubeSize" then mount.Size else mount.Variant) ~= want) then
		print("FAIL " .. label .. " never came", got, want)
	end
end
if part == "size" then
	collect("CubeSize", 2, { 0.12, 0.9, 1.9, 2.35, 2.6, 3.2, 4 }, "big")
	collect("CubeSize", 5, { 0.6, 2.15, 2.4, 2.65, 2.95, 3.6, 5 }, "titan")
elseif part == "skin" then
	collect("CubeSkin", 3, { 0.12, 0.9, 1.9, 2.2, 2.5, 3.2 }, "skin")
	collect("CubeSkin", 2, { 1.9, 2.4 }, "same")
else
	sim.ThiefAt = sim.S
	run(0.35)
	World.snapshot("thiefa", p1)
	run(1.6)
	World.snapshot("thiefb", p1)
	local thief = sim.Thief
	if thief then
		World.snapshot("thiefc", p1, { cf = CFrame.lookAt(road:point(thief.S - 15, thief.U + 9, 9), road:point(thief.S + 2, thief.U, 3.6)), fov = 50, bare = true })
		World.snapshot("thieff", p1, { cf = CFrame.lookAt(road:point(thief.S + 15, thief.U + 9, 7), road:point(thief.S + 1, thief.U, 3.6)), fov = 50, bare = true })
	end
	local coins = sim.Coins
	for _ = 1, 500 do
		if not sim.Thief then
			break
		end
		sim.Mount.U = sim.Mount.U + math.clamp(sim.Thief.U - sim.Mount.U, -1.2, 1.2)
		sim.U = sim.Mount.U
		run(1.5 / 60)
	end
	print("thief", sim.Thief and sim.Thief.S, sim.Mount.S, sim.Mount.V, sim.Thief and sim.Thief.V, sim.Thief and sim.Thief.Age)
	print("looted", sim.Looted, sim.Coins - coins)
	run(0.1)
	World.snapshot("thiefd", p1)
	run(0.25)
	World.snapshot("thiefe", p1)
end
print("problems", World.problems())
World.write("build/" .. tag .. "curio" .. part .. ".json")
