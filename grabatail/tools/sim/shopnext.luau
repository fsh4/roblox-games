local process = require("@lune/process")
local World = require("./world")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(1.5)
local profile = World.server("Data").get(p)
for i, g in { "Garden", "Oven", "Cowboy", "Boxing", "Goo", "Diver", "Claw", "Puppet" } do profile.Gloves[g] = true end
profile.Coins = 5e6
profile.Runs, profile.Best, profile.Rebirths = 40, 9000, 2
local ctx = World.client(p)
World.run(3)
local Odds, Shop = World.module(ctx, "UI.Odds"), World.module(ctx, "UI.Shop")
World.within(ctx, function() Shop.open("Gloves") end)
World.run(1.5)
World.snapshot("shopnext" .. (if phone then "phone" else ""), p)
World.write("build/shopnext.json")
print("problems", World.problems())
