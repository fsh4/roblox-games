local Engine = require("./engine")
local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check, send, act = Suite.check, Suite.send, Suite.act
local Data, Pens, Money = World.server("Data"), World.server("Pens"), World.server("Money")
local Config, Catch, Layout, Animals = Suite.shared("Config"), Suite.shared("Catch"), Suite.shared("Pens"), Suite.shared("Animals")
local store = Config.SaveKey

local a, la, pa = Suite.arrive(21, "Ada")
local b, lb, pb = Suite.arrive(22, "Ben")
check("everyone gets a pen of their own", a:GetAttribute("Pen") == 1 and b:GetAttribute("Pen") == 2)
act(b, "Pens")
check("a newcomer sees every pen", lb.Pen_1 and lb.Pen_1[1] == 21 and lb.Pen_2 and lb.Pen_2[1] == 22)

local function give(player, name, variant, size)
	local profile = Data.get(player)
	local pet = { Id = profile.NextId, Name = name, Variant = variant or 1, Size = size or 1, Odds = 5 }
	profile.NextId += 1
	local how, sold
	World.within(World.serverContext, function()
		how, sold = Pens.add(player, pet)
		Pens.changed(player)
	end)
	World.run(0.2)
	return pet, how, sold
end

local pig, how = give(a, "Pig")
check("an animal goes to the pen", how == "Pen" and #pa.Pets == 1 and lb.Pen_1 and #lb.Pen_1[4] == 1)
local rate = Animals.ByName.Pig.Income
check("the pen shows its income", lb.Pen_1[5] == rate and a.leaderstats["Coins/s"].Value == math.floor(rate), lb.Pen_1[5])
local had = pa.Coins
World.run(20)
check("animals earn coins", math.abs(pa.Coins - had - rate * 20) <= rate * 6, pa.Coins - had)
a:SetAttribute("Coins", true)
check("2x coins doubles the pen", World.within(World.serverContext, function()
	return Money.rate(a)
end) == rate * 2)
a:SetAttribute("Coins", nil)

for _, name in { "Chicken", "Sheep", "Duck", "Sheep", "Duck" } do
	give(a, name)
end
local best, swap = give(a, "Goat", 2, 2)
local out = 0
for _, pet in pa.Pets do
	out += if pet.Barn then 0 else 1
end
check("a better animal takes the weakest place", swap == "Swap" and out == 6 and not best.Barn, swap)
local weak, barn = give(a, "Pig")
check("a weaker one waits in the barn", barn == "Barn" and weak.Barn == true, barn)

pa.Coins = 0
pa.Pets = { pig, best, weak }
pig.Barn, best.Barn, weak.Barn = nil, nil, true
act(a, "Slot")
check("no coins, no level", pa.Slots == 6)
pa.Coins = Layout.price(6) + 5
act(a, "Slot")
check("a level costs its price and gives two places", pa.Slots == 8 and pa.Coins < 60 and la.Patch_Slots == 8, pa.Coins)
check("the best barn animal walks out", weak.Barn == nil and #lb.Pen_1[4] == 3)

act(a, "Place", weak.Id, true)
check("send to the barn", weak.Barn == true and #lb.Pen_1[4] == 2)
act(a, "Place", weak.Id, true)
check("a double tap does not send it back", weak.Barn == true)
act(a, "Place", weak.Id)
check("an order without a side is ignored", weak.Barn == true)
act(a, "Place", weak.Id, false)
check("and back", weak.Barn == nil and #lb.Pen_1[4] == 3)
act(b, "Place", weak.Id, true)
act(b, "Sell", { weak.Id })
check("nobody touches your animals", #pa.Pets == 3 and weak.Barn == nil and pb.Coins == 0)

had = pa.Coins
act(a, "Sell", { weak.Id })
check("selling pays its price", #pa.Pets == 2 and pa.Coins - had >= Catch.price(weak) and pa.Coins - had < Catch.price(weak) + 80, pa.Coins - had)
had = pa.Coins
act(a, "Sell", { weak.Id })
check("not twice", pa.Coins - had < 80 and #pa.Pets == 2)

for _ = 1, 12 do
	give(a, "Pig")
end
local rare = give(a, "Pig", 2)
rare.Barn = true
act(a, "Best")
out = 0
local lowest = math.huge
for _, pet in pa.Pets do
	if not pet.Barn then
		out += 1
		lowest = math.min(lowest, Catch.income(pet))
	end
end
check("best fills every spot", out == 8 and not best.Barn and not rare.Barn and lowest == rate, out)
local ids, worth = {}, 0
for _, pet in pa.Pets do
	if pet.Barn then
		table.insert(ids, pet.Id)
		worth += Catch.price(pet)
	end
end
table.insert(ids, ids[1])
table.insert(ids, "x")
table.insert(ids, 1e9)
had = pa.Coins
act(a, "Sell", ids)
check("sell many at once, each once", #pa.Pets == 8 and #ids > 7 and pa.Coins - had >= worth and pa.Coins - had < worth + 200, pa.Coins - had - worth)
had = #pa.Pets
act(a, "Sell", table.create(400, pa.Pets[1].Id))
act(a, "Sell", pa.Pets[1].Id)
check("an endless list is ignored", #pa.Pets == had)

had = #pa.Pets
local rich = pa.Coins
for index = 1, 100 do
	give(a, "Sheep", 1, 1)
end
check("a full barn never sells or loses an animal", #pa.Pets == had + 100 and pa.Coins - rich < 5000, #pa.Pets)
local home
for _, pet in pa.Pets do
	home = if pet.Barn then home else pet
end
act(a, "Place", home.Id, true)
check("a full barn takes no more", home.Barn == nil)

pa.Slots = 7
pa.Coins = 1e6
act(a, "Slot")
check("an old save with an odd count pays half to even out", pa.Slots == 8 and math.abs(1e6 - pa.Coins - Config.Pen.Levels[2] / 2) < 400, 1e6 - pa.Coins)
local levels, prices, last = {}, true, 0
for slots = 6, 22, 2 do
	table.insert(levels, Layout.level(slots))
	local price = Layout.price(slots)
	prices = prices and (if slots == 22 then price == nil else (price :: number) > last)
	last = price or last
end
check("nine levels, each dearer", table.concat(levels) == "123456789" and prices and Layout.grow(20) == 22)
pa.Slots = 22
pa.Coins = 1e17
act(a, "Slot")
check("twenty two spots at most", pa.Slots == 22)

local old, seen = {}, {}
for index, pet in pa.Pets do
	old[index] = pet.Id
	check("ids are unique", not seen[pet.Id])
	seen[pet.Id] = true
end

pa.Coins = 1000
pa.Pets = { pig }
pig.Barn = nil
World.leave(a)
World.run(1.5)
check("the pen is free again", lb.PenGone and lb.PenGone[1] == 1)
Engine.Stores[store].u21.Data.Seen -= 3600
a, la, pa = Suite.arrive(21, "Ada")
local away = rate * 3600 * Config.Pen.AwayRate
check("animals earn a little while you are away", la.Profile and math.abs(la.Profile[1].Away - away) <= rate * 3 and pa.Coins >= 1000 + away - rate * 3, la.Profile and la.Profile[1].Away)
check("and stay in the pen", #pa.Pets == 1 and pa.Pets[1].Name == "Pig" and a:GetAttribute("Pen") == 1)

World.leave(b)
World.run(1.5)
local before = Engine.Stores[store].u22.Data
before.Version, before.Slots, before.Long, before.Best = 2, 10, nil, 7000
b, lb, pb = Suite.arrive(22, "Ben")
check("an old save keeps its level and gets the two new places", pb.Slots == 12 and pb.Version == 6, pb.Slots)
check("and an old best keeps its world on the longer road", pb.Best == Suite.shared("Worlds").List[Suite.shared("Worlds").Index.Jungle].From, pb.Best)
World.leave(b)
World.run(1.5)
b, lb, pb = Suite.arrive(22, "Ben")
check("only once", pb.Slots == 12, pb.Slots)

local crowd = {}
for id = 31, 34 do
	table.insert(crowd, World.join(id, "Guest" .. id))
end
World.run(2)
local taken, twice = {}, false
for _, player in crowd do
	local index = player:GetAttribute("Pen")
	twice = twice or index == nil or taken[index]
	taken[index or 0] = true
end
check("six players, six pens", not twice and not taken[1] and not taken[2])
World.run(70)
check("boards filled", Engine.Stores[Config.BoardKey .. "_Pen"] and next(Engine.Stores[Config.BoardKey .. "_Pen"]) ~= nil)
Suite.finish()
