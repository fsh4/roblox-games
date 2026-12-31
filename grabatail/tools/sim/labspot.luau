local process = require("@lune/process")
local World = require("./world")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local me = World.join(1, "Farx")
World.run(2.5)
local client = World.client(me)
local profile = World.server("Data").get(me)
profile.Runs, profile.Rebirths, profile.Open = 90, 11, true
World.server("Runs").stats(me)
World.server("Pens").changed(me)
World.run(1)
local Menu = World.module(client, "UI.Menu")
local bad = 0
local function check(name, good, value)
	bad += if good then 0 else 1
	print((if good then "ok " else "FAIL ") .. name, value or "")
end
local function ask(x, z)
	me.Character.HumanoidRootPart.CFrame = CFrame.new(x, 3, z)
	World.run(1)
	return World.within(client, Menu.asks)
end
local function near(x, z)
	for _, row in World.within(World.serverContext, function()
		return World.Engine.require(World.game:GetService("ReplicatedStorage").Shared.Data.World).Hub.craters
	end) do
		if (Vector3.new(row.X, 0, row.Z) - Vector3.new(x, 0, z)).Magnitude < 24 then
			return true
		end
	end
	return false
end
check("the old corner is clear", not ask(-88, 57):find("Potion"))
check("the gate next door still asks for itself", not ask(201, 38):find("Potion"), ask(201, 38))
check("the lab answers in its frame", ask(191.5, 64):find("Potions") ~= nil)
check("also in every corner of it", ask(187.4, 56.5):find("Potions") and ask(187.4, 71.5):find("Potions") and ask(195, 71.5):find("Potions") and true or false)
check("and at the pot", ask(197, 64):find("Potions") ~= nil)
check("no meteor lands on it", not near(205.5, 64))
ask(188, 60)
World.snapshot("near", me, { cf = CFrame.lookAt(Vector3.new(172, 13, 54), Vector3.new(204, 8, 64)), fov = 65 })
World.snapshot("own", me)
ask(120, 42)
World.snapshot("street", me, { cf = CFrame.lookAt(Vector3.new(105, 12, 44), Vector3.new(205, 6, 58)), fov = 60 })
World.write("build/labspot.json")
print("problems", World.problems(), "failed", bad)
