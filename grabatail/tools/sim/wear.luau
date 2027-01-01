local process = require("@lune/process")
local World = require("./world")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.6)
local profile = World.server("Data").get(p)
profile.Coins, profile.Runs, profile.Best, profile.Trained, profile.Slots = 480000, 9, 34000, 9000, 4
profile.Rebirths = 1
for index, name in { "Pig", "Cow", "Duck", "Peacock", "Lion", "Zebra", "Tiger", "Crocodile", "Penguin", "PolarBear", "TRex", "Unicorn", "RedPanda", "Reindeer", "Rhino", "ArcticFox", "Giraffe", "Goat", "Sheep", "Gorilla", "Moose", "Raptor", "Dragon", "Mammoth" } do
	profile.Tails[name] = ({ 1, 3, 5, 9 })[index % 4 + 1]
	if index <= 9 then
		table.insert(profile.Pets, { Id = index, Name = name, Variant = 1, Size = 1, Odds = 40, Barn = if index > 4 then true else nil })
	end
end
profile.NextId = 50
World.server("Pens").changed(p)
World.run(1.5)
local ctx = World.client(p)
local at = CFrame.new(0, 3, 40)
World.within(ctx, function()
	p.Character:PivotTo(at)
end)
World.server("Shop")
for _, list in { { "Pig:1" }, { "Lion:1", "Peacock:1" }, { "Lion:1", "Peacock:1", "Tiger:1", "Unicorn:1" }, { "Lion:1", "Peacock:1", "Tiger:1", "Unicorn:1", "TRex:1", "Zebra:1", "Penguin:1", "Goat:1", "RedPanda:1" } } do
	profile.Worn = list
	p:SetAttribute("Worn", table.concat(list, ","))
	World.run(1.6)
	local r = p.Character.HumanoidRootPart.CFrame
	World.snapshot("tails" .. #list, p, { cf = CFrame.lookAt(r * Vector3.new(4, 3, 8), r.Position), fov = 50 })
end
profile.Worn = { "Pig:1", "Lion:1", "Duck:1" }
World.server("Tell").to(p, "Patch", { Worn = profile.Worn, Tails = profile.Tails, Max = 12000 })
World.run(0.5)
World.within(ctx, function()
	World.module(ctx, "UI.Index").open()
end)
World.run(0.8)
World.snapshot("wear1", p)
World.button(ctx, "Index.WearBest")
World.run(0.5)
World.snapshot("wear2", p)
print("worn", table.concat(profile.Worn, " "))
World.within(ctx, function()
	World.module(ctx, "UI.Pets").open()
end)
World.run(0.7)
World.within(ctx, function()
	World.module(ctx, "UI.Pets").best()
end)
World.run(0.2)
World.snapshot("best1", p)
World.within(ctx, function()
	World.module(ctx, "UI.Modal").shut()
end)
local Layout = World.module(ctx, "Pen")
World.write(if phone then "build/mwear.json" else "build/wear.json")
print("problems", World.problems())
