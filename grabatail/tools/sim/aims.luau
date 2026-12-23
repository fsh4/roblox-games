local process = require("@lune/process")
local World = require("./world")
World.load("build/game.rbxl", { 844, 390 }, true)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(0.6)
local c1 = World.client(p1)
World.run(2)
local Run, Store = World.module(c1, "Run"), World.module(c1, "Store")
local shots = {}
for index, name in string.split(process.args[1] or "Elephant,TRex,Chicken,Dragon,StarWhale,Giraffe", ",") do
	World.run(8, 30, function()
		return Store.Offers == nil or Run.State ~= "Hub"
	end)
	local offer = Store.Offers[1]
	offer.Name = name
	World.within(c1, function()
		Run.begin(1, index > 1)
	end)
	World.run(1.9 + index * 0.31)
	World.snapshot("a" .. index, p1)
	World.within(c1, function()
		local mine, twins = Run.now().Mount.S, 0
		for _, other in Run.now().Herd do
			if math.abs(other.S - mine) < 12 then
				twins += 1
			end
		end
		print("animals inside the start animal", twins, "sleepers on the line", World.module(c1, "Hub").sleepers())
	end)
	World.within(c1, Run.tap)
	World.run(0.7)
	World.snapshot("b" .. index, p1)
	print(name, Run.State, Run.now() and Run.now().Phase, "level", Run.now().Level, "power", Run.now().Power, "problems", World.problems())
	World.run(12, 30, function()
		return Run.State == "Run"
	end)
	World.within(c1, function()
		local sim = Run.now()
		if sim then
			sim.Grip = 0
		end
	end)
	World.run(9)
	World.within(c1, Run.home)
	World.run(1.5)
end
World.write("build/aims.json")
