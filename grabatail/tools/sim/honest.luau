local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local Engine = World.Engine
local seed = tonumber(process.args[1] or 1)
local rng = Engine.Random.new(seed * 77)
World.load("build/game.rbxl", { 844, 390 }, true)
World.boot()
World.run(0.3)
local p = World.join(seed, "Farx")
World.run(1.2)
local profile = World.server("Data").get(p)
local Runs, Faults = World.server("Runs"), World.server("Faults")
local Grip = World.within(World.serverContext, function() return Engine.require(World.game:GetService("ReplicatedStorage").Shared.Grip) end)
local Worlds = World.within(World.serverContext, function() return Engine.require(World.game:GetService("ReplicatedStorage").Shared.Worlds) end)
local zone = (seed - 1) % #Worlds.List + 1
profile.Runs, profile.Best, profile.Trained, profile.Coins = 60, 2e5, Grip.need(Worlds.List[zone].From) * (if seed % 2 == 0 then 1.5 else 12), 1e6
profile.Rebirths, profile.Slots = 12, 40
local ctx = World.client(p)
World.run(2)
World.within(World.serverContext, function() Runs.offer(p) end)
World.run(1)
local bot = Bot.new(ctx, 0.9, true)
local Run = bot.Run
local mine, theirs, short, far, rides, kept, back = 0, 0, 0, 0, 0, 0, 0
for ride = 1, 3 do
	profile.Pets = {}
	local last, server
	World.within(ctx, function() Run.begin(zone) end)
	World.run(130, 30, function()
		Engine.Latency = if rng:NextNumber() < 0.02 then 0.9 else 0.06 + 0.12 * rng:NextNumber()
		Bot.step(bot, 1 / 30)
		last = Run.now() or last
		server = Runs.Live[p] or server
		if last and last.Phase == "Drag" and last.Top - last.Start > 4500 and #last.Cart > 0 then
			World.within(ctx, function() last:home() end)
		end
		return Run.State ~= "Result"
	end)
	Engine.Latency = 0.05
	World.run(4)
	if last and server then
		rides += 1
		mine += last.Leaps + last.Saves
		theirs += server.Grabs
		short = math.max(short, last.Top - server.Top)
		far = math.max(far, last.Top - last.Start)
		kept += #last.Cart
		for _, cargo in last.Cart do
			for _, list in { server.Cart, server.Pack } do
				for _, got in list do
					back += if got.K == cargo.K then 1 else 0
				end
			end
		end
	end
	World.run(40, 30, function()
		if Run.State == "Result" then World.within(ctx, Run.home) end
		return Run.State ~= "Hub"
	end)
	World.run(9)
end
local refused = {}
for text, times in Faults.List do
	if string.find(text, "Refused") then table.insert(refused, text .. " x" .. times) end
end
local bad = (if theirs < mine or theirs > mine + 2 then 1 else 0) + (if kept ~= back then 1 else 0) + #refused + (if short > 30 then 1 else 0) + (if rides < 3 then 1 else 0)
print(string.format("%s rides %d grabs %d/%d tamed %d/%d longest %d short %.0f %s", Worlds.List[zone].Name, rides, theirs, mine, back, kept, far, short, table.concat(refused, ", ")))
print(if bad == 0 then "honest ok" else bad .. " failed", "problems", World.problems())
