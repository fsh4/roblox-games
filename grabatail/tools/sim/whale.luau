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
check("a first whale gets the full scene", Cutscene.On)
local held, from = sim.S, Engine.Time
local at = { 0.03, 0.4, 0.68, 0.85, 1.2, 1.5, 1.62, 1.9, 2.25, 2.6, 3.0, 3.5, 3.62, 3.9, 4.25, 4.4, 4.75, 5.1, 5.35, 5.65, 6.05, 6.5, 6.95, 7.15, 7.5, 8.0, 8.4, 8.7, 8.9, 9.05, 9.4, 9.8 }
local now = 1 / 30
for index, t in at do
	World.run(t - now, 60)
	now = t
	World.snapshot("w" .. index, p)
end
for _ = 1, 60 do
	if not Cutscene.On then
		break
	end
	World.run(0.1, 60)
end
check("the scene ends by itself", not Cutscene.On)
check("the ride waited", sim.S - held < 60, sim.S - held)
World.snapshot("w33", p)
World.run(1, 30)
check("still riding", Run.State == "Run" and sim.Phase ~= "Over", sim.Phase)
check("no colour filter left", Cutscene.Drama.Enabled == false)
sim.Grip = sim.Max
whale(1)
check("a second whale gets the short one", not Cutscene.On)
World.run(0.25, 30)
World.snapshot("w34", p)
World.run(1, 30)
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

World.run(52, 4)
ride(5)
whale(4)
check("a rainbow whale plays", Cutscene.On)
World.run(0.8, 30)
World.button(ctx, "FilmSkip.Skip")
check("skippable", not Cutscene.On)
World.run(0.5, 30)
check("riding after the skip", Run.State == "Run", Run.State)
p.Character:FindFirstChildOfClass("Humanoid").Health = 0
World.run(1.5, 30)
check("health is restored on a ride", p.Character:FindFirstChildOfClass("Humanoid").Health > 0)
World.within(ctx, function()
	Run.reset()
end)
World.run(10, 30)
World.within(ctx, function()
	Result.hide()
	Result.Home()
end)
World.run(4, 30)
check("home again", Run.State == "Hub", Run.State)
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
