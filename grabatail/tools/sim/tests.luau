local Engine = require("./engine")
local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check, send, state, row, act = Suite.check, Suite.send, Suite.state, Suite.row, Suite.act
local Data, Runs = World.server("Data"), World.server("Runs")
local Products, Herd, Worlds, Grip, Config, Catch = Suite.shared("Products"), Suite.shared("Herd"), Suite.shared("Worlds"), Suite.shared("Grip"), Suite.shared("Config"), Suite.shared("Catch")
local store = Config.SaveKey

local a, la, pa = Suite.arrive(11, "Ada")
check("profile and offers arrive", la.Profile and la.Offer and #la.Offer[1] == #Worlds.List and la.Profile[1].Best == 0 and la.Profile[1].Slots == 6)
check("first animal is the pig", la.Offer[1][1].Name == "Pig")
check("character stands in the hub", a.Character and not a.Character.HumanoidRootPart.Anchored)
check("leaderstats", a.leaderstats.Best.Value == 0 and a.leaderstats["Coins/s"].Value == 0)

local junk = { 0 / 0, -1, 1e300, "x", "", true, {}, { 1, 2 }, { a = 1 }, 2.5, string.rep("z", 5000), 99 }
for _, name in { "Start", "Grab", "Step", "Over", "End", "Home", "Follow", "Throw", "Buy", "Wear", "Gift", "Set", "Boards", "Slot", "Place", "Best", "Sell", "SellBarn", "Pens", "Train", "Rep", "Bar", "Quest", "Rebirth", "Album", "Goal", "Learn", "Code", "TradeAsk", "TradeYes", "TradePut", "TradeReady", "TradeStop", "Pop", "AdminDoor", "Cube", "Nope" } do
	for i, value in junk do
		if name ~= "Gift" and not (name == "Start" and value == 1) then
			send(a, name, value, junk[(i % #junk) + 1], junk[(i + 3) % #junk + 1])
			World.run(0.05)
		end
	end
	send(a, name == "Gift" and "Nope" or (name == "Start" and "Nope" or name))
end
send(a, 5)
send(a, {})
state(a, 5)
state(a, {})
state(a, { 1, 2, 3 })
World.run(1.2)
check("junk input does nothing", pa.Coins == 0 and pa.Runs == 0 and pa.Glove == "Bare" and #pa.Worn == 0 and next(pa.Tails) == nil and #pa.Pets == 0 and pa.Slots == 6 and pa.Trained <= Config.Train.Gain[1] * 40 and pa.Bar == 1 and pa.Set.Show == 1, pa.Trained)
local warmed = pa.Trained

act(a, "Start", 3)
check("locked world refused", Runs.Live[a] == nil)
act(a, "Start", 1)
local run = Runs.Live[a]
check("run starts and holds the character", run ~= nil and a.Character.HumanoidRootPart.Anchored and pa.Tails.Pig == 1 and a:GetAttribute("Running") == true)
state(a, row(1e9))
World.run(0.2)
check("teleport is capped", run.S < 300, run.S)
state(a, row(0 / 0))
state(a, row(100, { [5] = "x" }))
World.run(6.2)
send(a, "Grab", 1, 300, "Land", 1, true)
World.run(0.5)
local name, variant = Herd.pick(run.Seed, 1, 1, run.Luck)
check("grab gives the animal of that number", Grip.owns(pa.Tails, name, variant) and run.Held.Name == name and run.Perfects == 1, name)
local grabs = run.Grabs
send(a, "Grab", 1, 320, "Land", 1)
World.run(0.5)
send(a, "Grab", 2, 320, "Land", 1)
send(a, "Grab", 3, 330, "Land", 1)
World.run(0.5)
check("same or too quick grabs refused", run.Grabs == grabs + 1, run.Grabs)
World.run(8)
state(a, row(900))
World.run(0.2)
send(a, "Over")
World.run(0.2)
local held = run.Held
send(a, "End", 1e9, 1e9, "Home")
World.run(0.5)
local result = la.Result and la.Result[1]
check("result arrives", result ~= nil and result.Top <= 1300 and result.Record, result and result.Top)
check("coins are capped", result and result.Coins < 12000 and math.abs(pa.Coins - result.Coins) < 20, pa.Coins)
check("grip grows", pa.Trained > warmed + 5 and result.Grip > result.Was, pa.Trained)
local home = {}
for _, pet in pa.Pets do
	home[pet.Name] = true
end
check("the held animals come home", result.Catch and home[result.Catch.Pet.Name] and #pa.Pets == #result.List and #pa.Pets >= 1 and #pa.Pets <= Config.Cart.Room, #pa.Pets .. " held " .. held.Name)
check("a fall never counts as home", result.Safe == false and result.Catch.Count.Fell == true)
check("the luck shown is the luck rolled", math.abs(Catch.luck(result.Catch.Count) - result.Catch.Luck) < 1e-6)
send(a, "End", 5000, 5000)
World.run(0.3)
check("second End ignored", la.n.Result == 1)
act(a, "Home")
check("home frees the character", not a.Character.HumanoidRootPart.Anchored and a:GetAttribute("Running") == nil)

local pets = #pa.Pets
World.run(10)
for _ = 1, 8 do
	send(a, "Start", 1)
	World.run(0.1)
	send(a, "End", 10, 0)
	World.run(0.1)
end
check("start and stop spam runs out of crates", #pa.Pets <= pets + 4, #pa.Pets - pets)
send(a, "Home")
World.run(10)
act(a, "Start", 1)
World.run(9)
state(a, row(700))
World.run(0.3)
send(a, "End", 700, 100, "Home")
World.run(0.5)
check("walking home keeps the luck", la.Result[1].Safe == true and la.Result[1].Catch.Count.Fell == false)
act(a, "Home")

pa.Pets = {}
pa.Coins = 200
act(a, "Buy", "King")
check("too expensive", pa.Glove == "Bare" and pa.Coins == 200)
pa.Coins = 550
act(a, "Buy", "Garden")
check("glove bought", pa.Glove == "Garden" and pa.Coins == 50 and a:GetAttribute("Glove") == "Garden", pa.Coins)
act(a, "Buy", "Bare")
act(a, "Buy", "Garden")
check("switching is free", pa.Glove == "Garden" and pa.Coins == 50)

check("new tails are worn by themselves", #pa.Worn >= 1 and #pa.Worn <= Suite.shared("Grip").slots(select(2, Suite.shared("Grip").count(pa.Tails))), #pa.Worn)
pa.Worn = {}
act(a, "Wear", "Pig:1")
check("tails are not worn before the first rebirth", #pa.Worn == 0)
pa.Rebirths = 1
act(a, "Wear", "Dragon:1")
check("cannot wear unowned tail", #pa.Worn == 0)
local Hold = Suite.shared("Grip")
local bare = World.server("Runs").max(a)
act(a, "Wear", "Pig:1")
check("a worn tail adds its own power", math.abs(World.server("Runs").max(a) - bare * (1 + Hold.power("Pig", 1))) < 0.01)
check("doubles and unowned tails add nothing", Hold.worn({ Pig = 1 }, { "Pig:1", "Pig:1", "Dragon:4", "x", "Pig:99" }) == Hold.power("Pig", 1))
check("wear a tail", pa.Worn[1] == "Pig:1" and a:GetAttribute("Worn") == "Pig:1")
for _, info in Suite.shared("Animals").List do
	pa.Tails[info.Name] = 2 ^ #Suite.shared("Animals").Variants - 1
end
for _, info in Suite.shared("Animals").List do
	send(a, "Wear", info.Name .. ":4")
	World.run(0.05)
end
World.run(0.2)
check("nine tails at most", #pa.Worn == Config.Wear, #pa.Worn)
act(a, "WearBest")
local top = Hold.worn(pa.Tails, pa.Worn)
check("best tails are the strongest set", #pa.Worn == Config.Wear and top >= Hold.power("Dragon", 7) and top == Hold.worn(pa.Tails, Hold.best(pa.Tails)))
pa.Rebirths = 0

local before = pa.Coins
act(a, "Gift")
act(a, "Gift")
check("gift once a day", pa.Coins == before + 150, pa.Coins - before)
World.run(6)
Engine.DayShift = 1
act(a, "Gift")
check("second day pays more", pa.Coins == before + 400 and pa.Gift.Streak == 2, pa.Coins - before)
World.run(6)
Engine.DayShift = 4
act(a, "Gift")
check("streak resets after a gap", pa.Gift.Streak == 1)
act(a, "Set", "Music", false)
check("setting kept", pa.Set.Music == false and pa.Set.Sound == true)

Products.Items[1].Id, Products.Items[2].Id = 501, 502
local receipt = Suite.Game:GetService("MarketplaceService").ProcessReceipt
local function pay(id, purchase, who, time)
	local verdict
	Engine.in_(World.serverContext, function()
		verdict = receipt({ PlayerId = who or 11, ProductId = id, PurchaseId = purchase })
	end)
	World.run(time or 3)
	return verdict and verdict.Name
end
before = pa.Coins
check("coin bag", pay(502, "p1") == "PurchaseGranted" and pa.Coins == before + 2500, pa.Coins - before)
check("same receipt once", pay(502, "p1") == "PurchaseGranted" and pa.Coins == before + 2500, pa.Coins - before)
check("unknown product waits", pay(999, "p9") == "NotProcessedYet")
check("absent player waits", pay(502, "p9", 77) == "NotProcessedYet")
Engine.StoreDown = true
check("waits when saving fails", pay(502, "p2", nil, 17) == "NotProcessedYet")
Engine.StoreDown = false
check("retry grants once", pay(502, "p2") == "PurchaseGranted" and pa.Coins == before + 5000, pa.Coins - before)
check("late second chance pays coins", pay(501, "p3") == "PurchaseGranted" and pa.Coins == before + 6500 and la.Toast)
send(a, "Start", 1)
World.run(2)
send(a, "Over")
World.run(0.2)
check("second chance revives", pay(501, "p4") == "PurchaseGranted" and la.Revive ~= nil and Runs.Live[a] and not Runs.Live[a].Over)
Products.Items[1].Id, Products.Items[2].Id = 0, 0
check("starts with a free revive", pa.Spare >= 1, pa.Spare)
act(a, "Spare")
pa.Spare -= pa.Spare - 1
Runs.Live[a].Over, Runs.Live[a].Chance = false, false
la.Revive, la.NoSpare = nil, nil
act(a, "Spare", true)
check("no free revive while riding", la.Revive == nil and la.NoSpare ~= nil and pa.Spare == 1, pa.Spare)
send(a, "Over")
World.run(0.2)
act(a, "Spare", true)
check("free revive", la.Revive ~= nil and pa.Spare == 0 and not Runs.Live[a].Over and la.Patch[1].Spare.Count == 0, pa.Spare)
Runs.Live[a].Over, Runs.Live[a].Chance = true, false
la.Revive = nil
act(a, "Spare", true)
check("none left", la.Revive == nil and pa.Spare == 0)
pa.SpareAt -= 48 * 3600
act(a, "Spare")
check("a new one after two days", pa.Spare == 1 and la.Patch[1].Spare.Count == 1, pa.Spare)
pa.SpareAt -= 480 * 3600
act(a, "Spare")
check("never more than two", pa.Spare == 2 and la.Patch[1].Spare.Next == 0, pa.Spare)
Runs.Live[a].Over = false

local b, lb, pb = Suite.arrive(12, "Ben")
state(a, row(300, { [13] = string.rep("x", 9000) }))
World.run(0.3)
check("text in the trailer numbers is not passed on", lb.State == nil or lb.State[2][1] ~= 300)
state(a, row(350, { [13] = 21, [14] = 0, [15] = 0, [16] = 50, [17] = 22, [18] = string.rep("x", 9000) }))
World.run(0.3)
check("text as the size is not passed on", lb.State == nil or lb.State[2][1] ~= 350)
state(a, row(400, { [13] = 33, [14] = 0, [15] = 0, [16] = 50, [17] = 34, [18] = 3, [19] = 5 }))
World.run(0.3)
check("others see the rider", lb.State and lb.State[1] == 11 and lb.State[2][1] == 400)
check("only eighteen numbers are passed on", lb.State and #lb.State[2] == 18 and lb.State[2][13] == 33 and lb.State[2][17] == 34 and lb.State[2][18] == 3, lb.State and #lb.State[2])
act(b, "Follow", 11)
check("co-op is closed for now", Runs.Live[b] == nil)
Suite.shared("Crew").Open = true
act(b, "Follow", 11)
check("guest joins", Runs.Live[b] and Runs.Live[b].Lead == a and la.Join and la.Join[1] == 12)
for _ = 1, 10 do
	send(b, "Throw")
	World.run(0.05)
end
check("no throw while still in the air", la.n.Throw == nil, la.n.Throw)
World.run(3.2)
for _ = 1, 20 do
	send(b, "Throw")
	World.run(0.05)
end
World.run(0.2)
check("a throw reaches everyone once per wait", la.n.Throw == 1 and la.Throw[1] == 12 and la.Throw[2] == 11 and la.Throw[3] == "Honey" and la.Throw[4] == 1, la.n.Throw)
World.run(4.5)
send(b, "Throw")
World.run(0.2)
check("the next throw is another item", la.n.Throw == 2 and la.Throw[3] == "Magnet", la.n.Throw)
act(b, "Grab", 9, 500, "Land", 1)
check("guest cannot grab", next(pb.Tails) == nil)
World.run(5)
state(a, row(1400))
World.run(0.2)
local results = la.n.Result
send(a, "End", 1400, 200)
World.run(0.5)
check("both get a result", lb.Result and la.n.Result == results + 1)
check("guest earns a share but no animal", lb.Result[1].Coins > 0 and lb.Result[1].Catch == nil and #pb.Pets == 0 and pb.Trained > 0 and pb.Runs == 0 and pb.Best == 0, lb.Result[1].Coins)
send(b, "Home")
send(b, "Start", 1)
World.run(3)
state(b, row(300))
World.run(0.2)
local late = World.join(13, "Cem")
World.run(1)
World.leave(late)
World.run(2)
send(a, "Home")
act(a, "Follow", 12)
World.leave(b)
World.run(1.5)
check("leader leaves: guest gets a result", Runs.Live[a] == nil and la.n.Result == results + 2, la.n.Result)
local kept = Engine.Stores[store].u12
check("leader's ride is saved with the animal", kept.Data.Runs == 1 and kept.Data.Bar == 1 and kept.Data.Best >= 300 and #kept.Data.Pets == 1 and kept.MetaData.ActiveSession == nil)

pa.Pets = {}
local coins, best = pa.Coins, pa.Best
World.leave(a)
World.run(1.5)
local saved = Engine.Stores[store].u11
check("saved on leave, lock released", saved.Data.Coins == coins and saved.MetaData.ActiveSession == nil)
a = World.join(11, "Ada")
World.run(2)
check("progress restored", Data.get(a).Coins == coins and Data.get(a).Best == best and #Data.get(a).Worn == Config.Wear and Data.get(a).Glove == "Garden")
World.leave(a)
World.run(1.5)

local meta = Engine.Stores[store].u11.MetaData
meta.ActiveSession = { 17581720949, "job-2", "elsewhere" }
a = World.join(11, "Ada")
World.run(6)
check("waits while another server holds the save", Data.get(a) == nil)
check("asks the other server to let go", Engine.Messages[#Engine.Messages][1] == "PS_elsewhere")
Engine.Stores[store].u11.MetaData.ActiveSession = nil
World.run(12)
check("then loads it", Data.get(a) and Data.get(a).Coins == coins)
Engine.Stores[store].u11.MetaData.ActiveSession = { 17581720949, "job-2", "elsewhere" }
Data.get(a).Coins = 1
World.within(World.serverContext, function()
	Engine.task.spawn(Data.save, a)
end)
World.run(1)
check("never writes over another server", Engine.Stores[store].u11.Data.Coins == coins and Engine.Kicked ~= nil and not Data.live(a))
World.leave(a)
World.run(1)
Engine.Stores[store].u11.MetaData.ActiveSession = nil

local old = { Coins = 777, Trained = 50, Best = 9000, Long = true, Version = 4, Pets = { { Id = 1, Name = "Cow", Variant = 1, Size = 1, Odds = 2 } }, NextId = 2, Slots = 8 }
Engine.Stores[Config.OldKey] = { u51 = { Profile = old }, u52 = { Profile = table.clone(old), Lock = { Job = "old", At = meta.LastUpdate } } }
local movers = { World.join(51, "Old"), World.join(52, "Busy") }
World.run(3)
check("an old save moves over", Data.get(movers[1]).Coins >= 777 and #Data.get(movers[1]).Pets == 1 and Data.get(movers[1]).Slots == 8)
check("the old save stays as it was", Engine.Stores[Config.OldKey].u51.Profile.Coins == 777)
check("an old server may finish first", Data.get(movers[2]) == nil)
Engine.Stores[Config.OldKey].u52 = { Profile = { Coins = 900, Version = 4, Long = true } }
World.run(4)
check("then its last save is taken", Data.get(movers[2]) and Data.get(movers[2]).Coins == 900)
Data.get(movers[2]).Coins = 5
World.leave(movers[2])
World.run(2)
movers[2] = World.join(52, "Busy")
World.run(2)
check("the move happens once", Data.get(movers[2]).Coins == 5)
Engine.StoreFault = function(name)
	return name == Config.OldKey
end
Engine.Stores[Config.OldKey].u53 = { Profile = { Coins = 123, Version = 4, Long = true } }
local lost = World.join(53, "Lost")
World.run(40)
check("no blank start when the old save cannot be read", lost:GetAttribute("NoSave") == true and not Data.live(lost))
Engine.StoreFault = nil
World.leave(lost)
World.run(2)
lost = World.join(53, "Lost")
World.run(3)
check("it is read the next time", Data.get(lost).Coins == 123 and Data.live(lost))
for _, player in { lost, movers[1], movers[2] } do
	World.leave(player)
end
World.run(2)

Engine.StoreDown = true
a = World.join(11, "Ada")
World.run(60)
check("a save that does not load sends the player out with a kind text", a:GetAttribute("NoSave") == true and string.find(Engine.Kicked or "", "Nothing is lost") ~= nil, Engine.Kicked)
Engine.StoreDown = false
Data.get(a).Coins = 7
World.leave(a)
World.run(8)
check("a blank profile never replaces a save", Engine.Stores[store].u11.Data.Coins == coins, Engine.Stores[store].u11.Data.Coins)

a = World.join(11, "Ada")
World.run(2)
Data.get(a).Coins = 4242
Engine.in_(World.serverContext, Engine.CloseHandler)
World.run(3)
check("shutdown saves", Engine.Stores[store].u11.Data.Coins == 4242 and Engine.Stores[store].u11.MetaData.ActiveSession == nil)
World.run(80)
World.within(World.serverContext, function()
	World.server("Badges").reached(a, Worlds.List[5].From - 100)
end)
World.run(1)
local badges = {}
for _, badge in Suite.shared("Badges") do
	badges[badge.Key] = Engine.Badges["11:" .. badge.Id] == true
end
check("badges follow the worlds reached", badges.Tail and badges.Savanna and badges.Jungle and not badges.Snow and not badges.Dino)
Suite.finish()
