local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local seat = tonumber(process.args[1] or 1)
World.load("build/game.rbxl", { 844, 390 }, true)
World.boot()
World.run(0.3)
local p = World.join(seat, "Farx")
World.run(2)
local ctx = World.client(p)
local bot = Bot.new(ctx, 0.8)
local Run, Result, Modal = bot.Run, World.module(ctx, "UI.Result"), World.module(ctx, "UI.Modal")
local profile = World.server("Data").get(p)
local box = p.PlayerGui:FindFirstChild("Result", true)
local bad = 0
for ride = 1, 8 do
	World.within(ctx, function()
		Run.begin(1)
	end)
	World.run(2)
	local goal = if ride < 3 then 500 else 2700
	local sat = 0
	World.run(170, 30, function()
		Bot.step(bot, 1 / 30)
		local sim = Run.now()
		if sim and Run.State == "Run" and sim.Phase == "Drag" then
			sim.Grip = if sim.S < goal then sim.Max else 0
		end
		if sim and sim.Phase == "Over" then
			sat += 1 / 30
		end
		return not box.Visible and sat < 25
	end)
	local shown = box.Visible
	World.within(ctx, function()
		if box.Visible then
			Result.hide()
			Result.Home()
		end
	end)
	World.run(1.5)
	local ok = shown and Run.State == "Hub" and bot.Menu.free()
	bad += if ok then 0 else 1
	print(ride, "result", shown, Run.State, "ui", bot.Menu.free(), "best", profile.Best, "runs", profile.Runs)
	if not ok then
		break
	end
	World.run(3)
	World.within(ctx, Modal.shut)
end
print("bad", bad, "problems", World.problems())
