local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local roblox = require("@lune/roblox")
local Engine = World.Engine
local start, rides = tonumber(process.args[1] or 2), tonumber(process.args[2] or 14)
World.load("build/game.rbxl", { 844, 390 }, true)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(1)
local Data = World.server("Data")
local profile = Data.get(p)
profile.Runs, profile.Best, profile.Trained = 9, 40000, 4000 * start * start
local ctx = World.client(p)
World.run(1)
local bot = Bot.new(ctx, 0.75)
local Modal = World.module(ctx, "UI.Modal")
local bad = 0
for ride = 1, rides do
	local safe = ride % 2 == 0
	World.within(ctx, function()
		bot.Run.begin(if ride % 3 == 0 then 1 else start, ride % 4 == 0)
	end)
	local asked, spent = false, 0
	World.run(240, 30, function()
		Bot.step(bot, 1 / 30)
		local sim = bot.Run.now()
		spent += 1 / 30
		if spent > 110 and sim and sim.Phase ~= "Over" then
			sim.Grip = 0
		end
		if safe and sim and sim.Top - sim.Start > 500 then
			World.within(ctx, bot.Run.back)
		end
		asked = asked or (Modal.Current ~= nil and Modal.Current.Hold == true)
		return bot.Run.State ~= "Result"
	end)
	World.run(6.5)
	World.within(ctx, function()
		World.module(ctx, "UI.Result").Home()
		World.module(ctx, "UI.Result").hide()
	end)
	World.run(1)
	local humanoid = p.Character:FindFirstChildOfClass("Humanoid")
	local ok = bot.Run.State == "Hub" and bot.Menu.free() and humanoid.WalkSpeed == 20
	Engine.data(humanoid).goal = roblox.Vector3.new(-56, 3, 50)
	World.run(9, 30, function()
		return Modal.Current == nil
	end)
	local opened = Modal.Current ~= nil
	World.within(ctx, Modal.shut)
	Engine.data(humanoid).goal = roblox.Vector3.new(0, 3, 62)
	World.run(4)
	if not (ok and opened) then
		bad += 1
	end
	print(ride, if safe then "home" else "fall", "chance", asked, "state", bot.Run.State, "ui", bot.Menu.free(), "speed", humanoid.WalkSpeed, "shop", opened, "seconds", math.floor(spent))
end
print("bad", bad, "problems", World.problems())
