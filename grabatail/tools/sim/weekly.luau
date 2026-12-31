local Engine = require("./engine")
local World = require("./world")
local Suite = require("./suite")
local START = 1766448000
Suite.boot()
local check, send, state, row, act = Suite.check, Suite.send, Suite.state, Suite.row, Suite.act
local Week, Config = Suite.shared("Week"), Suite.shared("Config")
local MONDAY = 1767571200
check("the week turns on Monday 00:00 UTC", Week.at(MONDAY) == Week.at(MONDAY - 1) + 1 and Week.at(MONDAY + 604799) == Week.at(MONDAY) and Week.left(MONDAY) == 604800 and Week.left(MONDAY - 1) == 1)
check("the time left is readable", Week.show(MONDAY) == "Resets in 7d 0h" and Week.show(MONDAY - 5400) == "Resets in 1h 30m" and Week.show(MONDAY - 1) == "Resets in 1m")

local function board(week)
	return Engine.Stores[Config.BoardKey .. "_Week" .. week] or {}
end
local a, la, pa = Suite.arrive(11, "Ada")
local b, lb, pb = Suite.arrive(12, "Bo")
pa.Best, pa.Runs = 50000, 20
local now = Week.at(START)
local function ride(steps)
	act(a, "Start", 1)
	World.run(1)
	local s = 0
	for k = 1, steps do
		World.run(6)
		s += 260
		state(a, row(s))
		World.run(0.1)
		send(a, "Grab", k, s, "Land", 1)
		World.run(0.1)
	end
	send(a, "End", 99999, 100, "Home", {})
	World.run(0.5)
	act(a, "Home")
	World.run(9)
end
World.run(80)
check("an old record is not this week's", board(now)["11"] == nil and Engine.Stores[Config.BoardKey .. "_Best"]["11"] == 50000)
ride(4)
local first = pa.Week.Best
check("a ride counts, a made up distance does not", pa.Week.Id == now and first >= 1000 and first < 3000, first)
ride(1)
check("a shorter ride keeps the best", pa.Week.Best == first)
World.run(80)
check("the board has it", board(now)["11"] == first and lb.Boards[1].Week[1][1] == "Ada" and lb.Boards[1].Week[1][2] == first)

Engine.DayShift = 7
World.run(80)
check("a new week starts empty", next(board(now + 1)) == nil and #lb.Boards[1].Week == 0 and #lb.Boards[1].Pen >= 0)
check("the lifetime record stays", pa.Best == 50000 and board(now)["11"] == first)
ride(2)
World.run(80)
check("the new week counts again", pa.Week.Id == now + 1 and pa.Week.Best < first and board(now + 1)["11"] == pa.Week.Best, pa.Week.Best)
World.leave(a)
World.run(3)
local _, _, again = Suite.arrive(11, "Ada")
check("it is saved", again.Week.Id == now + 1 and again.Week.Best > 0)
check("it was there", board(now + 1)["11"] ~= nil)
World.within(World.serverContext, function()
	World.server("Boards").forget(11)
end)
World.run(3)
check("a data reset takes it off the board", board(now + 1)["11"] == nil)
Suite.finish()
