local process = require("@lune/process")
local World = require("./world")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(1.5)
local profile = World.server("Data").get(p)
for i, g in if process.args[2] == "last" then { "Garden", "Oven", "Cowboy", "Boxing", "Goo", "Diver", "Claw", "Puppet", "Robot", "Astro", "Rainbow", "Dragon", "King", "Phoenix" } else { "Garden", "Oven", "Cowboy", "Boxing", "Goo", "Diver", "Claw", "Puppet" } do profile.Gloves[g] = true end
profile.Coins = 5e6
profile.Runs, profile.Best, profile.Rebirths = 40, 9000, 2
local ctx = World.client(p)
World.run(3)
local Odds, Shop = World.module(ctx, "UI.Odds"), World.module(ctx, "UI.Shop")
World.within(ctx, function() Shop.open("Gloves") end)
World.run(1.5)
World.snapshot("shopnext" .. (if phone then "phone" else ""), p)
if process.args[2] == "last" then
	World.within(World.serverContext, function()
		for _, item in World.server("Data").get(p).Gloves do
		end
	end)
	profile.Coins = 5e15
	World.run(4)
	World.key(ctx, "E", false)
	local Net = World.module(ctx, "Net")
	World.within(ctx, function()
		World.module(ctx, "UI.Modal").shut()
		Net.send("Buy", "Octopus")
	end)
	for shot = 1, 3 do
		World.run(if shot == 1 then 0.35 else 0.12)
		local at = p.Character.HumanoidRootPart.CFrame
		World.snapshot("glove" .. shot, p, { cf = CFrame.lookAt(at * Vector3.new(4, 3, -9), at.Position) })
	end
	print("wears", profile.Glove)
end
World.write("build/shopnext.json")
print("problems", World.problems())
