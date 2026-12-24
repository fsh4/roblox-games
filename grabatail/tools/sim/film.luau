local process = require("@lune/process")
local World = require("./world")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(2)
local ctx = World.client(p)
local Run, Cutscene, Crate = World.module(ctx, "Run"), World.module(ctx, "Cutscene"), World.module(ctx, "Crate")
local Guard, Result, Engine = World.module(ctx, "Guard"), World.module(ctx, "UI.Result"), World.Engine
local bad = 0
local function check(name, ok, got)
	if not ok then
		bad += 1
		print("FAIL", name, got)
	end
end
local profile = World.server("Data").get(p)
profile.Runs, profile.Best, profile.Trained = 9, 42000, 90000
World.run(1)
local sim
local function ride(world)
	World.within(ctx, function()
		Run.begin(world)
	end)
	World.run(2)
	sim = Run.now()
	sim.Luck.First = nil
end
local key = 900
local function whale(variant)
	key += 1
	World.within(ctx, function()
		local rules = getmetatable(sim).__index
		local mount = rules.mount(key, "StarWhale", variant, sim.S + 24, 0, sim.World)
		mount.V = 70
		table.insert(sim.Herd, mount)
		sim:grab(mount, "Grab", 0)
	end)
	World.run(1 / 30, 30)
end

ride(5)

World.run(0.1)
whale(1)
check("a first whale gets the full scene", Cutscene.On)
local held, from = sim.S, Engine.Time

for n = 1, 150 do
	World.run(1 / 15, 60)
	World.snapshot(string.format("f%03d", n), p)
end
World.write("build/film.json")
