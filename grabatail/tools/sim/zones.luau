local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local phone = process.args[2] == "phone"
local index = tonumber(process.args[1]) or 1
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(5)
local ctx = World.client(p)
local bot = Bot.new(ctx, 0.9)
local Run = bot.Run
local profile = World.server("Data").get(p)
profile.Runs, profile.Best, profile.Trained = 9, 70000, 9000000
World.server("Runs").offer(p)
local workspace = World.game:GetService("Workspace")
workspace:SetAttribute("WildKind", 0)
workspace:SetAttribute("WildTill", workspace:GetServerTimeNow() + 1000)
World.run(1)
World.within(ctx, function()
	World.module(ctx, "Store").Profile.Runs = 9
	Run.begin(index)
end)
World.run(1.5)
table.insert(World.Boxes, workspace:FindFirstChild("Weather"))
World.Watch = workspace:FindFirstChild("Lights") or false
local t = 0
World.run(7, 30, function()
	t += 1 / 30
	Bot.step(bot, 1 / 30)
	local sim = Run.now()
	if sim then
		sim.Grip = sim.Max
	end
	if t > 6.9 then
		World.snapshot("z" .. index, p)
		return false
	end
end)
World.write(if phone then "build/mzones" .. index .. ".json" else "build/zones" .. index .. ".json")
print(index, Run.State, "problems", World.problems())
