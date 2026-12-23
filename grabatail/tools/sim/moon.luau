local process = require("@lune/process")
local World = require("./world")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(0.6)
local profile = World.server("Data").get(p1)
profile.Coins, profile.Runs, profile.Best, profile.Slots, profile.Glove = 48250000, 9, 34000, 9, "Rainbow"
profile.Gloves.Rainbow = true
for index, name in { "MoonBunny", "SpaceCat", "RoboDog", "Axolotl", "MoonWolf", "StarWhale" } do
	profile.Tails[name] = ({ 1, 3, 5, 1, 9, 0 })[index]
	if profile.Tails[name] == 0 then
		profile.Tails[name] = nil
	end
	table.insert(profile.Pets, { Id = 20 + index, Name = ({ "Ankylosaurus", "SnowLeopard", "Triceratops", "Stegosaurus", "PolarBear", "ArcticFox" })[index], Variant = 4, Size = 4, Odds = 900, Barn = index > 3 })
	profile.Tails[({ "Ankylosaurus", "SnowLeopard", "Triceratops", "Stegosaurus", "PolarBear", "ArcticFox" })[index]] = 9
	table.insert(profile.Pets, { Id = index, Name = name, Variant = if index == 3 then 2 else 1, Size = if index == 1 then 2 else 1, Odds = 40 * index ^ 3 })
end
profile.NextId = 50
World.server("Pens").changed(p1)
local c1 = World.client(p1)
World.run(1.5)
World.within(c1, function()
	World.module(c1, "UI.Index").open()
end)
World.run(0.6)
World.button(c1, "Index.Tabs.Moon")
World.run(0.6)
World.snapshot("moonindex", p1)
for _, name in { "Snow", "Dino" } do
	World.button(c1, "Index.Tabs." .. name)
	World.run(0.4)
	World.snapshot("index" .. name, p1)
end
World.within(c1, function()
	World.module(c1, "UI.Pets").open()
end)
World.run(0.6)
World.snapshot("moonpets", p1)
World.within(c1, function()
	World.module(c1, "UI.Modal").shut()
	World.module(c1, "UI.Chance").ask("Ankylosaurus", 4, function() end)
	World.module(c1, "UI.Toast").news("Derick", { Id = 1, Name = "Ankylosaurus", Variant = 4, Size = 4, Odds = 77000 })
end)
World.run(0.5)
World.snapshot("moonask", p1)
World.within(c1, function()
	World.module(c1, "UI.Modal").shut()
end)
World.run(0.5)
local root = p1.Character.HumanoidRootPart
for _, spot in { { "moonpen", -58, 80, -100, 80 }, { "moonin", -80, 88, -108, 74 } } do
	local at, to = Vector3.new(spot[2], 3.5, spot[3]), Vector3.new(spot[4], 3.5, spot[5])
	root.CFrame = CFrame.lookAt(at, to)
	local back = (at - to).Unit
	local cf = CFrame.lookAt(at + back * 13 + Vector3.new(0, 9, 0), at + Vector3.new(0, 2, 0) - back * 8)
	World.run(0.7, 30, function()
		World.Engine.camera(c1).CFrame = cf
	end)
	World.snapshot(spot[1], p1, { cf = cf })
end
World.write(if phone then "build/mmoon.json" else "build/moon.json")
print("problems", World.problems())
