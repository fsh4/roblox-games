local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local Engine = World.Engine
local what = process.args[1]
local phone = process.args[2] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else nil, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.8)
local function shared(name)
	return World.within(World.serverContext, function()
		return Engine.require(World.game:GetService("ReplicatedStorage").Shared[name])
	end)
end
local Data, Runs, Worlds, Road = World.server("Data"), World.server("Runs"), shared("Worlds"), shared("Road")
local PLACE = { cars = "City", falls = "Toy", gates = "Myth", nap = "Reef", buck = "Savanna", meteor = "Moon", dust = "Reef" }
local start = Worlds.Index[PLACE[what]]
local profile = Data.get(p)
profile.Runs, profile.Gift.Day = 5, Runs.day()
profile.Best = Worlds.List[start].From + 10
profile.Trained = 9e9
profile.Glove = "Rainbow"
profile.Gloves.Rainbow = true
if what == "nap" then
	World.within(World.serverContext, function()
		World.server("Naps").now()
	end)
elseif what == "meteor" then
	World.game:GetService("Workspace"):SetAttribute("WildKind", 4)
	World.game:GetService("Workspace"):SetAttribute("WildTill", World.game:GetService("Workspace"):GetServerTimeNow() + 400)
end
local ctx = World.client(p)
World.run(1)
local bot = Bot.new(ctx, 0.75)
World.within(ctx, function()
	bot.Run.begin(start, true)
end)
local shots = 0
local function snap()
	shots += 1
	World.snapshot((if phone then "m_" else "") .. what .. shots, p)
end
local function ride(time, stop)
	World.run(time, 30, function()
		Bot.step(bot, 1 / 30)
		local sim = bot.Run.now()
		if stop and sim and stop(sim) then
			return false
		end
	end)
	return bot.Run.now()
end
local function ahead(sim, test, near, far)
	for i = 0, 2 do
		for _, item in sim.Road:items(sim.S // Road.Length + i) do
			if test(item) and item.S - sim.S > near and item.S - sim.S < far and not sim.Taken[item.Key] then
				return item
			end
		end
	end
	return nil
end
ride(3)
if what == "cars" then
	for _ = 1, 3 do
		ride(25, function(sim) return ahead(sim, function(i) return i.Move == "Car" end, 14, 34) end)
		snap()
		ride(1.2)
	end
elseif what == "falls" then
	for _, near in { 135, 122, 60 } do
		ride(25, function(sim) return ahead(sim, function(i) return i.Move == "Fall" end, near - 15, near) end)
		snap()
	end
elseif what == "gates" then
	ride(40, function(sim) return ahead(sim, function(i) return i.Kind == "Riddle" end, 200, 260) end)
	snap()
	ride(6, function(sim) return ahead(sim, function(i) return i.Kind == "Riddle" end, 30, 90) end)
	snap()
	ride(6, function(sim) return sim.Dust ~= 0 or not ahead(sim, function(i) return i.Kind == "Riddle" end, 0, 200) end)
	World.run(0.25)
	snap()
elseif what == "nap" then
	snap()
	ride(20, function(sim)
		for _, other in sim.Herd do
			if other.Nap and other.S - sim.S < 150 and other.S > sim.S then
				return true
			end
		end
	end)
	snap()
elseif what == "buck" then
	for _ = 1, 2 do
		ride(30, function(sim) return sim.Phase == "Drag" and sim.Mount.Info.Rarity >= 5 end)
		local sim = bot.Run.now()
		bot.idle = true
		World.run(6, 30, function() if sim.Buck ~= 0 and sim.BuckT < 1.1 then return false end end)
		snap()
		print("buck", sim.Buck, sim.Mount and sim.Mount.Name)
		World.run(1.3)
		bot.idle = false
	end
elseif what == "dust" then
	ride(40, function(sim) return sim.Dust > 0 end)
	World.run(0.7)
	snap()
else
	local sim = ride(3)
	for _, part in World.game:GetService("Workspace").Wilds:GetChildren() do
		print(part.Shape, part.CFrame.Position - sim.Road:point(sim.S, 0, 0))
	end
	print("wild", sim.Luck.Stampede, sim.Luck.Wild, sim.Luck.Meteor)
	snap()
	sim = ride(40, function(s)
		for _, other in s.Herd do
			if other.K == s.Luck.Meteor and other.S > s.S and other.S - s.S < 170 then
				return true
			end
		end
	end)
	snap()
end
World.write("build/" .. (if phone then "m" else "") .. "sights" .. what .. ".json")
print(what, bot.Run.State, shots, "problems", World.problems())
