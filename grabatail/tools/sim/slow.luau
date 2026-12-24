local World = require("./world")
local Bot = require("./bot")
local Engine = World.Engine
World.load("build/game.rbxl", { 844, 390 }, true)
World.boot()
Engine.Slow = 4
World.run(0.3)
local p = World.join(1, "Farx")
local ctx = World.client(p)
World.run(12)
local bot = Bot.new(ctx, 0.75)
local Run, Menu = bot.Run, bot.Menu
local gear = p.PlayerGui:FindFirstChild("Options", true)
local bad = 0
local function look(name)
	local ok = Menu.free() and gear.Visible
	bad += if ok then 0 else 1
	print(name, "loaded", p:GetAttribute("Loaded"), "state", Run.State, "menu", Menu.free(), "gear", gear.Visible)
end
look("start")
for ride = 1, 2 do
	World.within(ctx, function()
		Run.begin(1)
	end)
	World.run(240, 30, function()
		Bot.step(bot, 1 / 30)
		local sim = Run.now()
		if sim and sim.Phase ~= "Over" and sim.Top - sim.Start > 200 then
			sim.Grip = 0
		end
		return Run.State ~= "Result"
	end)
	World.run(30, 30, function()
		return Run.State ~= "Hub"
	end)
	World.run(6)
	look("ride " .. ride)
end
print("bad", bad, "problems", World.problems())
