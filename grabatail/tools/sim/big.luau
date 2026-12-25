local process = require("@lune/process")
local World = require("./world")
local Engine = World.Engine
World.load("build/game.rbxl", { 844, 390 }, true)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.8)
local c1 = World.client(p)
World.run(1)
local shared = World.game:GetService("ReplicatedStorage").Shared
local wanted = process.args[1]
for _, context in { c1, World.serverContext } do
	World.within(context, function()
		Engine.require(shared.Herd).pick = function(_, k)
			return if k % 3 == 0 then wanted else "Sheep", 1
		end
	end)
end
local Run = World.module(c1, "Run")
World.within(c1, function()
	Run.begin(1, true)
end)
World.run(2)
World.within(c1, Run.tap)
World.run(1.5)
World.within(c1, function()
	Run.now():over("Grip")
end)
World.run(8)
World.within(c1, function()
	Run.begin(1, true)
end)
World.run(1.6)
World.snapshot(wanted .. "Aim", p)
World.within(c1, Run.tap)
World.run(2.6)
local sim = Run.now()
sim.Luck.First = false
World.snapshot(wanted .. "Ride", p)
World.within(c1, function()
	sim.Buck, sim.BuckT, sim.BuckHold = 1, 1.4, 0
	sim:emit("Buck", sim.Mount, 1, 1.4)
end)
World.run(0.35)
World.snapshot(wanted .. "Buck", p)
World.write("build/big" .. wanted .. ".json")
print(wanted, sim.Mount and sim.Mount.Name, sim.Mount and sim.Mount.Tall, "problems", World.problems())
