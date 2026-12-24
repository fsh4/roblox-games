local process = require("@lune/process")
local World = require("./world")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(2)
local ctx = World.client(p)
local Crate, Run = World.module(ctx, "Crate"), World.module(ctx, "Run")
local bad = 0
local LIST = { Meadow = "Pig", City = "Pigeon", Savanna = "Lion", Jungle = "Monkey", Reef = "Crab", Snow = "Penguin", Dino = "Triceratops", Toy = "Robot", Moon = "Alien", Myth = "Pegasus" }
local Animals, Worlds
World.within(ctx, function()
	Animals = World.Engine.require(World.game:GetService("ReplicatedStorage").Shared.Animals)
	Worlds = World.Engine.require(World.game:GetService("ReplicatedStorage").Shared.Worlds)
end)
local only = process.args[2]
for _, zone in Worlds.List do
	if only and only ~= zone.Name then
		continue
	end
	local name
	for _, info in Animals.List do
		if info.World == zone.Name and not name then
			name = info.Name
		end
	end
	World.within(ctx, function()
		Run.State = "Result"
		World.module(ctx, "UI.Menu").show(false)
		Crate.play({ { Pet = { Id = 1, Name = LIST[zone.Name] and Animals.ByName[LIST[zone.Name]] and LIST[zone.Name] or name, Variant = 1, Size = 1, Odds = 1500 }, How = "Pen", Sold = 0, New = true, Count = {} } }, function() end)
	end)
	World.run(0.62, 60)
	World.snapshot("box_" .. zone.Name .. "1", p)
	World.run(0.62, 60)
	World.snapshot("box_" .. zone.Name .. "2", p)
	for _ = 1, 200 do
		if World.game:GetService("Workspace") and Crate.opened and Crate.opened() then
			break
		end
		World.run(1 / 60, 60)
	end
	World.run(0.09, 60)
	World.snapshot("box_" .. zone.Name .. "3", p)
	World.run(0.25, 60)
	World.snapshot("box_" .. zone.Name .. "4", p)
	World.within(ctx, Crate.clear)
	World.run(0.3, 30)
end
World.write("build/boxes.json")
print("boxes failed", bad, "problems", World.problems())
