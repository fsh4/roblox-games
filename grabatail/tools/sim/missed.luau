local process = require("@lune/process")
local World = require("./world")
World.load("build/game.rbxl", { 844, 390 }, true)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.6)
local ctx = World.client(p)
World.run(2)
local Run = World.module(ctx, "Run")
World.within(ctx, function()
	Run.begin(1)
end)
local t, slow, most, last = 0, 0, 0, 0
World.run(tonumber(process.args[1]) or 60, 30, function()
	t += 1 / 30
	local sim = Run.now()
	if sim and Run.State == "Run" then
		sim.Grip = sim.Max
		local gone = sim.S - last
		last = sim.S
		if gone < 0.15 * 1.2 and t > 5 then
			slow += 1 / 30
			most = math.max(most, slow)
		else
			slow = 0
		end
	end
	return nil
end)
local sim = Run.now()
print(most < 12 and "ok" or "FAIL", string.format("longest slow stretch %.1f s, %d m in %.0f s", most, sim and sim.S or 0, t), "problems", World.problems())
