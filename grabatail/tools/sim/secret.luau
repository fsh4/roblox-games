local Engine = require("./engine")
local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check, act = Suite.check, Suite.act
local Data, Money, Census = World.server("Data"), World.server("Money"), World.server("Census")
local Animals, Catch, Config, Pens, Herd, Eggs, Fuse, Worth, Sim = Suite.shared("Animals"), Suite.shared("Catch"), Suite.shared("Config"), Suite.shared("Pens"), Suite.shared("Herd"), Suite.shared("Eggs"), Suite.shared("Fuse"), Suite.shared("Worth"), Suite.shared("Sim")
local NAME = Animals.Secret.Name

local hurt = { Helmet = false, Grip = 3, Max = 575350362, Glove = { Soft = 1 }, VY = 0, Bonks = 0, Hitch = {}, emit = function() end }
Sim.bonk(hurt, {})
local slip = { Grip = 3, Max = 575350362, VS = 40, Misses = 0, emit = function() end, rescue = function() end }
Sim.tumble(slip, "Miss")
check("a missed jump on a low grip stops at zero", slip.Grip == 0 and slip.Misses == 1, slip.Grip)
check("a bonk on a low grip stops at zero", hurt.Grip == 0 and hurt.Bonks == 1, hurt.Grip)

local listed, rolled = false, false
for _, info in Animals.List do
	listed = listed or info.Name == NAME or info.Hidden == true
end
check("it is in no list", not listed and Animals.at(#Animals.List + 1) == nil and Animals.at(Animals.Index[NAME]).Name == NAME)
for world = 1, #Suite.shared("Worlds").List do
	for k = 1, 2000 do
		rolled = rolled or Herd.pick(k * 7919, k, world, { Boost = 500, Wild = 5 }) == NAME
	end
end
check("22000 lucky road rolls never bring it", not rolled)
for day = 1, 900 do
	rolled = rolled or Herd.goldOfDay(day) == NAME
end
for _, egg in Eggs.List do
	for _, info in (Eggs.pool(egg, 1e12)) do
		rolled = rolled or info.Name == NAME
	end
end
check("no egg and no gold of the day", not rolled)

Engine.Ranks[21], Engine.Ranks[22] = 254, 253
local boss, lb, pb = Suite.arrive(21, "Boss")
local mod, lm, pm = Suite.arrive(22, "Mod")
World.run(1)
local function has(profile)
	local count, found = 0, nil
	for _, pet in profile.Pets do
		if pet.Name == NAME then
			count, found = count + 1, pet
		end
	end
	return count, found
end
act(mod, "Admin", "Pet", 22, NAME, 1, 1)
act(mod, "Admin", "Pet", 21, NAME, 1, 1)
World.run(1)
check("nobody but an admin can give it", has(pm) == 0 and has(pb) == 0)

local function admin(...)
	World.run(0.6)
	act(boss, "Admin", ...)
	World.run(0.3)
end
for id = 1, pm.Slots do
	table.insert(pm.Pets, { Id = 500 + id, Name = "Cow", Variant = 1, Size = 1, Odds = 5 })
end
pm.Pets[1].Barn = nil
pm.NextId = 900
local before = Catch.total(pm.Pets)
local caught, best, tails = pm.Caught, pm.Luckiest, 0
for _ in pm.Tails do
	tails += 1
end
admin("Pet", 22, NAME, 11, 5)
local count, pet = has(pm)
check("the admin gives a plain one", count == 1 and pet.Variant == 1 and pet.Size == 1 and lb.AdminDone[1] == true, count)
check("the toast says ???", lm.Toast and lm.Toast[1] == "You got a ???!", lm.Toast and lm.Toast[1])
local after = 0
for _ in pm.Tails do
	after += 1
end
check("no tail, no catch count, no record", after == tails and pm.Caught == caught and pm.Luckiest == best and not pm.Tails[NAME])
check("it earns one coin a second", Catch.total(pm.Pets) - before == 1 and Catch.income(pet) == 1)
check("it takes no slot and pushes nobody out", not pet.Barn and Pens.placed(pm.Pets) == pm.Slots and Pens.stored(pm.Pets) == 0)
admin("Pet", 22, NAME, 1, 1)
check("only one each", has(pm) == 1 and lb.AdminDone[1] == false)
admin("Start", 22, NAME, 1)
check("not at the start", lb.AdminDone[1] == false)
admin("Road", 22, NAME, 1)
check("not on the road", lb.AdminDone[1] == false)
local row = lb["Pen_" .. mod:GetAttribute("Pen")]
local seen = false
for _, one in row[4] do
	seen = seen or one[1] == pet.Id and one[2] == Animals.Index[NAME]
end
check("others see it in the pen", seen)

World.run(1)
act(mod, "Best")
World.run(1)
check("Best leaves it alone", not pet.Barn and Pens.placed(pm.Pets) == pm.Slots)
table.insert(pm.Pets, { Id = 700, Name = "Lion", Variant = 1, Size = 1, Odds = 5, Barn = true })
act(mod, "Place", 700, false)
World.run(1)
check("a full pen never swaps it out", not pet.Barn and Pens.placed(pm.Pets) == pm.Slots and Pens.stored(pm.Pets) == 1)
act(mod, "Place", pet.Id, true)
World.run(1)
check("it can rest in the barn for free", pet.Barn == true and Pens.stored(pm.Pets) == 1 and Pens.placed(pm.Pets) == pm.Slots)
act(mod, "Place", pet.Id, false)
World.run(1)
check("and come back into a full pen", not pet.Barn and Pens.placed(pm.Pets) == pm.Slots and Pens.stored(pm.Pets) == 1)

pm.Rebirths, pm.Runs, pm.Open, pm.Potions = 11, 60, true, { Cosmic = 9 }
pb.Rebirths, pb.Runs, pb.Open = 11, 60, true
World.run(3)
act(mod, "Potion", "Cosmic", pet.Id)
World.run(1)
check("no potion on it", pet.Variant == 1 and pm.Potions.Cosmic == 9)
local id = pet.Id
for k = 1, 3 do
	table.insert(pm.Pets, { Id = 800 + k, Name = NAME, Variant = 1, Size = 1, Odds = 2, Barn = true })
end
act(mod, "Fuse", id)
World.run(1)
check("no mixing even with four", has(pm) == 4 and #Fuse.mates(pm.Pets, pet) == 0)
for index = #pm.Pets, 1, -1 do
	if pm.Pets[index].Id > 800 and pm.Pets[index].Id < 804 then
		table.remove(pm.Pets, index)
	end
end
check("never on the weak list", Worth.dear(pet, 1e15) and not table.find(Worth.weak({ { Id = 1, Name = NAME, Variant = 1, Size = 1, Odds = 2, Barn = true } }, 1e15), 1) and #Worth.weak({ { Id = 1, Name = NAME, Variant = 1, Size = 1, Odds = 2, Barn = true } }, 1e15) == 0)
World.run(3)
act(mod, "TradeAsk", 21)
World.run(0.5)
act(boss, "TradeYes", 22)
World.run(0.5)
check("a trade is open", lm.Trade and lm.Trade[1] ~= nil)
act(mod, "TradePut", id)
World.run(0.3)
check("it cannot be put in a trade", lm.Trade[1] and #lm.Trade[1].Mine == 0)
act(mod, "TradePut", 700)
World.run(0.3)
check("other pets still can", lm.Trade[1] and #lm.Trade[1].Mine == 1)
act(mod, "TradeStop")
lm.Exist = nil
act(mod, "Exist", NAME, 1, 1)
World.run(1)
check("the count is not told", lm.Exist == nil)
World.run(70)
local counted = false
for name in pm.Census do
	counted = counted or string.find(name, tostring(Animals.Index[NAME]), 1, true) == 1
end
check("and never counted", not counted and next(pm.Census) ~= nil)

World.leave(mod)
World.run(3)
local again, la, pa = Suite.arrive(22, "Mod")
World.run(1)
check("it is saved", has(pa) == 1 and #pa.Odd == 0 and Pens.placed(pa.Pets) == pa.Slots)
local _, mine = has(pa)
Money.settle(again)
World.run(1)
act(again, "Sell", { mine.Id })
World.run(1)
check("it can be sold for little", has(pa) == 0 and Catch.price(mine) == Config.Pen.Sell, Catch.price(mine))
Suite.finish()
