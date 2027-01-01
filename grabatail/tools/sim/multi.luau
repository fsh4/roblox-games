local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local roblox = require("@lune/roblox")
local Engine = World.Engine
World.load("build/game.rbxl")
World.boot()
World.within(World.serverContext, function()
	local Engine = require("./engine")
	Engine.require(Engine.game:GetService("ReplicatedStorage").Shared.Crew).Open = true
end)
World.run(0.3)
local names = { "Farx", "Bacon", "Noob", "Guest", "Kite", "Zoe" }
local players, clients, bots = {}, {}, {}
local seconds = tonumber(process.args[1] or 45)
for i, name in names do
	players[i] = World.join(i, name)
	World.run(0.4)
end
local Data, Runs = World.server("Data"), World.server("Runs")
World.run(0.6)
for i, p in players do
	local profile = Data.get(p)
	profile.Runs = 4
	profile.Gift.Day = Runs.day()
	profile.Trained = 400
	if i == 2 then
		profile.Glove = "Boxing"
		profile.Rebirths = 1
		profile.Worn = { "Pig:1" }
		profile.Tails.Pig = 1
	end
	clients[i] = World.client(p)
end
World.run(1.5)
for i, p in players do
	bots[i] = Bot.new(clients[i], 0.55)
end
for i = 3, 6 do
	bots[i].idle = true
end
bots[3].after = "Home"
local function step(time)
	World.run(time, 30, function()
		for _, bot in bots do
			Bot.step(bot, 1 / 30)
		end
	end)
end
step(9)
for i, p in players do
	print(names[i], bots[i].Run.State, p.Character.HumanoidRootPart.CFrame.Position, p.Character.HumanoidRootPart.Anchored)
end
World.snapshot("hubview", players[4])
Engine.Traffic.up, Engine.Traffic.down = 0, 0
World.within(clients[3], function()
	World.module(clients[3], "UI.Riders").open()
end)
step(0.6)
World.snapshot("riders", players[3])
local function board(i)
	World.within(clients[i], function()
		bots[i].Run.follow(1)
	end)
end
board(3)
step(0.35)
World.snapshot("fly1", players[3])
step(0.5)
World.snapshot("fly2", players[3])
step(0.3)
World.snapshot("fly3", players[3])
World.snapshot("fly4", players[4])
step(0.3)
World.snapshot("fly5", players[3])
step(1.05)
World.snapshot("drop", players[1])
World.snapshot("drop3", players[3])
step(1.2)
World.snapshot("guest", players[3])
for i = 4, 6 do
	board(i)
	step(0.4)
end
step(4)
World.snapshot("lead", players[1])
for i = 3, 6 do
	World.within(clients[i], bots[i].Run.tap)
end
step(0.55)
World.snapshot("throw", players[1])
World.snapshot("throw3", players[3])
local ok = Runs.Live[players[3]] ~= nil and Runs.Live[players[3]].Lead == players[1]
print("guest joined", ok, "state", bots[3].Run.State, "crew", Runs.Live[players[1]] and Runs.Live[players[1]].Crew)
for i = 3, 6 do
	bots[i].idle = false
end
local sim = bots[1].Run.now()
local before = sim.Grip
step(1)
print(string.format("grip %.0f > %.0f of %.0f", before, sim.Grip, sim.Max))
local was = {}
World.run(seconds, 30, function()
	for i, bot in bots do
		Bot.step(bot, 1 / 30)
		if bot.Run.State ~= was[i] then
			was[i] = bot.Run.State
			print(string.format("  %5.1f %s %s", Engine.Time, names[i], was[i]))
		end
	end
end)
print(string.format("up %.1f/s down %.1f/s", Engine.Traffic.up / (seconds + 4.4), Engine.Traffic.down / (seconds + 4.4)))
World.snapshot("late", players[2])
World.snapshot("late3", players[3])
World.leave(players[1])
step(1)
World.write("build/multi.json")
print("problems", World.problems())
