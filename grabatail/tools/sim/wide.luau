local process = require("@lune/process")
local World = require("./world")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(2)
local ctx = World.client(p)
local Run, Menu = World.module(ctx, "Run"), World.module(ctx, "UI.Menu")
local bad, seen = 0, 0
local FULL = { HurtL = true, HurtR = true, HurtT = true, HurtD = true, Flash = true, Streaks = true, Shade = true, Tail = true }
for _, gui in p.PlayerGui:GetChildren() do
	for _, item in gui:GetChildren() do
		if FULL[item.Name] then
			seen += 1
			if gui.ScreenInsets.Name ~= "None" then
				bad += 1
				print("FAIL", item.Name, "stops at the safe area of", gui.Name)
			end
		end
	end
end
if seen < 8 then
	bad += 1
	print("FAIL only", seen, "of 8 full screen looks found")
end
local function press()
	if phone then
		local finger = {}
		World.touch(ctx, "InputBegan", finger, 420, 200)
		World.run(0.05)
		World.touch(ctx, "InputEnded", finger, 420, 200)
	else
		World.key(ctx, "Space", true)
		World.key(ctx, "Space", false)
	end
end
World.run(8, 30, function()
	return World.module(ctx, "Store").Offers == nil
end)
World.within(ctx, function()
	Run.begin(1, true)
end)
World.run(1.5)
World.run(3, 60, function()
	local sim = Run.now()
	return sim ~= nil and not (sim.T > 1.2 and math.abs(sim.Swing) < 0.2)
end)
press()
World.run(2.4)
local worst = 1
for _ = 1, 240 do
	local sim = Run.now()
	if not sim or sim.Phase == "Over" then
		break
	end
	if sim.Phase == "Drag" then
		sim.Grip = math.min(sim.Grip, sim.Max * 0.15)
	end
	World.run(1 / 60)
	for _, gui in p.PlayerGui:GetChildren() do
		local item = gui:FindFirstChild("HurtT")
		if item and item.BackgroundTransparency < worst then
			worst = item.BackgroundTransparency
			if worst < 0.6 then
				break
			end
		end
	end
	if worst < 0.6 then
		break
	end
end
World.snapshot("wide_red", p)
if worst >= 0.6 then
	bad += 1
	print("FAIL the red never showed", worst, Run.State, Run.now() and Run.now().Phase)
end
print("wide", if bad == 0 then "ok" else "failed " .. bad, "problems", World.problems())
World.write(if phone then "build/mwide.json" else "build/wide.json")
