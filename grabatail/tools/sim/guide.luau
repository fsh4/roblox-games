local process = require("@lune/process")
local World = require("./world")
local roblox = require("@lune/roblox")
local Engine = World.Engine
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else nil, phone)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(2.5)
local c1 = World.client(p1)
local Guide, Store, Net = World.module(c1, "Guide"), World.module(c1, "Store"), World.module(c1, "Net")
local bad = 0
local function check(name, ok)
	print(if ok then "ok  " else "FAIL", name, Guide.Step)
	bad += if ok then 0 else 1
end
local function go(x, z, time)
	local humanoid = p1.Character:FindFirstChildOfClass("Humanoid")
	Engine.data(humanoid).goal = roblox.Vector3.new(x, 3, z)
	World.run(time)
end
go(0, 78, 3)
check("new player is sent to the animal", Guide.Step == "Grab")
World.snapshot("grab", p1)
Store.patch({ Runs = 1 })
World.run(1)
check("first pet is explained", Guide.Step == "Pet")
World.run(7)
check("then ride again", Guide.Step == "Ride")
World.snapshot("ride", p1)
while (World.module(c1, "UI.Eggs").left() or 0) > 14 do
	World.run(0.5)
end
World.run(0.3)
check("the nest calls", Guide.Step == "Egg")
World.snapshot("nest", p1)
World.server("Data").get(p1).Runs = 1
local egg = 0
while not Store.Profile.Egg.First and egg < 60 do
	if World.module(c1, "UI.Eggs").due() then
		World.within(c1, World.module(c1, "UI.Eggs").hatch)
	end
	World.run(1)
	egg += 1
end
check("the first egg hatches", Store.Profile.Egg.First)
egg = 0
while World.module(c1, "Run").State ~= "Hub" and egg < 40 do
	World.run(1)
	egg += 1
end
World.run(1)
print("after the egg", string.format("t %.1f", Engine.Time))
Store.patch({ Runs = 2, Coins = 600 })
World.run(0.6)
check("gloves when they can be paid", Guide.Step == "Glove")
World.snapshot("glove", p1)
Store.patch({ Runs = 3, Gloves = { Bare = true, Garden = true } })
World.run(0.6)
check("guide ends", Guide.Step == "")
World.snapshot("done", p1)
print("failed", bad, "problems", World.problems())
World.write(if phone then "build/mguide.json" else "build/guide.json")
