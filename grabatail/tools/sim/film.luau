local process = require("@lune/process")
local World = require("./world")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.Watch = true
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
profile.Runs, profile.Best, profile.Trained = 9, 42000, 9e8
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
local name, step, mode = process.args[2] or "TRex", tonumber(process.args[3] or "0.2"), process.args[4]
local variant = tonumber(process.args[5] or "1")
local WORLD = { TRex = 7, Dragon = 7, Unicorn = 1, Reindeer = 6, Mammoth = 6, MoonWolf = 9, Tiger = 4, Elephant = 3, StarWhale = 9, GoldenPoodle = 2, GarbageKing = 2, Mermaid = 5, Kraken = 5, Yeti = 6, Brachiosaurus = 7, ClawMachine = 8, CometFox = 9, Kitsune = 10, Phoenix = 10, Hydra = 10, WorldSerpent = 10 }
if mode == "quick" then
	profile.Set.Scenes = { [name] = 5 }
	World.server("Shop")
	World.within(ctx, function()
		World.module(ctx, "Store").Profile.Set.Scenes = { [name] = 5 }
	end)
end
local out = "build/film_" .. name .. ".json"
local tag = string.sub(name, 1, 3) .. (if mode == "quick" then "q" elseif mode == "crate" then "c" else "")
if mode == "crate" then
	World.within(ctx, function()
		Run.State = "Result"
		World.module(ctx, "UI.Menu").show(false)
		Crate.play({ { Pet = { Id = 1, Name = name, Variant = variant, Size = 1, Odds = 9000 }, How = "Pen", Sold = 0, New = true } }, function() end)
	end)
else
	ride(WORLD[name])
	World.run(0.1)
	World.within(ctx, function()
		local rules = getmetatable(sim).__index
		local mount = rules.mount(901, name, variant, sim.S + 24, 0, sim.World)
		mount.V = 70
		table.insert(sim.Herd, mount)
		sim:grab(mount, "Grab", 0)
	end)
	World.run(1 / 30, 30)
	check("scene on", Cutscene.On)
end
for n = 1, tonumber(process.args[6] or "60") do
	if mode ~= "crate" and not Cutscene.On and n > 3 then
		break
	end
	World.run(step, 30)
	World.snapshot(string.format("%s%02d", tag, n), p)
end
World.write(out)
print(Guard.Last or "no faults")
print(name, "failed", bad, "problems", World.problems())
