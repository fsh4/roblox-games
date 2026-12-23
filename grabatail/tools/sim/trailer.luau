local process = require("@lune/process")
local World = require("./world")
local roblox = require("@lune/roblox")
local CFrame = roblox.CFrame
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else nil, phone)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(0.6)
local c1 = World.client(p1)
World.run(2.5)
local Run = World.module(c1, "Run")
World.within(c1, function()
	Run.begin(1, true)
end)
do
	local profile, mine = World.server("Data").get(p1), World.module(c1, "Store").Profile
	profile.Runs, profile.Best, mine.Runs, mine.Best = 5, 9000, 5, 9000
end
World.run(3)
World.within(c1, Run.tap)
World.run(3)
local sim = Run.now()
local road = sim.Road
sim.Luck.First = false
local function hold()
	sim.Grip = sim.Max
	if sim.Mount then
		sim.Mount.Age = 0
	end
end
local function jump(s)
	local by = s - sim.S
	sim.S += by
	if sim.Mount then
		sim.Mount.S += by
	end
	for _, other in sim.Herd do
		other.S += by
	end
	sim.Final.S = math.max(sim.Final.S, s)
	sim.Top = s
end
local function cargo(k, name, variant)
	table.insert(sim.Cart, { K = k, Name = name, Variant = variant, World = 1, Worth = 5 + k })
end
local function find(kind, from)
	for index = from // 200, from // 200 + 200 do
		for _, item in road:items(index) do
			if item.Kind == kind or (kind == "Roll" and item.Phase) then
				return item
			end
		end
	end
end
local function visit(kind, from, name, back)
	local item = find(kind, from)
	if not item then
		print("none", kind)
		return
	end
	hold()
	jump(item.S - (back or 60))
	World.run(0.5, 60, function()
		hold()
		return true
	end)
	local car = World.module(c1, "Others").Mine.Carts.List[1]
	print(name, sim.Phase, sim.S // 1, car and car.T, sim.Mount ~= nil, sim == Run.now(), Run.State)
	World.snapshot(name, p1)
	local at = road:point(item.S, item.U or 0, 2)
	World.snapshot(name .. "2", p1, { cf = CFrame.lookAt(road:point(item.S - 24, (item.U or 0) + 5, 10), at), fov = 50, bare = true })
end
cargo(101, "Cow", 1)
cargo(102, "Lion", 4)
cargo(103, "Sheep", 2)
sim.Magnet, sim.Purse, sim.Helmet, sim.Balloon = 6, 4, true, 0
visit("Chest", 7100, "chest", 110)
visit("Power", 7600, "power", 110)
visit("Roll", 3000, "roll", 120)
hold()
jump(2930)
World.run(0.5)
World.snapshot("mile", p1)
hold()
sim.Rush, sim.Boost, sim.BoostMax, sim.Power = true, 2.6, 3, 0.35
sim:emit("Rush", sim.Mount, 3)
World.run(0.25)
World.snapshot("rush", p1)
print("problems", World.problems())
World.write(if phone then "build/mtrailer.json" else "build/trailer.json")
