local Engine = require("./engine")
local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check, send, state, row, act = Suite.check, Suite.send, Suite.state, Suite.row, Suite.act
local Runs, Tell = World.server("Runs"), World.server("Tell")
local Config, Grip, Worlds, Herd = Suite.shared("Config"), Suite.shared("Grip"), Suite.shared("Worlds"), Suite.shared("Herd")
local a, la, pa = Suite.arrive(11, "Ada")
local b, lb = Suite.arrive(12, "Bob")
World.run(12)

local function tails()
	return (Grip.count(pa.Tails))
end
local function clear()
	pa.Pets, pa.Tails, pa.Worn, pa.Grabs = {}, {}, {}, 0
end

World.run(20)
for _, mode in { tonumber(require("@lune/process").args[1]) or 2 } do
	clear()
	pa.Slots = 200
	local cash, got = pa.Coins, 0
	local rounds = if mode == 1 then 150 elseif mode == 2 then 75 else 40
	for _ = 1, rounds do
		la.Result = nil
		send(a, "Start", 1, la.Offer and la.Offer[1][1].Seed or 1)
		World.run(if mode == 1 then 1 elseif mode == 2 then 3.2 else 6.5)
		if mode == 3 then
			state(a, row(200))
			send(a, "Grab", 1, 200, "Land", 1, true)
		else
			send(a, "Grab", 99, 999999999999, "Land", 9999, true)
		end
		World.run(0.5)
		send(a, "End", 999999999999, 999999999999, "Fall", if mode == 3 then { 0, 1 } else { 99 })
		World.run(0.5)
		got += if la.Result and la.Result[1].List then #la.Result[1].List else 0
	end
	local time = rounds * (if mode == 1 then 2 elseif mode == 2 then 4.2 else 7.5) / 60
	print(string.format("farm %d  %.1f animals a minute, %d coins with pen", mode, got / time, pa.Coins - cash))
	check("a loop does not beat a player", got / time < (if mode == 3 then 11 else 3.5), string.format("%.1f", got / time))
	World.run(60)
end
clear()
Suite.finish()
