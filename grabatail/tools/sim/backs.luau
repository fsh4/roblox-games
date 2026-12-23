local process = require("@lune/process")
local roblox = require("@lune/roblox")
local World = require("./world")
local Bot = require("./bot")
local Engine = World.Engine
local start = tonumber(process.args[1] or 1)
World.load("build/game.rbxl", { 1920, 1080 })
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
profile.Trained = ({ 300, 1500, 6000, 20000, 60000, 170000 })[start]
local ctx = World.client(p)
World.run(1)
local bot = Bot.new(ctx, 0.75)
World.within(ctx, function()
	bot.Run.begin(start, true)
end)
World.run(4, 30, function()
	Bot.step(bot, 1 / 30)
end)
for _, item in World.game:GetService("Workspace"):GetChildren() do
	if start == 1 then print("  ", item.ClassName, item.Name) end
end
local frame = Engine.camera(ctx).CFrame
for index, row in { { 0, 0, 0, 0 }, { -10, -4, 0, -14 }, { 10, 6, 10, 14 } } do
	local cf = frame * roblox.CFrame.new(row[1], row[2], row[3]) * roblox.CFrame.Angles(0, math.rad(row[4]), 0)
	World.snapshot("back" .. start .. "_" .. index, p, { bare = true, fov = 60, only = { "Road", "Terrain", "Sky" }, cf = cf })
end
World.run(12, 30, function()
	Bot.step(bot, 1 / 30)
	local sim = bot.Run.now()
	if sim.Phase == "Leap" and sim.LeapT > 0.45 then
		return false
	end
end)
World.snapshot("play" .. start .. "_1", p, { bare = true })
World.run(1.6, 30, function()
	Bot.step(bot, 1 / 30)
end)
World.snapshot("play" .. start .. "_2", p, { bare = true })
World.write("build/backs" .. start .. ".json")
print(start, bot.Run.State, "problems", World.problems())
