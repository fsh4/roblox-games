local Engine = require("./engine")
local World = require("./world")
local Suite = require("./suite")
local START = 1766448000
Suite.boot()
local check = Suite.check
local Week, Config, Potions = Suite.shared("Week"), Suite.shared("Config"), Suite.shared("Potions")
local now = Week.at(START)
local function board(week)
	local name = Config.BoardKey .. "_Week" .. week
	Engine.Stores[name] = Engine.Stores[name] or {}
	return Engine.Stores[name]
end
local function got(log)
	return log.n.Champ or 0
end
local function bottles(profile)
	return Potions.total(profile)
end
check("a week starts where the last one ends", Week.at(Week.from(now)) == now and Week.at(Week.from(now) - 1) == now - 1)
Engine.Ranks[10] = 255
local boss, lo, po = Suite.arrive(10, "Boss")
local a, la, pa = Suite.arrive(11, "Ada")
local b, lb, pb = Suite.arrive(12, "Bo")
for _, profile in { po, pa, pb } do
	profile.Joined = START - 30 * 86400
end
po.Week, pa.Week, pb.Week = { Id = now, Best = 90000 }, { Id = now, Best = 5000 }, { Id = now, Best = 4000 }
World.run(80)
check("no prize while the week runs", got(la) + got(lb) + got(lo) == 0 and board(now)["11"] == 5000)
pb.Week.Best = 4200
local coins = pa.Coins

Engine.DayShift = (Week.from(now + 1) - START - Engine.Time + 1) / 86400
World.run(78)
check("the last ride of the week still counts", board(now)["12"] == 4200 and next(board(now + 1)) == nil, board(now)["12"])
check("nothing before the board settles", got(la) == 0)
Engine.Ranks[10] = "down"
Engine.DayShift += 300 / 86400
World.run(35)
check("no winner is named while the group check is down", got(la) + got(lb) + got(lo) == 0)
Engine.Ranks[10] = 255
World.run(35)
check("the first real player gets it once", got(la) == 1 and pa.Champ == now, got(la))
check("staff and second place get nothing", got(lo) == 0 and got(lb) == 0 and bottles(po) + bottles(pb) == 0)
local list = la.Champ[1]
check("an Ultra Potion and something else", pa.Potions.Ultra == 1 and list[1].Key == "Ultra" and (list[2].Key == "Coins" and pa.Coins >= coins + 10000 or pa.Potions[list[2].Key] == list[2].Count), list[2].Key)
World.within(World.serverContext, function()
	local Perks, Album = World.server("Perks"), Suite.shared("Album")
	local base = Album.luck(pa.Album)
	check("five times the luck", math.abs(Perks.luck(a) / base - 5) < 0.001, Perks.luck(a) / base)
	Perks.give(a, "Luck", 10)
	check("a 2x boost does not stack on it", math.abs(Perks.luck(a) / base - 5) < 0.001)
end)
World.run(80)
check("the board names the last winner", lb.Boards[1].Champ[1] == "Ada" and #lb.Boards[1].Week == 0)
local had = bottles(pa)
World.run(35)
World.leave(a)
World.run(3)
a, la, pa = Suite.arrive(11, "Ada")
World.run(45)
check("rejoining gives nothing more", got(la) == 0 and bottles(pa) == had and pa.Champ == now)
World.within(World.serverContext, function()
	check("the luck is kept over a rejoin", World.server("Perks").boosted(a, "Mega"))
end)
for _, name in { "Champ", "Mega", "Prize", "Crown", "Boost" } do
	Suite.act(b, name, now, 11, "Ultra")
	Suite.act(b, name, { { Key = "Cosmic", Count = 99 } })
end
World.run(35)
check("a client cannot ask for it", bottles(pb) == 0 and pb.Champ == 0 and next(pb.Boost) == nil and got(lb) == 0)
pa.Champ, pa.Joined = 0, Week.from(now + 1) + 400
World.run(35)
check("a save made after that week cannot win it", got(la) == 0 and pa.Champ == 0)
pa.Champ = now
Engine.DayShift += 3700 / 86400
World.run(3)
World.within(World.serverContext, function()
	check("the luck ends after an hour", not World.server("Perks").boosted(a, "Mega"))
end)

pb.Week = { Id = now + 1, Best = 7000 }
pb.Potions.Ultra, pb.Potions.Lucky, pb.Potions.Cosmic = 99, 99, 99
World.run(80)
coins = pb.Coins
World.leave(b)
World.run(2)
Engine.DayShift += 7
World.run(35)
check("nobody online, nobody paid", got(la) == 0)
b, lb, pb = Suite.arrive(12, "Bo")
World.run(35)
check("the winner is paid on the next visit", got(lb) == 1 and pb.Champ == now + 1, got(lb))
check("full bottles turn into coins", pb.Potions.Ultra == 99 and pb.Potions.Cosmic == 99 and lb.Champ[1][1].Key == "Coins" and pb.Coins >= coins + 20000)
Suite.finish()
