local Engine = require("./engine")
local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check, act = Suite.check, Suite.act
local Data = World.server("Data")
local Config = Suite.shared("Config")
local store = Config.SaveKey

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for key, item in value do
		out[key] = copy(item)
	end
	return out
end

local function arrive(id, name)
	local player, seen = Suite.arrive(id, name)
	return player, seen, Data.get(player)
end

local function deck()
	return { { Id = 1, Name = "Cow", Variant = 1, Size = 1, Odds = 2 }, { Id = 2, Name = "Pig", Variant = 2, Size = 1, Odds = 9 }, { Id = 3, Name = "Lion", Variant = 1, Size = 3, Odds = 40 } }, { { Id = 1, Name = "Zebra", Variant = 1, Size = 1, Odds = 4 }, { Id = 2, Name = "Unicorn", Variant = 7, Size = 5, Odds = 9000 } }
end

local a, la, pa = arrive(61, "Ada")
local b, lb, pb = arrive(62, "Ben")
World.run(1)

act(a, "TradeAsk", 62)
check("players before rebirth 3 cannot trade", lb.TradeAsk == nil and a:GetAttribute("TradeOpen") == false)
pa.Open, pa.Runs, pa.Trained, pa.Rebirths = true, 500, 1e9, 2
World.run(4)
check("two rebirths are not enough, not even for old players", a:GetAttribute("TradeOpen") == false)
pa.Rebirths = 3
World.run(4)
check("the button opens at rebirth 3", a:GetAttribute("TradeOpen") == true)
act(a, "TradeAsk", 62)
check("both sides need the rebirths", lb.TradeAsk == nil and la.Toast and string.find(la.Toast[1], "Rebirth 3") ~= nil)
pb.Rebirths = 3
World.run(4)

local function names(list)
	local out = {}
	for _, pet in list do
		table.insert(out, pet.Name .. pet.Variant .. pet.Size)
	end
	table.sort(out)
	return table.concat(out, " ")
end
local ALL = "Cosmicx1 Cow11 Lion13 Luckyx2 Mutationx1 Mutationx4 Pig21 Unicorn75 Zebra11"
local SAME = "Cosmicx1 Cow11 Lion13 Luckyx2 Mutationx5 Pig21 Unicorn75 Zebra11"
local function both()
	local list = {}
	for _, player in { a, b } do
		local profile = Data.get(player)
		for _, pet in profile.Pets do
			table.insert(list, pet)
		end
		for key, count in profile.Potions do
			table.insert(list, { Name = key, Variant = "x", Size = count })
		end
		if profile.Held then
			return "held"
		end
	end
	return names(list)
end

local function deal()
	pa, pb = Data.get(a), Data.get(b)
	pa.Pets, pb.Pets = deck()
	pa.Potions, pb.Potions = { Mutation = 5 }, { Lucky = 2, Cosmic = 1 }
	pa.NextId, pb.NextId, pa.Held, pb.Held = 4, 3, nil, nil
	World.within(World.serverContext, function()
		Engine.task.spawn(Data.save, a)
		Engine.task.spawn(Data.save, b)
	end)
	World.run(5)
	act(a, "TradeAsk", 62)
	act(b, "TradeYes", 61)
	act(a, "TradePut", 3)
	act(b, "TradePut", 2)
	act(a, "TradeBottle", "Mutation", 4)
	act(b, "TradeBottle", "Lucky", 2)
	act(b, "TradeBottle", "Cosmic", 1)
	World.run(Config.Trade.Still + 0.2)
	act(a, "TradeReady", true)
	act(b, "TradeReady", true)
end

local shots = {}
Engine.StoreFault = function(name, key, when)
	if when == "after" and (name == store or name == "Trades_v1") then
		table.insert(shots, copy(Engine.Stores))
	end
	return false
end
deal()
shots = {}
World.run(3.05)
act(a, "TradeStop")
act(a, "Sell", 3)
act(a, "Sell", { 3 })
World.run(8)
Engine.StoreFault = nil
check("a clean trade swaps once", both() == ALL and names(pa.Pets) == "Cow11 Pig21 Unicorn75" and names(pb.Pets) == "Lion13 Zebra11", both())
check("potions change hands once", pa.Potions.Mutation == 1 and pa.Potions.Lucky == 2 and pa.Potions.Cosmic == 1 and pb.Potions.Mutation == 4 and pb.Potions.Lucky == nil and pb.Potions.Cosmic == nil)
check("a trade writes both saves twice and one verdict", #shots >= 5, #shots)
local tags = {}
for _, pet in pa.Pets do
	tags[pet.Name] = pet.Tag
end
check("traded pets carry a serial number", tags.Unicorn ~= nil and tags.Cow == nil)

local function restart(image, order)
	World.leave(a)
	World.leave(b)
	World.run(3)
	Engine.Stores = {}
	for name, values in copy(image) do
		for _, row in values do
			if type(row) == "table" and row.MetaData then
				row.MetaData.ActiveSession = nil
			end
		end
		Engine.Stores[name] = values
	end
	if order == 1 then
		a, la = arrive(61, "Ada")
		b, lb = arrive(62, "Ben")
	else
		b, lb = arrive(62, "Ben")
		a, la = arrive(61, "Ada")
	end
	World.run(3)
end
local bad = 0
local done, undone = 0, 0
for index, image in shots do
	for order = 1, 2 do
		restart(image, order)
		local now = both()
		local swapped = names(Data.get(b).Pets) == "Lion13 Zebra11"
		done += if swapped then 1 else 0
		undone += if swapped then 0 else 1
		if now ~= (if swapped then ALL else SAME) then
			bad += 1
			print("crash after write", index, "order", order, now)
		end
	end
end
check("a crash after any write copies or loses nothing", bad == 0 and done > 0 and undone > 0, done .. " done, " .. undone .. " undone")

local function faulty(label, fault, clear)
	Engine.StoreFault = nil
	deal()
	Engine.StoreFault = fault
	World.run(clear or 45)
	Engine.StoreFault = nil
	World.run(45)
	check(label, both() == ALL or both() == SAME, both())
end
faulty("one save fails: everybody keeps their pets", function(name, key, when)
	return name == store and key == "u62" and when == "before"
end, 60)
faulty("the answer of a save is lost", function(name, key, when)
	return name == store and key == "u61" and when == "after"
end, 60)
faulty("the verdict cannot be written", function(name, _, when)
	return name == "Trades_v1" and when == "before"
end)
faulty("the answer of the verdict is lost", function(name, _, when)
	return name == "Trades_v1" and when == "after"
end)

for index, wait in { 0.02, 0.08, 0.12, 0.2, 0.3, 0.5 } do
	deal()
	World.run(3 + wait)
	World.leave(if index % 2 == 0 then a else b)
	World.run(3)
	if index % 2 == 0 then
		a, la = arrive(61, "Ada")
	else
		b, lb = arrive(62, "Ben")
	end
	World.run(4)
	check("leaving " .. wait .. " s into a trade", both() == ALL or both() == SAME, both())
end

deal()
local ids = pa.Pets[1].Tag
pa.Pets[1].Tag, pa.Pets[2].Tag = "same", "same"
act(a, "TradeStop")
World.leave(a)
World.run(2)
a = arrive(61, "Ada")
check("a pet with a serial number that is already there is removed", #Data.get(a).Pets == 2, ids)
Suite.finish()
