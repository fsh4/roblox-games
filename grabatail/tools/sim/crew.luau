local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else nil, phone)
World.boot()
World.within(World.serverContext, function()
	local Engine = require("./engine")
	Engine.require(Engine.game:GetService("ReplicatedStorage").Shared.Crew).Open = true
end)
World.run(0.3)
local p = World.join(1, "Farx")
World.run(2)
local ctx = World.client(p)
local bot = Bot.new(ctx, 0.8)
local Run, Others = bot.Run, World.module(ctx, "Others")
World.server("Data").get(p).Runs = 5
World.within(ctx, function()
	Run.begin(1, true)
end)
local worst, sum, count, given = 0, 0, 0, 0
local last, speed = {}, {}
local shots = { { "crew1", 9 }, { "crew2", 14 }, { "crew3", 20 } }
local leapt = false
local t = 0
World.run(26, 60, function()
	t += 1 / 60
	Bot.step(bot, 1 / 60)
	local sim, ride = Run.now(), Others.Mine
	if sim and ride and Run.State == "Run" then
		sim.Grip = sim.Max
		if given < 6 and t > 5 + given * 0.5 then
			given += 1
			table.insert(sim.Hitch, given * 2 - 1)
		end
		local root = Run.road():point(sim.S, sim.U, 0)
		for index, buddy in ride.Buddies do
			if buddy.Age > 1 then
				local at = buddy.Core.Position - root
				local v = if last[buddy] then (at - last[buddy]) * 60 else nil
				if v and speed[buddy] then
					local jerk = (v - speed[buddy]).Magnitude / 60
					worst = math.max(worst, jerk)
					if jerk > 0.6 and index == 1 then
						print(string.format('t %.2f %s jerk %.2f far %.1f base %.1f %.1f at %.1f %.1f %.1f', t, sim.Phase, jerk, buddy.Far, root.X, root.Z, at.X, at.Y, at.Z))
					end
					sum += jerk
					count += 1
				end
				last[buddy], speed[buddy] = at, v
			end
		end
		if sim.Phase == "Leap" and sim.LeapT > 0.2 and t > 10 and not leapt then
			leapt = true
			World.snapshot("crewleap", p)
		end
	end
	if shots[1] and t >= shots[1][2] then
		World.snapshot(shots[1][1], p)
		table.remove(shots, 1)
	end
	return true
end)
print(string.format("buddies %d samples %d jump per frame mean %.3f worst %.3f studs, problems %d", given, count, sum / math.max(count, 1), worst, World.problems()))
World.write(if phone then "build/mcrew.json" else "build/crew.json")
