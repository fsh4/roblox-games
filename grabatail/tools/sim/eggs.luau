local process = require("@lune/process")
local World = require("./world")
local roblox = require("@lune/roblox")
local Engine = World.Engine
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(2.5)
local ctx = World.client(p)
local Data, Pens = World.server("Data"), World.server("Pens")
local Run, Eggs, Net, Store, Nest, Goal = World.module(ctx, "Run"), World.module(ctx, "UI.Eggs"), World.module(ctx, "Net"), World.module(ctx, "Store"), World.module(ctx, "Nest"), World.module(ctx, "UI.Goal")
local Menu, Crate = World.module(ctx, "UI.Menu"), World.module(ctx, "Crate")
local profile = Data.get(p)
local good, bad = 0, 0
local function check(name, ok, why)
	if ok then
		good += 1
	else
		bad += 1
		print("FAIL", name, why)
	end
end
local function send(...)
	local args = { ... }
	World.within(ctx, function()
		Net.send(table.unpack(args))
	end)
	World.run(0.2)
end
local function home(limit)
	local spent = 0
	while Run.State ~= "Hub" and spent < limit do
		World.run(0.5)
		spent += 0.5
	end
	return spent
end
local function stand()
	local goal = Nest.goal()
	p.Character:PivotTo(roblox.CFrame.new(goal + roblox.Vector3.new(0, 3, 0)) * roblox.CFrame.Angles(0, math.pi, 0))
	World.run(0.6)
end

check("first goal", profile.Goal == 1, profile.Goal)
send("Goal")
check("no pay before it is done", profile.Goal == 1 and profile.Coins == 0, profile.Coins)
profile.Runs = 3
World.server("Shop").send(p)
World.run(2.5)
check("goal paid itself", profile.Goal == 2 and profile.Coins > 0, profile.Goal .. " " .. profile.Coins)
World.run(1.8)
profile.Rebirths = 1
World.server("Shop").send(p)
World.run(0.5)
stand()
World.snapshot("egg_wait", p)
send("Hatch", false)
check("no early hatch", profile.Egg.Hatched == 0 and #profile.Pets == 0)
for _, junk in { true, 7, "x", {} } do
	send("Hatch", junk)
	World.run(0.7)
end
check("junk hatches nothing", profile.Egg.Hatched == 0, profile.Egg.Hatched)
while (Eggs.left() or 0) > 3 do
	World.run(0.5)
end
World.run(4)
check("egg due", Eggs.due() == "EggLucky", Eggs.due())
World.snapshot("egg_ready", p)
World.within(ctx, Eggs.hatch)
send("Hatch", false)
send("Hatch", false)
check("one pet for one egg", profile.Egg.Hatched == 1 and #profile.Pets == 1, profile.Egg.Hatched .. " " .. #profile.Pets)
check("golden poodle", profile.Pets[1] and profile.Pets[1].Name == "GoldenPoodle")
check("dream laid", profile.Egg.Dream > 0)
World.run(1.1)
World.snapshot("egg_show1", p)
World.run(0.8)
World.snapshot("egg_show2", p)
local ready = 0
while not Crate.opened() and ready < 12 do
	World.run(0.1)
	ready += 0.1
end
World.run(0.15)
World.snapshot("egg_show3", p)
World.run(3)
World.snapshot("egg_show4", p)
local spent = home(40)
check("back home", Run.State == "Hub", Run.State .. " " .. spent)
World.run(1.2)
World.snapshot("egg_home", p)
check("tail learned", profile.Tails.GoldenPoodle ~= nil)
check("next egg", Store.Profile.Egg.Key == "EggSpotty", Store.Profile.Egg.Key)
World.run(3)
check("egg goal waits for the crates", profile.Goal == 2, profile.Goal)

send("Hatch", true)
check("dream sleeps", profile.Egg.Hatched == 1)
profile.Best = 7000
profile.Egg.Play = 4300
local names = {}
for step = 1, 7 do
	World.run(1)
	send("Hatch", false)
	names[step] = profile.Egg.Hatched
	home(40)
	World.run(0.6)
end
check("ladder gives seven", profile.Egg.Hatched == 8 and profile.Egg.Step == 8, profile.Egg.Hatched .. " " .. profile.Egg.Step)
send("Hatch", false)
check("ladder ends", profile.Egg.Hatched == 8)
for _, pet in profile.Pets do
	print("  ", pet.Name, pet.Variant, pet.Size, math.floor(pet.Odds))
end
profile.Egg.Dream = 5
World.run(1)
send("Hatch", true)
check("dream wakes", profile.Egg.Hatched == 9 and profile.Egg.Dream > 5, profile.Egg.Hatched)
home(40)
profile.Egg.Day -= 1
World.run(16)
check("new day, new ladder", profile.Egg.Step == 1 and profile.Egg.Play < 47, profile.Egg.Step .. " " .. profile.Egg.Play)

table.clear(profile.Pets)
for index = 1, 5 do
	table.insert(profile.Pets, { Id = 900 + index, Name = "Pig", Variant = 1, Size = if index == 2 then 3 else 1, Odds = 10 })
end
table.insert(profile.Pets, { Id = 910, Name = "Cow", Variant = 11, Size = 1, Odds = 10 })
table.insert(profile.Pets, { Id = 911, Name = "Cow", Variant = 11, Size = 1, Odds = 10 })
table.insert(profile.Pets, { Id = 912, Name = "Cow", Variant = 11, Size = 1, Odds = 10 })
profile.NextId = 1000
Pens.changed(p)
World.run(1.5)
World.within(ctx, function()
	World.module(ctx, "UI.Pets").open()
end)
World.run(1)
World.snapshot("mix_panel", p)
World.within(ctx, function()
	World.module(ctx, "UI.Eggs").open()
end)
World.run(1)
World.snapshot("egg_panel", p)
World.within(ctx, function()
	World.module(ctx, "UI.Modal").shut()
end)
World.run(0.6)
for _, junk in { "x", 4, 910, {} } do
	send("Fuse", junk)
	World.run(0.7)
end
check("junk mixes nothing", #profile.Pets == 8, #profile.Pets)
send("Fuse", 902)
send("Fuse", 901)
check("three become one", #profile.Pets == 6 and profile.Fused == 1, #profile.Pets .. " " .. profile.Fused)
local made
for _, pet in profile.Pets do
	if pet.Name == "Pig" and pet.Variant == 2 then
		made = pet
	end
end
check("golden and the biggest size", made and made.Size == 3, made and made.Size)
World.run(1)
World.snapshot("mix_show", p)
home(40)
send("Fuse", 904)
check("two are not enough", #profile.Pets == 6)
World.run(1)
World.within(ctx, function()
	Run.begin(1)
end)
World.run(3)
profile.Egg.Play = 9000
local before = profile.Egg.Hatched
send("Hatch", false)
check("no hatch on the road", profile.Egg.Hatched == before)
print("eggs", good, "ok", bad, "failed", "problems", World.problems(), string.format("t %.0f", Engine.Time))
World.write(if phone then "build/meggs.json" else "build/eggs.json")
