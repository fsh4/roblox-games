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
sim.S += 160
World.run(0.1)
whale(1)
local held, from, now = sim.S, Engine.Time, 0
World.snapshot("w1", p)
World.run(0.3, 30)
World.snapshot("w2", p)
check("the ride goes on", sim.S - held > 8, sim.S - held)
World.run(1, 30)
check("still riding", Run.State == "Run" and sim.Phase ~= "Over", sim.Phase)
check("no colour filter left", Cutscene.Drama.Enabled == false)
World.within(ctx, function()
	Run.reset()
end)
World.run(1.5, 30)
check("reset ends the ride", Run.State ~= "Run", Run.State)
World.run(8, 30)
World.within(ctx, function()
	Result.hide()
	Result.Home()
end)
World.run(4, 30)
check("home", Run.State == "Hub", Run.State)

local root = p.Character.HumanoidRootPart
check("free at home", not root.Anchored and p.Character:FindFirstChildOfClass("Humanoid").WalkSpeed > 10)
local old = p.Character
old:FindFirstChildOfClass("Humanoid").Health = 0
World.run(3, 30)
local human = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
check("a dead character is replaced", p.Character ~= old and human and human.Health > 0 and not p.Character.HumanoidRootPart.Anchored, human and human.Health)
check("walks again", human and human.WalkSpeed > 10, human and human.WalkSpeed)
old = p.Character
World.within(ctx, function()
	Run.reset()
end)
World.run(3, 30)
check("the reset button gives a new character", p.Character ~= old and p.Character.HumanoidRootPart.Anchored == false)

local done
World.within(ctx, function()
	Run.State = "Result"
	World.module(ctx, "UI.Menu").show(false)
	Crate.play({ { Pet = { Id = 1, Name = "StarWhale", Variant = 1, Size = 1, Odds = 9000 }, How = "Pen", Sold = 0, New = true } }, function()
		done = Engine.Time
	end)
end)
from, now = Engine.Time, 0
for index, t in { 1.1, 1.7, 2.2, 2.5, 2.8, 3.1, 3.3, 3.6, 4.1, 4.7, 5.0, 5.4, 6.0, 6.5, 6.8, 7.3, 7.9, 8.3, 8.8, 9.2, 9.8, 10.3, 10.6, 10.8, 11.1, 11.8 } do
	World.run(t - now, 60)
	now = t
	World.snapshot("c" .. index, p)
end
World.run(4)
check("no filter after the crate", Cutscene.Drama.Enabled == false)
check("the crate ends", done ~= nil)
print("crate", done and math.floor((done - from) * 100) / 100)
World.within(ctx, Crate.clear)
World.write(if phone then "build/mwhale.json" else "build/whale.json")
print("failed", bad, "problems", World.problems())
