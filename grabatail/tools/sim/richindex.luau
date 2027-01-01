local process = require("@lune/process")
local World = require("./world")
local Engine = require("./engine")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
local game = Engine.game
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(0.6)
local profile = World.server("Data").get(p1)
local Animals = World.within(World.serverContext, function()
	return Engine.require(game:GetService("ReplicatedStorage").Shared.Animals)
end)
profile.Runs, profile.Rebirths, profile.Coins = 400, 12, 4e12
for name in Animals.ByName do
	profile.Tails[name] = bit32.lshift(1, #Animals.Variants) - 1
end
World.server("Pens").changed(p1)
local c1 = World.client(p1)
World.run(1.5)
World.within(c1, function()
	World.module(c1, "UI.Index").open()
end)
World.run(0.8)
World.snapshot("richindex" .. (if phone then "p" else ""), p1)
local wrong, seen = 0, 0
for _, item in p1:GetDescendants() do
	if item:IsA("TextLabel") then
		seen += 1
	end
	if item:IsA("TextLabel") and string.find(item.Text, "e%+%d") then
		wrong += 1
		print("bad text", item.Text)
	end
end
print("labels", seen, "bad", wrong)
World.write("build/richindex" .. (if phone then "p" else "") .. ".json")
