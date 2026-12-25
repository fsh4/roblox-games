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
check("one cart before Savanna", #list == 1 and list[1].Pet.Name == was.Log[1].Name and pa.Crates == crates + 1, #list)
list, was = ride(8700, "Home", { 1, 3, 4, 2 })
check("three carts from 8,500 m", #list == 3 and la.Result[1].Safe == true, #list)
check("the crates go from common to rare", #list == 3 and list[1].Pet.Odds <= list[2].Pet.Odds and list[2].Pet.Odds <= list[3].Pet.Odds and la.Result[1].Catch.Pet.Id == list[3].Pet.Id)
list, was = ride(8700, "Fall", { 1, 2, 3 })
local worth = 0
for k = 1, 3 do
	worth = math.max(worth, Cart.worth(was.Log[k].Name, was.Log[k].Variant))
end
check("a fall keeps only the best", #list == 1 and Cart.worth(list[1].Pet.Name, 1) * 1 <= worth and Animals.ByName[list[1].Pet.Name].Income * 1 > 0, #list)
list, was = ride(8700, "Home", { 9, 9, "x", 1, 1, 3500 })
check("animals never held are refused", #list == 1 and list[1].Pet.Name == was.Held.Name, #list)
list, was = ride(1500, "Fall", {}, 0)
check("nothing tamed gives the animal in hand", #list == 1 and list[1].Pet.Name == was.Held.Name)
check("a look is certain by the third run", pa.Shiny == true)
pa.Crates = 9
list = ride(1500, "Home", { 1 })
check("every tenth crate has double luck", list[1].Count.Tenth == true and math.abs(Catch.luck(list[1].Count) - list[1].Luck) < 1e-6 and pa.Crates == 10)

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
