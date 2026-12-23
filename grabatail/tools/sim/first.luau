local process = require("@lune/process")
local World = require("./world")
local Engine = World.Engine
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else nil, phone)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(0.6)
local c1 = World.client(p1)
World.run(2)
local function say(tag)
	local Run = World.module(c1, "Run")
	print(tag, string.format("t %.1f", Engine.Time), Run.State, "problems", World.problems())
end
say("hub")
World.snapshot("hub", p1)
if phone then
	World.button(c1, "Tails.Ask.AskButton")
else
	World.key(c1, "E", true)
end
World.run(0.5)
say("grab")
World.snapshot("wake", p1)
local roblox = require("@lune/roblox")
local function close(name, x, y, z)
	local at = p1.Character.UpperTorso.CFrame.Position
	World.snapshot(name, p1, { bare = true, fov = 50, cf = roblox.CFrame.lookAt(at + roblox.Vector3.new(x, y, z), at + roblox.Vector3.new(0, 0, -2)) })
end
close("c1", 7, 3, -3)
World.run(1)
World.snapshot("yank", p1)
World.run(2.5)
say("ride")
World.snapshot("ride", p1)
close("c2", 7, 4, 1)
close("c3", 1.5, 6, 8)
if phone then
	local finger = {}
	World.touch(c1, "InputBegan", finger, 420, 200)
	World.run(0.05)
	World.touch(c1, "InputEnded", finger, 420, 200)
else
	World.key(c1, "Space", true)
end
World.run(0.6)
World.snapshot("leap", p1)
World.run(3)
say("after leap")
World.snapshot("after", p1)
close("c4", -7, 3, -4)
World.write(if phone then "build/mfirst.json" else "build/first.json")
