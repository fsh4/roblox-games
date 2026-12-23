local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local Engine = World.Engine
local names = string.split(process.args[1], "+")
World.load("build/game.rbxl")
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.8)
local ctx = World.client(p)
World.run(1)
local wanted = names[1]
for _, context in { ctx, World.serverContext } do
	World.within(context, function()
		local Herd = Engine.require(World.game:GetService("ReplicatedStorage").Shared.Herd)
		Herd.pick = function()
			return wanted, 1
		end
	end)
end
local bot = Bot.new(ctx, 0.75)
for _, name in names do
	wanted = name
	World.within(ctx, function()
		bot.Run.begin(1, true)
	end)
	World.run(2.6, 30, function()
		Bot.step(bot, 1 / 30)
	end)
	print(name, bot.Run.now().Mount and bot.Run.now().Mount.Name)
	World.snapshot("rope" .. name, p, { bare = true })
	bot.Run.now():tumble("Miss")
	World.run(7)
end
World.write("build/ropes" .. process.args[1] .. ".json")
print("problems", World.problems())
