local process = require("@lune/process")
local World = require("./world")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(2)
local ctx = World.client(p)
local Run = World.module(ctx, "Run")
local profile = World.server("Data").get(p)
profile.Runs, profile.Best, profile.Trained = 9, 42000, 90000
World.run(1)
for _, row in { { "Chicken", 1, 6 }, { "Cow", 1, -6 }, { "Giraffe", 2, 0 }, { "Mammoth", 4, 12 }, { "TRex", 5, 0 }, { "Pig", 1, -14 } } do
	World.within(ctx, function()
		Run.begin(row[2])
	end)
	World.run(2)
	local sim = Run.now()
	local mount
	World.within(ctx, function()
		local rules = getmetatable(sim).__index
		sim.Luck.First = nil
		mount = rules.mount(900, row[1], 1, sim.S + 24, row[3], row[2])
		mount.V = 70
		table.insert(sim.Herd, mount)
		sim:grab(mount, "Grab", 0)
		mount.U, sim.U = row[3], row[3]
		mount.Lane = row[3]
	end)
	World.run(5, 30, function()
		sim.Grip = sim.Max
		table.clear(sim.Items or {})
	end)
	sim.Top = math.max(sim.Top, sim.Start + 400)
	World.within(ctx, function()
		sim:home()
	end)
	World.run(1.1, 30)
	World.snapshot("park" .. row[1], p)
	World.run(12)
	World.within(ctx, function()
		local Result = World.module(ctx, "UI.Result")
		Result.hide()
		Result.Home()
	end)
	World.run(4)
end
World.write(if phone then "build/mparked.json" else "build/parked.json")
print("problems", World.problems())
