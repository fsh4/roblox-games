local process = require("@lune/process")
local World = require("./world")
local roblox = require("@lune/roblox")
local Engine = World.Engine
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else nil, phone)
local shape = process.env.SHAPE
if shape then
	local s = string.split(shape, ",")
	Engine.Shape = roblox.Vector3.new(tonumber(s[1]), tonumber(s[2]), tonumber(s[3]))
end
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(0.6)
local c1 = World.client(p1)
World.run(2)
local Run = World.module(c1, "Run")
local function say(tag)
	print(tag, string.format("t %.1f", Engine.Time), Run.State, "problems", World.problems())
end
say("hub")
World.snapshot("hub", p1, { settle = true })
local humanoid = p1.Character:FindFirstChildOfClass("Humanoid")
Engine.data(humanoid).goal = roblox.Vector3.new(0, 3, 38)
World.run(3)
say("near")
World.snapshot("near", p1, { settle = true })
if phone then
	World.button(c1, "Tails.Ask.AskButton")
else
	World.key(c1, "E", true)
end
World.run(1.5)
say("grab")
World.snapshot("wake", p1)
World.run(3, 60, function()
	local sim = Run.now()
	return not (sim.T > 1.2 and math.abs(sim.Swing) < 0.2)
end)
World.snapshot("aim", p1)
local function press()
	if phone then
		local finger = {}
		World.touch(c1, "InputBegan", finger, 420, 200)
		World.run(0.05)
		World.touch(c1, "InputEnded", finger, 420, 200)
	else
		World.key(c1, "Space", true)
		World.key(c1, "Space", false)
	end
end
press()
print("power", Run.now().Power, "level", Run.now().Level, Run.now().Phase)
World.run(0.2)
World.snapshot("clutch", p1)
World.run(0.45)
World.snapshot("bolt", p1)
World.run(0.7)
World.snapshot("yank", p1)
World.run(2.5)
say("ride")
World.snapshot("ride", p1)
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
World.run(3, 30, function()
	return Run.now().Phase == "Leap"
end)
World.run(0.12)
World.snapshot("land", p1)
World.run(1.6)
say("after leap")
World.snapshot("after", p1)
local waited = 0
World.run(12, 30, function()
	waited += 1
	local sim = Run.now()
	if not sim or sim.Phase == "Over" then
		return false
	end
	if sim.Phase == "Drag" and sim.Lock and math.abs(sim.Lock.U - sim.U) < 5 and sim.T > 1 and sim.Top - sim.Start < 330 then
		sim:tap()
	end
	return not (sim.Top - sim.Start > 340 and sim.Phase == "Drag")
end)
say("far")
World.snapshot("far", p1)
World.within(c1, Run.back)
World.run(0.5)
World.snapshot("safe", p1)
World.run(1.75)
say("wipe")
World.snapshot("wipe", p1)
local Crate = World.module(c1, "Crate")
World.run(4, 60, function()
	return not Crate.On
end)
print("crate stage on", Crate.On)
for _, shot in { { "drop", 0.35 }, { "shake", 0.6 }, { "burst", 0.6 }, { "reveal", 1 } } do
	World.run(shot[2])
	World.snapshot(shot[1], p1)
end
World.run(15, 60, function()
	return Crate.On
end)
print("crate stage over", not Crate.On)
World.run(1.2)
say("result")
World.snapshot("result", p1)
World.button(c1, "Tails.Result.Home")
World.run(1.5)
say("home")
World.snapshot("home", p1, { keep = true })
World.write(if phone then "build/mfirst.json" else "build/first.json")
