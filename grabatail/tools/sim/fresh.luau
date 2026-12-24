local Engine = require("./engine")
local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check, send, state, act = Suite.check, Suite.send, Suite.state, Suite.act
local Data, Admin, Runs, Naps = World.server("Data"), World.server("Admin"), World.server("Runs"), World.server("Naps")
local Worlds, Config, Road, Sim, Herd, Stampede, Riddles, Animals = Suite.shared("Worlds"), Suite.shared("Config"), Suite.shared("Road"), Suite.shared("Sim"), Suite.shared("Herd"), Suite.shared("Stampede"), Suite.shared("Riddles"), Suite.shared("Animals")

check("each riddle names two different real animals", (function()
	for _, row in Riddles do
		if not Animals.ByName[row[2]] or not Animals.ByName[row[3]] or row[2] == row[3] then
			return false
		end
	end
	return true
end)())

local cars, falls, gates, bad = 0, 0, 0, 0
for seed = 1, 6 do
	local road = Road.new(seed)
	for s = 0, 66000, 200 do
		for _, item in road:items(s // 200) do
			if item.Move == "Car" then
				cars += 1
				local seenGo, seenStop = false, false
				for t = 0, 12, 0.1 do
					local u = Road.where(item, t)
					local go = Road.light(item, t)
					seenGo, seenStop = seenGo or go, seenStop or not go
					if go and math.abs(u) < 22 then
						bad += 1
					end
				end
				if not (seenGo and seenStop) then
					bad += 1
				end
			elseif item.Move == "Fall" then
				falls += 1
			elseif item.Kind == "Riddle" then
				gates += 1
				if not Riddles[item.Who] or (item.Name ~= "Left" and item.Name ~= "Right") then
					bad += 1
				end
			end
		end
	end
end
check("cars, dominoes and riddle gates are on the road", cars > 40 and falls > 20 and gates > 20, cars .. " " .. falls .. " " .. gates)
check("a green light means no car in the lane", bad == 0, bad)

Engine.Ranks[40], Engine.Ranks[41], Engine.Ranks[42] = 254, 1, 1
local boss, lboss, pboss = Suite.arrive(40, "Boss")
local a, la, pa = Suite.arrive(41, "Ada")
local b, lb, pb = Suite.arrive(42, "Ben")
World.run(1)
local store = Engine.Stores[Config.SaveKey]
pa.Coins, pa.Best, pa.Trained, pa.Rebirths, pa.Bar = 5e6, 40000, 9e6, 2, 9
pa.Tails.Lion, pa.Gloves.Goo = 5, true
pb.Coins = 777
act(b, "Admin", "Wipe", 41, "RESET")
World.run(1)
check("a player cannot reset anybody", Data.get(a) and Data.get(a).Coins == 5e6)
act(boss, "Admin", "Wipe", 41, "yes")
World.run(1)
check("the reset needs the right word", Data.get(a).Coins == 5e6)
Engine.Kicked = nil
act(boss, "Admin", "Wipe", 41, "RESET")
World.run(4)
local row = store.u41 and store.u41.Data
check("the saved data is like a first visit", row and row.Coins == 0 and row.Best == 0 and row.Trained == 0 and row.Rebirths == 0 and row.Bar == 1 and next(row.Tails) == nil and row.Gloves.Goo == nil, row and row.Coins)
check("the player is kicked", Engine.Kicked ~= nil, Engine.Kicked)
check("others keep their data", Data.get(b).Coins == 777)
act(boss, "Admin", "Wipe", 40, "RESET")
World.run(3)

local old = { V = 4, Best = 14000, Coins = 10, Bar = 6, Runs = 9 }
local c, lc, pc = Suite.arrive(43, "Cleo")
local again = Suite.arrive(44, "Dan")
World.run(1)

pb.Best, pb.Runs = 25000, 5
Data.get(c).Best, Data.get(c).Runs = 25000, 5
World.within(World.serverContext, function()
	Naps.now()
end)
World.run(0.5)
local nap = lb.Nap and lb.Nap[1]
check("everybody hears about the sleeping animal", nap and lc.Nap and lc.Nap[1].Id == nap.Id)
if nap then
	local from = Worlds.List[nap.World].From
	for _, who in { b, c } do
		act(who, "Start", nap.World)
		World.run(3)
		for step = 1, 30 do
			state(who, row and Suite.row(from + step * 25))
			World.run(0.35)
		end
	end
	check("both ride", Runs.Live[b] ~= nil and Runs.Live[c] ~= nil)
	act(b, "Grab", nap.K, nap.S, "Land", nap.World)
	act(c, "Grab", nap.K, nap.S, "Land", nap.World)
	local first, second = Runs.Live[b].Held, Runs.Live[c].Held
	check("the first rider gets it", first.Name == nap.Name and first.Variant == nap.Variant and first.Sure == true, tostring(first.Name) .. tostring(first.Sure))
	check("the second does not", second.Sure ~= true and (second.Variant == 1), tostring(second.Name) .. second.Variant)
	check("everybody hears who got it", lc.NapEnd and lc.NapEnd[2] == b.DisplayName)
	act(b, "Grab", nap.K, nap.S, "Land", nap.World)
	check("no second grab of the same animal", Runs.Live[b].Grabs == 1, Runs.Live[b].Grabs)
end

local starts, was = 0, nil
for minute = 0, 14 * 24 * 60 - 1, 5 do
	local now = 1766534400 + minute * 60 + 30
	local on = Stampede.at(now) and Stampede.kind(now) == 5
	if on and not was then
		starts += 1
		local date = os.date("!*t", now)
		check("Saturday Stampede starts on a Saturday at 17:00", date.wday == 7 and date.hour == 17 and date.min == 0, date.wday .. " " .. date.hour .. ":" .. date.min)
	end
	was = on
end
check("one Saturday Stampede a week", starts == 2, starts)
local seen = {}
for round = 0, 27 do
	local kind = Stampede.kind(round * Stampede.Every + 1766534400 + 5)
	seen[kind] = (seen[kind] or 0) + 1
end
check("a meteor shower comes twice in 28 rounds", seen[4] == 2, seen[4])
Suite.finish()
