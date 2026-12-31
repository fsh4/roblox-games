local Engine = require("./engine")
local World = require("./world")
local Suite = require("./suite")
local boot = World.boot
World.boot = function()
	local item = World.game:GetService("ServerScriptService").Server.Boards
	local count
	item.Source, count = string.gsub(item.Source, "s:SetAsync%(", "task.wait(workspace:GetAttribute('Slow') or 0) s:SetAsync(")
	assert(count == 2)
	boot()
end
Suite.boot()
local check, act = Suite.check, Suite.act
local Data, Eggs = World.server("Data"), World.server("Eggs")
local store = Suite.shared("Config").SaveKey
local function pet(id, name, barn)
	return { Id = id, Name = name, Variant = 1, Size = 1, Odds = 2, Barn = barn }
end
local space = Suite.Game:GetService("Workspace")

local a, la, pa = Suite.arrive(11, "Ada")
pa.Coins, pa.Best, pa.Luckiest, pa.Pets = 5e6, 9000, 50, { pet(1, "Dragon") }
World.run(3)
space:SetAttribute("Slow", 4)
World.leave(a)
World.run(1.5)
check("a slow leaderboard does not hold the save", Engine.Stores[store].u11.MetaData.ActiveSession == nil)
a, la = Suite.arrive(11, "Ada")
World.run(5)
pa = Data.get(a)
check("coming back at once keeps everything", pa.Coins >= 5e6 and #pa.Pets == 1 and Data.live(a) and not a:GetAttribute("NoSave"), pa.Coins)
space:SetAttribute("Slow", 0)

pa.Pets = { pet(1, "Dragon"), pet(2, "FromTomorrow"), pet(3, "Pig") }
World.run(6)
World.leave(a)
World.run(3)
a, la = Suite.arrive(11, "Ada")
pa = Data.get(a)
check("an animal this version does not know waits aside", #pa.Pets == 2 and #pa.Odd == 1 and pa.Odd[1].Name == "FromTomorrow", #pa.Pets)
pa.Odd[1].Name = "Cow"
World.leave(a)
World.run(3)
a, la = Suite.arrive(11, "Ada")
pa = Data.get(a)
check("and comes back when it is known", #pa.Pets == 3 and #pa.Odd == 0, #pa.Pets)

pa.Pets = {}
local ids = {}
for i = 1, 175 do
	pa.Pets[i] = pet(i, "Pig", true)
	ids[i] = i
end
act(a, "Sell", ids)
check("a big sale goes through", #pa.Pets == 0, #pa.Pets)

pa.Runs, pa.Rebirths, pa.Open, pa.Egg.First = 50, 2, true, true
pa.Pets = {}
World.run(2)
act(a, "Hello")
World.run(6)
for _, item in pa.Quest.Rows do
	item.Have = item.Goal
end
pa.Quest.Rows[1].Done = true
pa.Egg.Play = 3 * 3600
World.within(World.serverContext, function()
	Eggs.view(a)
end)
local coins, hatched = pa.Coins, pa.Egg.Hatched
Engine.DayShift = 1
World.run(8)
check("finished quests are paid at midnight", pa.Coins > coins + 100, pa.Coins - coins)
local after = pa.Coins
World.run(8)
check("and only once", pa.Coins == after, pa.Coins - after)
act(a, "Hatch")
check("a ready egg survives midnight", pa.Egg.Hatched == hatched + 1, pa.Egg.Hatched)
for _ = 1, 10 do
	World.run(3)
	act(a, "Hatch")
end
check("all seven ready eggs hatch and no more", pa.Egg.Hatched == hatched + 7, pa.Egg.Hatched - hatched)
check("and the new day starts after them", pa.Egg.Step == 1 and pa.Egg.Play < 60, pa.Egg.Play)

local from = pa.Seen
World.run(600)
space:SetAttribute("Slow", 1)
Engine.in_(World.serverContext, Engine.CloseHandler)
World.run(1)
World.leave(a)
World.run(8)
check("closing the server keeps the clock right", Engine.Stores[store].u11.Data.Seen - from > 500, Engine.Stores[store].u11.Data.Seen - from)
Suite.finish()
