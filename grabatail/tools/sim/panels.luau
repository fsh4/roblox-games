local process = require("@lune/process")
local World = require("./world")
local roblox = require("@lune/roblox")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(0.6)
local Data = World.server("Data")
local profile = Data.get(p1)
profile.Coins = 48250
profile.Gloves.Garden, profile.Gloves.Cowboy = true, true
profile.Glove = "Cowboy"
profile.Runs = 4
profile.Tails.Pig, profile.Tails.Cow, profile.Tails.Chicken, profile.Tails.Zebra = 3, 1, 9, 5
profile.Best = 3120
profile.Slots = 7
for index, row in { { "Zebra", 1, 2 }, { "Pig", 2, 1 }, { "Cow", 1, 3 }, { "Lion", 1, 1 }, { "Chicken", 4, 1 }, { "Giraffe", 1, 1 }, { "Sheep", 1, 2 }, { "Goat", 1, 1, true }, { "Duck", 3, 1, true } } do
	table.insert(profile.Pets, { Id = 100 + index, Name = row[1], Variant = row[2], Size = row[3], Odds = 12 * index ^ 3, Barn = row[4] })
end
profile.NextId = 200
World.server("Pens").changed(p1)
local c1 = World.client(p1)
World.run(1.5)
local function shot(name, wait)
	World.run(wait or 0.7)
	World.snapshot(name, p1)
end
local function open(module, ...)
	local args = { ... }
	local item = World.module(c1, "UI." .. module)
	World.within(c1, function()
		item.open(table.unpack(args))
	end)
end
shot("lobby", 1)
open("Shop", "Gloves")
shot("shop")
open("Shop", "Passes")
shot("passes")
open("Shop", "Coins")
shot("coins")
open("Index")
shot("index")
open("Pets")
shot("pets")
open("Gift")
shot("gift")
open("Settings")
shot("settings")
open("Odds")
shot("odds")
World.within(c1, function()
	World.module(c1, "UI.Odds").flip()
end)
shot("odds2")
World.within(c1, function()
	World.module(c1, "UI.Modal").shut()
	World.module(c1, "UI.Chance").ask("Lion", 2, function() end)
end)
shot("second")
World.within(c1, function()
	World.module(c1, "UI.Modal").shut()
end)
World.within(c1, function()
	World.module(c1, "UI.Toast").say("Not enough coins", true)
	World.module(c1, "UI.Toast").news("Derick", { Id = 1, Name = "Unicorn", Variant = 4, Size = 3, Odds = 77000 })
end)
shot("toast", 0.5)
World.write(if phone then "build/mpanels.json" else "build/panels.json")
print("problems", World.problems())
local _ = roblox
