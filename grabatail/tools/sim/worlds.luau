local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local Engine = World.Engine
local start = tonumber(process.args[1] ~= "phone" and process.args[1] or 1)
World.load("build/game.rbxl")
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.8)
local function shared(name)
	return World.within(World.serverContext, function()
		return Engine.require(World.game:GetService("ReplicatedStorage").Shared[name])
	end)
end
local Data, Runs, Worlds = World.server("Data"), World.server("Runs"), shared("Worlds")
local profile = Data.get(p)
profile.Runs, profile.Gift.Day = 5, Runs.day()
profile.Best = Worlds.List[start].From + 10
profile.Trained = ({ 300, 700, 1600, 7000, 28000, 62000, 340000, 1200000, 3100000, 11000000 })[start]
profile.Glove = ({ "Garden", "Oven", "Cowboy", "Boxing", "Boxing", "Goo", "Diver", "Claw", "Claw", "King" })[start]
profile.Gloves[profile.Glove] = true
local ctx = World.client(p)
World.run(1)
local bot = Bot.new(ctx, 0.75)
World.within(ctx, function()
	bot.Run.begin(start, true)
end)
local function play(time, stop)
	World.run(time, 30, function()
		Bot.step(bot, 1 / 30)
		local sim = bot.Run.now()
		if stop and sim and stop(sim) then
			return false
		end
	end)
end
local tag = "w" .. start
play(5)
World.snapshot(tag .. "ride", p)
local sim = bot.Run.now()
play(12, function(s)
	return s.Phase == "Leap" and s.LeapT > 0.55
end)
World.snapshot(tag .. "leap", p)
play(6, function(s)
	return s.Phase == "Drag" and s.T > 0.8
end)
if sim.Mount then
	sim.Mount.Age = 1000
	bot.idle = true
	World.run(0.7)
	World.snapshot(tag .. "mad", p)
end
sim:tumble("Miss")
World.run(0.75)
World.snapshot(tag .. "tumble", p)
World.run(3.4)
World.snapshot(tag .. "over", p)
World.run(2.6)
World.snapshot(tag .. "result", p)
World.write("build/worlds" .. (process.args[1] or "") .. ".json")
print(tag, bot.Run.State, "problems", World.problems())
