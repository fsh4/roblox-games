local process = require("@lune/process")
local World = require("./world")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else nil, phone)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(0.6)
World.within(World.serverContext, function()
	p1:SetAttribute("Trailer", true)
	p1:SetAttribute("Vip", true)
end)
local c1 = World.client(p1)
World.run(2.5)
local Run = World.module(c1, "Run")
World.within(c1, function()
	Run.begin(1, true)
end)
World.run(3)
World.within(c1, Run.tap)
World.run(3)
local sim = Run.now()
sim.Luck.First = false
local function hold()
	sim.Grip = sim.Max
	return true
end
World.run(2, 60, hold)
World.snapshot("pull1", p1)
sim.Top = 9000
sim.Room = 4
for k, name in { "Cow", "Sheep", "Elephant", "Lion" } do
	table.insert(sim.Cart, { K = 100 + k, Name = name, Variant = k, World = 1, Worth = 5 + k })
end
World.run(2, 60, hold)
print(#sim.Cart, sim.Phase)
World.snapshot("pull4", p1)
World.write(if phone then "build/mpull.json" else "build/pull.json")
print("problems", World.problems())
