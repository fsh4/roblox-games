local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local Engine = World.Engine
local start, seconds, skill, phone = tonumber(process.args[1] or 1), tonumber(process.args[2] or 60), tonumber(process.args[3] or 0.6), process.args[4] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else nil, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.8)
local Data, Worlds = World.server("Data"), World.within(World.serverContext, function()
	return Engine.require(World.game:GetService("ReplicatedStorage").Shared.Worlds)
end)
local Grip = World.within(World.serverContext, function()
	return Engine.require(World.game:GetService("ReplicatedStorage").Shared.Grip)
end)
local profile = Data.get(p)
if start > 1 then
	profile.Runs = 5
	profile.Best = Worlds.List[start].From + 10
	profile.Trained = ({ 0, 700, 1600, 7000, 28000, 62000, 340000, 1200000, 3100000, 11000000 })[start]
end
local ctx = World.client(p)
World.run(1)
local bot = Bot.new(ctx, skill, phone)
local Run = bot.Run
if start > 1 then
	World.within(ctx, function()
		Run.begin(start)
	end)
end
local runs, was, bad, checks, shots, seen = 0, "", 0, 0, 0, {}
local function count(root)
	return #root:GetDescendants()
end
local began = Engine.Time
Engine.Traffic.up, Engine.Traffic.down = 0, 0
local peak, last = 0, nil
local mark = {}
World.run(seconds, 30, function()
	Bot.step(bot, 1 / 30)
	local sim = Run.now()
	if Run.State == "Run" and sim then
		last = sim
		seen[Worlds.List[sim.World].Name] = true
	end
	if Run.State ~= was then
		was = Run.State
		if was == "Result" then
			runs += 1
			for name, mask in last.Tails do
				checks += 1
				if bit32.band(profile.Tails[name] or 0, mask) ~= mask then
					bad += 1
				end
			end
			print(string.format("  run %d: to %d m, %.0f s, leaps %d (perfect %d), miss %d, bonk %d, saves %d, coins %d, new %d, hitch %d | best %d grip %d", runs, last.Top, last.Clock, last.Leaps, last.Perfects, last.Misses, last.Bonks, last.Saves, last.Coins, last.New, last.Longest, profile.Best, Grip.max(profile.Trained, profile.Tails, false)))
		end
	end
	local slot = (Engine.Time - began) // (seconds / 4)
	if not mark[slot] then
		mark[slot] = count(World.game:GetService("Workspace"))
		local row = {}
		for _, item in World.game:GetService("Workspace"):GetChildren() do
			local n = count(item)
			if n > 25 then
				table.insert(row, item.Name .. " " .. n)
			end
		end
		print("  parts:", table.concat(row, ", "))
	end
end)
local list = {}
for name in seen do
	table.insert(list, name)
end
print("instances over time", mark[0], mark[1], mark[2], mark[3])
print(string.format("start %d skill %.1f%s: %d runs, worlds %s, tails wrong %d of %d, instances %d > %d, gui %d, up %.1f/s down %.1f/s, sounds %d, leaps %d", start, skill, if phone then " phone" else "", runs, table.concat(list, ","), bad, checks, mark[1] or 0, count(World.game:GetService("Workspace")), count(p.PlayerGui), Engine.Traffic.up / seconds, Engine.Traffic.down / seconds, (function()
	local n = 0
	for _, v in Engine.Sounds or {} do
		n += v
	end
	return n
end)(), bot.leaps))
print("problems", World.problems())
