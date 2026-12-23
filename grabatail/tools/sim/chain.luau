local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local start, rides, seconds = tonumber(process.args[1] or 1), tonumber(process.args[2] or 40), tonumber(process.args[3] or 6)
World.load("build/game.rbxl", { 844, 390 }, true)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(1)
local profile = World.server("Data").get(p)
profile.Runs, profile.Best, profile.Trained = 9, 40000, 4000 * start * start
local ctx = World.client(p)
World.run(1)
local bot = Bot.new(ctx, 0.75)
local Run, Result, Store = bot.Run, World.module(ctx, "UI.Result"), World.module(ctx, "Store")
local gui = p.PlayerGui
local box = gui:FindFirstChild("Result", true)
local sheet = gui:FindFirstChild("Wipe"):FindFirstChild("Tail")
local stuck, done = 0, 0
local again = false
for ride = 1, rides do
	World.run(6, 30, function()
		return Store.Offers == nil
	end)
	if not again then
		World.within(ctx, function()
			Run.begin(if ride % 3 == 0 then 1 else start)
		end)
	end
	local lived = 0
	World.run(60, 30, function()
		Bot.step(bot, 1 / 30)
		local sim = Run.now()
		if sim and Run.State == "Run" and sim.Phase == "Drag" then
			lived += 1 / 30
			if lived > seconds then
				sim.Grip = 0
			end
		end
		return not box.Visible
	end)
	if not box.Visible then
		stuck += 1
		print(ride, "STUCK no result", Run.State, "ui", bot.Menu.free(), "wipe", sheet.Visible)
		break
	end
	again = ride % 4 ~= 0
	World.within(ctx, function()
		Result.hide()
		if again then
			Result.Again(start)
		else
			Result.Home()
		end
	end)
	World.run(1.2)
	if not again and not (Run.State == "Hub" and bot.Menu.free()) then
		stuck += 1
		print(ride, "STUCK after home", Run.State, "ui", bot.Menu.free(), "wipe", sheet.Visible)
		break
	end
	done = ride
end
print("rides", done, "stuck", stuck, "problems", World.problems())
