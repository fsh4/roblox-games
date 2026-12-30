local Engine = require("./engine")
local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check, send, state, row, act = Suite.check, Suite.send, Suite.state, Suite.row, Suite.act
local Runs = World.server("Runs")
local Config, Catch = Suite.shared("Config"), Suite.shared("Catch")
local a, la, pa = Suite.arrive(11, "Ada")

local Cart, Animals = Suite.shared("Cart"), Suite.shared("Animals")
World.run(10)
local function ride(top, how, picks, extra)
	act(a, "Start", 1)
	local at = Runs.Live[a]
	local s = 0
	for k = 1, 4 do
		World.run(6)
		s += 260
		state(a, row(s))
		World.run(0.1)
		send(a, "Grab", k, s, "Land", 1)
		World.run(0.1)
	end
	World.run(extra or 6)
	while s < top do
		s += 700
		World.run(5)
		state(a, row(math.min(s, top)))
		World.run(0.1)
	end
	at.Top = math.max(at.Top, top)
	at.At -= 60
	send(a, "End", top, 100, how, picks)
	World.run(0.5)
	local list = la.Result[1].List or {}
	act(a, "Home")
	World.run(9)
	return list, at
end
local crates = pa.Crates
local list, was = ride(1500, "Home", { 1, 2, 3 })
local function lucky(rows)
	local count = 0
	for _, item in rows do
		count += if item.Count then 1 else 0
	end
	return count
end
check("two tamed animals come home as crates", #list == 2 and lucky(list) == 2 and pa.Crates == crates + 2, #list)
list, was = ride(8700, "Home", { 1, 3, 4, 2 })
check("far away it is still two", #list == 2 and lucky(list) == 2 and la.Result[1].Safe == true, #list)
check("the crates go from common to rare", list[1].Pet.Odds <= list[2].Pet.Odds and la.Result[1].Catch.Pet.Id == list[2].Pet.Id)
list, was = ride(8700, "Fall", { 1, 2, 3 })
check("a fall brings both, one as a crate", #list == 2 and lucky(list) == 1, #list)
list, was = ride(8700, "Home", { 9, 9, "x", 1, 1, 3500 })
check("animals never held are refused", #list == 1 and list[1].Pet.Name == was.Log[1].Name, #list)
list, was = ride(1500, "Fall", {}, 0)
check("nothing tamed gives the animal in hand", #list == 1 and list[1].Pet.Name == was.Held.Name)
check("a look is certain by the third run", pa.Shiny == true)
local before = #pa.Pets
pa.Slots = 6
for k = 1, 70 do
	table.insert(pa.Pets, { Id = 5000 + k, Name = "Pig", Variant = 1, Size = 1, Odds = 8, Barn = true })
end
local coins, owned = pa.Coins, #pa.Pets
local barn = 0
for _, pet in pa.Pets do
	barn += if pet.Barn then 1 else 0
end
if barn < 75 then
	list = ride(1500, "Home", { 1, 2 })
	check("a full barn never sells or loses", #pa.Pets == owned + 2 and #list == 2, #pa.Pets - owned)
end
for k = 1, 10 do
	table.insert(pa.Pets, { Id = 5100 + k, Name = "Pig", Variant = 1, Size = 1, Odds = 8, Barn = true })
end
act(a, "Start", 1)
check("no ride while the barn overflows", Runs.Live[a] == nil)
for index = #pa.Pets, 1, -1 do
	if pa.Pets[index].Id > 5000 then
		table.remove(pa.Pets, index)
	end
end
pa.Crates = 9
list = ride(1500, "Home", { 1 })
list = { list[#list] }
check("every tenth crate has double luck", list[1].Count.Tenth == true and math.abs(Catch.luck(list[1].Count) - list[1].Luck) < 1e-6 and pa.Crates == 10)
check("the gold crate is never plain", list[1].Pet.Variant > 1 and Animals.better(list[1].Pet.Variant, 2) == list[1].Pet.Variant, list[1].Pet.Variant)
local plain = 0
for _ = 1, 6 do
	pa.Crates = 9
	local rows = ride(1500, "Home", { 1 })
	plain += if rows[1].Pet.Variant == 1 then 1 else 0
end
check("the gold crate is never plain, six times in a row", plain == 0, plain)

local trained = pa.Trained
act(a, "Train", true)
check("training starts", a:GetAttribute("Training") == 1)
for _ = 1, 40 do
	send(a, "Rep", true)
	World.run(0.05)
end
check("reps are limited", pa.Trained > trained and pa.Trained <= trained + Config.Train.Gain[1] * 4, pa.Trained - trained)
trained = pa.Trained
for _ = 1, 680 do
	send(a, "Rep", false)
	World.run(2.2)
end
check("idle training ends", a:GetAttribute("Training") == nil and pa.Trained <= trained + Config.Train.Gain[1] * (Config.Train.Rest / 1.1 + 3), pa.Trained - trained)
World.server("Money").settle(a)
pa.Coins = 1000
act(a, "Bar")
check("bar too expensive", pa.Bar == 1)
World.server("Money").settle(a)
pa.Coins = 1300
act(a, "Bar")
check("second bar bought", pa.Bar == 2 and pa.Coins < 1300)
act(a, "Train", true)
act(a, "Start", 1)
check("a run ends the training", a:GetAttribute("Training") == nil)
send(a, "End", 5, 0)
World.run(0.5)
act(a, "Home")
act(a, "Set", "Show", 9)
act(a, "Set", "Show", 3)
check("crate show setting", pa.Set.Show == 3)

local News = World.server("News")
World.run(60)
local heard, told = la.n.News or 0, #Engine.Messages
World.within(World.serverContext, function()
	News.catch(a, { Id = 1, Name = "Pig", Variant = 1, Size = 1, Odds = 9000 }, 0)
	News.catch(a, { Id = 1, Name = "Pig", Variant = 4, Size = 4, Odds = 50000 }, 0)
end)
World.run(0.5)
check("news from 1 in 10,000 stays in the server", la.n.News == heard + 1 and #Engine.Messages == told, la.n.News)
World.within(World.serverContext, function()
	News.catch(a, { Id = 1, Name = "Pig", Variant = 7, Size = 4, Odds = 250000 }, 0)
	News.catch(a, { Id = 1, Name = "Pig", Variant = 7, Size = 4, Odds = 260000 }, 0)
end)
World.run(0.5)
check("one in 100,000 goes to every server, one at a time", #Engine.Messages == told + 1, #Engine.Messages)
World.run(30)
check("the best one waits its turn", #Engine.Messages == told + 2 and string.find(Engine.Messages[told + 2][2], "260000") ~= nil, #Engine.Messages)
local topic = Engine.Topics.catch1
local function hear(text)
	Engine.in_(topic[2], function()
		topic[1]({ Data = text })
	end)
	World.run(0.3)
end
hear("nonsense")
hear('{"J":"x","N":"Zoe","P":999,"V":1,"S":1,"O":5}')
check("broken news is dropped", la.World == nil)
hear('{"J":"x","N":"Zoe","P":3,"V":7,"S":5,"O":900000}')
check("news from another server arrives", la.World and la.World[1] == "Zoe" and la.World[2].Variant == 7)

Suite.finish()
