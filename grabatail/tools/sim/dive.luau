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
local wanted = { "Sheep", 1 }
for _, context in { c1, World.serverContext } do
	World.within(context, function()
		Engine.require(shared.Herd).pick = function(_, k)
			return if k % 2 == 1 then wanted[1] else "Sheep", if k % 2 == 1 then wanted[2] else 1
		end
	end)
end
local Run, Dive, Input = World.module(c1, "Run"), World.module(c1, "Dive"), World.module(c1, "Input")
local passed, failed = 0, 0
local function check(name, ok, more)
	if ok then passed += 1 else failed += 1 end
	print(if ok then "ok  " else "FAIL", name, more or "")
end
local function begin()
	World.within(c1, function() Run.begin(1, true) end)
	World.run(2)
	World.within(c1, Run.tap)
	World.run(1.6)
	return Run.now()
end
local sim = begin()
World.within(c1, function() sim:over("Grip") end)
World.run(8)
wanted = { "TRex", 1 }
sim = begin()
sim.Luck.First = false
local function leap()
	local t = 0
	while t < 8 and not (sim.Lock and sim.Lock.Name == "TRex" and sim.Cool == 0 and sim.Phase == "Drag" and sim.Mount.Name ~= "TRex") do
		sim.Grip = sim.Max
		World.run(1 / 30)
		t += 1 / 30
		if sim.Phase == "Drag" and sim.Mount.Name == "TRex" and sim.Lock and sim.Lock.Name ~= "TRex" and sim.Cool == 0 then
			World.within(c1, Run.tap)
		end
	end
	World.within(c1, Run.tap)
	return sim.Phase == "Leap"
end
check("leapt at a rare animal", leap())
World.run(1 / 30)
check("slow motion on", Dive.On)
World.run(0.55)
World.snapshot("dive1", p)
local time = 0.58
while sim.Phase == "Leap" and time < 5 do
	World.run(1 / 30)
	time += 1 / 30
end
check("the whole leap takes 1.2 to 2.4 s", time > 1.2 and time < 2.4, string.format("%.2f", time))
World.run(0.12)
World.snapshot("dive2", p)
check("slow motion off", not Dive.On)
World.within(c1, function() sim.Grip = sim.Max sim:tumble("Miss") end)
local seen, waited = 0, 0
while sim.Phase == "Tumble" and waited < 6 and not sim.Lock do
	World.run(1 / 30)
	waited += 1 / 30
end
World.run(0.3)
World.snapshot("fall", p)
local long = 0
while sim.Phase == "Tumble" and long < 8 do
	World.run(1 / 30)
	long += 1 / 30
end
check("first fall leaves at least 3 s to press", long + waited > 3, string.format("%.1f + %.1f, %s", waited, long, sim.Phase))
World.within(c1, function()
	if sim.Phase ~= "Over" then sim:over("Miss") end
	sim.Dead = nil
	sim:revive()
end)
local back = 0
while sim.Phase == "Tumble" and back < 6 do
	World.run(1 / 30)
	back += 1 / 30
end
check("a jump back always grabs the rescuer by itself", sim.Phase == "Drag", string.format("%.1f s", back))
World.snapshot("back", p)
World.write("build/dive.json")
print(passed, "passed,", failed, "failed, problems", World.problems())
