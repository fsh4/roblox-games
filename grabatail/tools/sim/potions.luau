local Engine = require("./engine")
local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check, act = Suite.check, Suite.act
local Data = World.server("Data")
local Rules, Animals, Config = Suite.shared("Potions"), Suite.shared("Animals"), Suite.shared("Config")
local a, la, pa = Suite.arrive(71, "Ada")
local b, _, pb = Suite.arrive(72, "Ben")
pa, pb = Data.get(a), Data.get(b)

for _, kind in Rules.List do
	local sum, last = 0, 0
	for _, row in kind.Rows do
		sum += row.Odds
		check(kind.Key .. " rows are real looks and climb", row.Look > 1 and (last == 0 or Rules.up(last, row.Look)), row.Look)
		last = row.Look
	end
	check(kind.Key .. " odds add up to one", math.abs(sum - 1) < 1e-6, sum)
end
for index = 2, #Rules.List do
	for variant in Animals.Variants do
		check("a higher potion is never worse", Rules.chance(Rules.List[index], variant) >= Rules.chance(Rules.List[index - 1], variant) - 1e-9, index .. " " .. variant)
	end
end
local dice, found, kinds = Random and Random.new(5) or nil, 0, {}
for index = 1, 200000 do
	local kind = Rules.drop(90, (index * 0.61803398875) % 1, (index * 0.41421356237) % 1)
	if kind then
		found += 1
		kinds[kind.Key] = (kinds[kind.Key] or 0) + 1
	end
end
print(string.format("a 90 s ride drops one in %.1f rides; mutation %d lucky %d ultra %d cosmic %d of %d", 200000 / found, kinds.Mutation or 0, kinds.Lucky or 0, kinds.Ultra or 0, kinds.Cosmic or 0, found))
check("nobody can stretch a ride for potions", Rules.drop(1e9, Rules.Long / Rules.Every + 1e-6, 0) == nil)

local function set(rebirths, bag)
	pa.Rebirths, pa.Potions, pa.Runs, pa.Open = rebirths, bag, 50, true
	pa.Pets = { { Id = 1, Name = "Cow", Variant = 1, Size = 1, Odds = 2 }, { Id = 2, Name = "Pig", Variant = 1, Size = 2, Odds = 9 } }
	pa.NextId, pa.Coins = 3, 0
	World.run(1)
end
local function same()
	return #pa.Pets == 2 and pa.Pets[1].Variant == 1 and pa.Pets[1].Id == 1 and pa.Pets[2].Variant == 1
end

set(9, { Cosmic = 5, Mutation = 9 })
act(a, "Potion", "Cosmic", 1)
World.run(1)
act(a, "Brew", "Mutation")
World.run(1)
check("nothing works before rebirth 10", same() and pa.Potions.Cosmic == 5 and pa.Potions.Mutation == 9)
set(10, { Cosmic = 5, Mutation = 2 })
for _, bad in { { "Potion" }, { "Potion", "Cosmic" }, { "Potion", "Cosmic", 0 / 0 }, { "Potion", "Cosmic", 99 }, { "Potion", "Cosmic", 1.5 }, { "Potion", "Cosmic", "1" }, { "Potion", "Cosmic", { 1 } }, { "Potion", "Nope", 1 }, { "Potion", 4, 1 }, { "Potion", { "Cosmic" }, 1 }, { "Potion", "Lucky", 1 }, { "Brew", "Mutation" }, { "Brew", "Cosmic" }, { "Brew" }, { "Brew", 0 / 0 }, { "Brew", "Lucky" } } do
	act(a, table.unpack(bad))
	World.run(1)
end
check("broken calls change nothing", same() and pa.Potions.Cosmic == 5 and pa.Potions.Mutation == 2, pa.Potions.Cosmic)
for _ = 1, 12 do
	Suite.send(a, "Potion", "Cosmic", 1)
end
World.run(0.3)
check("a storm of twelve uses one bottle", pa.Potions.Cosmic == 4, pa.Potions.Cosmic)
check("a cosmic potion always betters a plain pet", pa.Pets[1].Variant > 1 and pa.Pets[1].Id == 3 and la.Potion ~= nil and la.Potion[1].Good and la.Potion[1].Id == 3, pa.Pets[1].Variant)
check("the other pet is untouched", pa.Pets[2].Variant == 1 and pa.Pets[2].Id == 2 and #pa.Pets == 2)
World.run(1)
pa.Pets[2].Variant = Rules.List[1].Rows[7].Look
pa.Potions.Mutation = 2
act(a, "Potion", "Mutation", 2)
check("a potion that cannot help is not spent", pa.Potions.Mutation == 2 and pa.Pets[2].Id == 2)
World.run(1)
pa.Potions.Mutation = 4
act(a, "Brew", "Mutation")
check("three make one", pa.Potions.Mutation == 1 and pa.Potions.Lucky == 1)
World.run(1)
pa.Potions = { Mutation = 3, Lucky = Rules.Most }
act(a, "Brew", "Mutation")
check("a full stack does not eat potions", pa.Potions.Mutation == 3 and pa.Potions.Lucky == Rules.Most)

act(a, "Admin", "Potion", 71, "Cosmic", 50)
check("players cannot use the admin gift", pa.Potions.Cosmic == nil)

set(10, { Mutation = 6, Cosmic = 2 })
pb.Rebirths, pb.Runs, pb.Open, pb.Potions = 10, 50, true, { Lucky = Rules.Most }
pb.Pets, pb.NextId = { { Id = 1, Name = "Zebra", Variant = 1, Size = 1, Odds = 4 } }, 2
World.run(4)
act(a, "TradeAsk", 72)
act(b, "TradeYes", 71)
local function bag()
	return la.Trade and la.Trade[1] and la.Trade[1].Bag or {}
end
for _, bad in { { "Mutation", 7 }, { "Mutation", -1 }, { "Mutation", 0.5 }, { "Mutation", 0 / 0 }, { "Mutation", math.huge }, { "Mutation", "2" }, { "Mutation" }, { "Lucky", 1 }, { "Nope", 1 }, { { "Mutation" }, 1 }, { "GiveP", 1 } } do
	act(a, "TradeBottle", bad[1], bad[2])
end
check("no false potion gets into a trade", next(bag()) == nil)
act(a, "TradeBottle", "Mutation", 6)
act(b, "TradePut", 1)
World.run(Config.Trade.Still + 0.2)
act(a, "TradeReady", true)
act(b, "TradeReady", true)
act(a, "Brew", "Mutation")
World.run(12)
check("spending promised potions stops the trade", #pb.Pets == 1 and pb.Potions.Mutation == nil and pa.Potions.Mutation == 3 and pa.Potions.Lucky == 1, tostring(pa.Potions.Mutation))
act(a, "TradeStop")
World.run(5)
act(a, "TradeAsk", 72)
act(b, "TradeYes", 71)
act(a, "TradePut", 1)
act(b, "TradePut", 1)
World.run(Config.Trade.Still + 0.2)
act(a, "TradeReady", true)
act(b, "TradeReady", true)
act(a, "Potion", "Cosmic", 1)
World.run(12)
check("a pet that changes its look leaves the trade", #pa.Pets == 2 and pa.Pets[1].Name == "Cow" and pb.Pets[1].Name == "Zebra", pa.Pets[1].Name)
act(a, "TradeStop")
World.run(5)
act(a, "TradeAsk", 72)
act(b, "TradeYes", 71)
act(a, "TradeBottle", "Lucky", 1)
World.run(Config.Trade.Still + 0.2)
act(a, "TradeReady", true)
act(b, "TradeReady", true)
World.run(12)
check("a stack over the limit is refused, nothing lost", pa.Potions.Lucky == 1 and pb.Potions.Lucky == Rules.Most)

local name = pb.Pets[1].Name
act(b, "Exist", name, 1, 1)
World.run(35)
act(b, "Exist", name, 1, 1)
check("the counter knows the pet", la.Exist == nil, "")
local Census = World.server("Census")
local before = Census.get("Zebra", 1, 1)
check("each pet is counted once", before == 1, before)
World.run(70)
World.leave(b)
World.run(3)
b = Suite.arrive(72, "Ben")
World.run(70)
check("coming back does not count twice", Census.get("Zebra", 1, 1) == 1, Census.get("Zebra", 1, 1))
Data.get(b).Pets = {}
World.run(70)
check("a sold pet leaves the count", Census.get("Zebra", 1, 1) == 0, Census.get("Zebra", 1, 1))
for _, bad in { { "Nope", 1, 1 }, { "Pig", 0, 1 }, { "Pig", 1, 99 }, { "Pig", 0 / 0, 1 }, { "Pig" }, { {}, {}, {} } } do
	act(a, "Exist", bad[1], bad[2], bad[3])
end
check("broken questions get no answer", la.Exist == nil)
act(a, "Exist", "Pig", 1, 1)
check("a real question gets one", la.Exist ~= nil and la.Exist[4] >= 1)
Suite.finish()
