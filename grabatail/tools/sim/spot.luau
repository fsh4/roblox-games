local process = require("@lune/process")
local World = require("./world")
local roblox = require("@lune/roblox")
local Engine = World.Engine
local phone = process.args[1] == "phone"
local slow = tonumber(process.args[2] or "") or 2
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1366, 690 }, phone)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(2.5)
local c1 = World.client(p1)
local Run, Spot, Input = World.module(c1, "Run"), World.module(c1, "UI.Spot"), World.module(c1, "Input")
if phone then
	Input.Kind = "Touch"
end
local bad = 0
local function check(name, ok, more)
	print(if ok then "ok  " else "FAIL", name, more or "")
	bad += if ok then 0 else 1
end
local lit, longest, from = 0, 0, nil
local function watch(limit, go)
	World.run(limit, 30, function()
		if Spot.Shade > 0 then
			lit += 1 / 30
			from = (from or 0) + 1 / 30
			longest = math.max(longest, from)
		else
			from = nil
		end
		return go()
	end)
end
local came = 0
World.run(8, 30, function()
	came += 1 / 30
	return Spot.Shade <= 0
end)
check("lobby light on for the first ride", Spot.Shade > 0, string.format("%.1f s", came))
Engine.data(p1.Character:FindFirstChildOfClass("Humanoid")).goal = roblox.Vector3.new(0, 3, 38)
watch(14, function()
	return Run.State ~= "Run"
end)
World.run(4, 60, function()
	local sim = Run.now()
	return not (sim.Phase == "Aim" and sim.T > 1 and math.abs(sim.Swing) < 0.2)
end)
World.within(c1, Input.press)
lit, longest, from = 0, 0, nil
local idle = 0
watch(60, function()
	local sim = Run.now()
	if not sim or Run.State ~= "Run" then
		return false
	end
	if Spot.Shade > 0 then
		idle += 1 / 30
		if idle > slow then
			World.within(c1, Input.press)
			idle = 0
		end
	end
	return true
end)
check("never dark for more than 10 s of the ride", lit < 10, string.format("%.1f", lit))
print(string.format("press after %.1f s: dark %.1f s in the ride, longest %.1f s", slow, lit, longest))
check("never dark longer than 6 s at once", longest < 6.1, string.format("%.1f", longest))
print("failed", bad, "problems", World.problems())
