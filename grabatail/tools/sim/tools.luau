local process = require("@lune/process")
local roblox = require("@lune/roblox")
local World = require("./world")
World.load("build/game.rbxl", { 1280, 720 }, false)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(0.6)
local profile = World.server("Data").get(p1)
profile.Coins, profile.Runs, profile.Best, profile.Trained, profile.Slots = 1500, 4, 3120, 420, 8
local c1 = World.client(p1)
World.run(2)
local Gym, Layout = World.module(c1, "Gym"), World.within(c1, function()
	return World.Engine.require(World.game:GetService("ReplicatedStorage").Shared.Pens)
end)
local at = Layout.gym(p1:GetAttribute("Pen"))
local bars = if process.args[1] == "new" then { 13, 17, 20, 23, 26 } else { 3, 5, 7, 9, 11 }
for _, bar in bars do
	profile.Bar = bar
	p1:SetAttribute("Bar", bar)
	World.within(c1, function()
		p1.Character:PivotTo(at * roblox.CFrame.new(0, 3, -5.5))
	end)
	World.run(0.8)
	World.within(c1, Gym.begin)
	for shot, wait in { 0.4, 0.45, 0.3 } do
		World.run(wait)
		World.snapshot("g" .. bar .. "_" .. shot, p1, { cf = roblox.CFrame.lookAt(at * roblox.Vector3.new(15, 11, -17), at * roblox.Vector3.new(0, 8.5, 0)), fov = 62 })
	end
	World.snapshot("own" .. bar, p1, { keep = true })
	World.within(c1, Gym.finish or Gym.stop or Gym.leave)
	World.run(0.8)
end
World.write("build/tools.json")
print("tools problems", World.problems())
