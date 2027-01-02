local process = require("@lune/process")
local World = require("./world")
local roblox = require("@lune/roblox")
local Engine = World.Engine
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else nil, phone)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(2.5)
local c1 = World.client(p1)
local Run, Pointer, Input = World.module(c1, "Run"), World.module(c1, "UI.Pointer"), World.module(c1, "Input")
local bad = 0
local start = Engine.Time
local function check(name, ok, more)
	print(if ok then "ok  " else "FAIL", name, string.format("%.1f s", Engine.Time - start), Pointer.on(), more or "")
	bad += if ok then 0 else 1
end
if phone then
	Input.Kind = "Touch"
end
Engine.data(p1.Character:FindFirstChildOfClass("Humanoid")).goal = roblox.Vector3.new(0, 3, 38)
World.run(12, 30, function()
	return Run.State ~= "Run"
end)
check("a player who only stands there still starts", Run.State == "Run")
World.run(4, 60, function()
	local sim = Run.now()
	return not (sim.Phase == "Aim" and sim.T > 1 and math.abs(sim.Swing) < 0.2)
end)
check("the hand taps on green", Pointer.on() == "Aim")
World.snapshot("aim", p1)
World.within(c1, Input.press)
World.run(4, 60, function()
	return Run.now().Phase ~= "Drag"
end)
World.run(0.6)
check("steering is shown", Pointer.on() == "Steer")
local Keep = World.module(c1, "UI.Keep")
check("one hint at a time", not Keep.On)
World.snapshot("steer", p1)
local waited = 0
World.run(9, 60, function()
	waited += 1 / 60
	return Pointer.on() ~= "Leap"
end)
World.run(0.3)
check("the leap is shown", Pointer.on() == "Leap", string.format("%.1f at animal %d", waited, Run.now().Lock and Run.now().Lock.K or -1))
local Spot = World.module(c1, "UI.Spot")
check("the next tail is in the light", Spot.Shade > 0)
World.snapshot("leap", p1)
World.within(c1, Input.press)
World.run(5, 60, function()
	return Pointer.on() ~= "Grip"
end)
check("grip is shown", Pointer.on() == "Grip")
check("the light is gone after the leap", Spot.Shade == 0, string.format("%.2f", Spot.Shade))
local calm, held = Run.now().S, Run.now().Grip
World.run(0.6)
World.snapshot("grip", p1)
World.run(0.9)
check("long enough to read, and slow", Pointer.on() == "Grip" and Run.now().Grip > held * 0.7, string.format("%.0f m, grip %.2f", Run.now().S - calm, Run.now().Grip / held))
local gold, card
World.run(16, 60, function()
	local sim = Run.now()
	if not sim or sim.Phase == "Over" then
		return false
	end
	card = card or Keep.On
	if sim.Mount and sim.Mount.Variant > 1 and not gold then
		gold = Engine.Time - start
	end
	if sim.Phase == "Drag" and sim.Lock and math.abs(sim.Lock.U - sim.U) < 5 and sim.T > 1 and sim.Cool == 0 then
		sim:tap()
	elseif sim.Phase == "Tumble" and sim.Lock then
		sim:tap()
	end
	return Pointer.on() ~= "Home"
end)
World.run(0.4)
check("home is shown", Pointer.on() == "Home", "gold at " .. tostring(gold))
World.snapshot("home", p1)
World.run(8, 60, function()
	card = card or Keep.On
	local sim = Run.now()
	if sim and sim.Phase == "Drag" and #sim.Cart > 0 and sim.Lock and math.abs(sim.Lock.U - sim.U) < 5 and sim.T > 1 and sim.Cool == 0 then
		sim:tap()
	end
	return not card
end)
check("the first pet that follows is explained", card == true)
World.run(14, 60, function()
	local sim = Run.now()
	if not sim or sim.Phase == "Over" then
		return false
	end
	if sim.Mount and sim.Mount.Variant > 1 and not gold then
		gold = Engine.Time - start
	end
	if sim.Phase == "Drag" and sim.Lock and math.abs(sim.Lock.U - sim.U) < 5 and sim.T > 1 and sim.Cool == 0 then
		sim:tap()
	end
	return gold == nil
end)
check("a golden animal comes early", gold ~= nil, "gold at " .. tostring(gold))
World.snapshot("gold", p1)
print("failed", bad, "problems", World.problems())
World.write(if phone then "build/mcoach.json" else "build/coach.json")
