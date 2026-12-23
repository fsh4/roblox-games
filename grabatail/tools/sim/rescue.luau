local World = require("./world")
local Bot = require("./bot")
World.load("build/game.rbxl", { 844, 390 }, true)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(2)
local ctx = World.client(p)
local bot = Bot.new(ctx, 0.6)
local Crate = World.module(ctx, "Crate")
local clear, play = Crate.clear, Crate.play
local function ride()
	World.within(ctx, function()
		bot.Run.begin(1, true)
	end)
	World.run(1.5)
	World.run(200, 30, function()
		Bot.step(bot, 1 / 30)
		return bot.Run.State ~= "Result"
	end)
end
local bad = 0
local function check(name)
	local ok = bot.Run.State == "Hub" and bot.Menu.free()
	bad += if ok then 0 else 1
	print(if ok then "ok  " else "FAIL", name, bot.Run.State)
end
ride()
World.run(6)
Crate.clear = function()
	error("broken on purpose")
end
World.within(ctx, bot.Run.home)
World.run(1)
check("home while the clean up fails")
Crate.clear = clear
World.within(ctx, clear)
World.run(2)
Crate.play = function() end
ride()
World.run(14)
check("home when the crate never finishes")
Crate.play = play
ride()
World.run(5)
World.within(ctx, bot.Run.home)
World.run(1)
check("next ride is normal")
print("failed", bad, "problems", World.problems())
