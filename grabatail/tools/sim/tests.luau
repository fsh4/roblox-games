local Engine = require("./engine")
local World = require("./world")
local game = World.load("build/game.rbxl")
local pass, fail = 0, 0
local function check(name, ok, extra)
	if ok then
		pass += 1
	else
		fail += 1
		print("FAIL " .. name .. (if extra ~= nil then "  [" .. tostring(extra) .. "]" else ""))
	end
end
local net = game:GetService("ReplicatedStorage").Net
local function ctx(player)
	return { side = "client", key = "t" .. player.UserId, player = player }
end
local function send(player, ...)
	Engine.Context = ctx(player)
	net.Act:FireServer(...)
end
local function state(player, list)
	Engine.Context = ctx(player)
	net.State:FireServer(list)
end
local function listen(player)
	local log = { n = {} }
	Engine.Context = ctx(player)
	net.Tell.OnClientEvent:Connect(function(name, ...)
		log[name] = table.pack(...)
		log.n[name] = (log.n[name] or 0) + 1
		if name == "Patch" then
			for key, value in (...) do
				log["Patch_" .. key] = value
			end
		end
	end)
	net.State.OnClientEvent:Connect(function(id, data)
		log.State = { id, data }
	end)
	send(player, "Hello")
	return log
end
World.boot()
World.run(0.5)
local Data, Runs, Shop, Track = World.server("Data"), World.server("Runs"), World.server("Shop"), World.server("Track")
local function shared(name)
	return World.within(World.serverContext, function()
		return Engine.require(game:GetService("ReplicatedStorage").Shared[name])
	end)
end
local Products, Herd, Worlds, Grip, Config = shared("Products"), shared("Herd"), shared("Worlds"), shared("Grip"), shared("Config")
local store = Config.SaveKey
local function row(player, s, more)
	local list = { s, 0, 0, 2, 1, 1, s + 8, 0, 0, 0, 0, 0 }
	for key, value in more or {} do
		list[key] = value
	end
	return list
end

local a = World.join(11, "Ada")
World.run(1.5)
local la = listen(a)
World.run(0.5)
local pa = Data.get(a)
check("profile and offers arrive", la.Profile and la.Offer and #la.Offer[1] == 6 and la.Profile[1].Best == 0)
check("first animal is the pig", la.Offer[1][1].Name == "Pig")
check("character stands in the hub", a.Character and not a.Character.HumanoidRootPart.Anchored)
check("leaderstats", a.leaderstats.Best.Value == 0 and a.leaderstats.Tails.Value == 0)

local junk = { 0 / 0, -1, 1e300, "x", "", true, {}, { 1, 2 }, { a = 1 }, 2.5, string.rep("z", 5000), 99 }
for _, name in { "Start", "Grab", "Step", "Over", "End", "Home", "Follow", "Pull", "Buy", "Wear", "Gift", "Set", "Boards", "Nope" } do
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
check("junk input does nothing", pa.Coins == 0 and pa.Runs == 0 and pa.Glove == "Bare" and #pa.Worn == 0 and next(pa.Tails) == nil, pa.Coins)

send(a, "Start", 3)
World.run(0.3)
check("locked world refused", Runs.Live[a] == nil)
send(a, "Start", 1)
World.run(0.3)
local run = Runs.Live[a]
check("run starts and holds the character", run ~= nil and a.Character.HumanoidRootPart.Anchored and pa.Tails.Pig == 1)
state(a, row(a, 1e9))
World.run(0.2)
check("teleport is capped", run.S < 300, run.S)
state(a, row(a, 0 / 0))
state(a, row(a, 100, { [5] = "x" }))
World.run(0.2)
World.run(6)
send(a, "Grab", 1, 300, "Land", 1)
World.run(0.5)
local name, variant = Herd.pick(run.Seed, 1, 1, run.Luck)
check("grab gives the animal of that number", Grip.owns(pa.Tails, name, variant), name)
local grabs = run.Grabs
send(a, "Grab", 1, 320, "Land", 1)
World.run(0.5)
send(a, "Grab", 2, 320, "Land", 1)
send(a, "Grab", 3, 330, "Land", 1)
World.run(0.5)
check("same or too quick grabs refused", run.Grabs == grabs + 1, run.Grabs)
send(a, "Grab", 6, 2600, "Land", 1)
World.run(0.5)
World.run(8)
state(a, row(a, 900))
World.run(0.2)
send(a, "Over")
World.run(0.2)
send(a, "End", 1e9, 1e9)
World.run(0.5)
local result = la.Result and la.Result[1]
check("result arrives", result ~= nil and result.Top <= 1300 and result.Record, result and result.Top)
check("coins are capped", result and result.Coins < 12000 and pa.Coins == result.Coins, pa.Coins)
check("grip grows", pa.Trained > 5 and result.Grip > result.Was, pa.Trained)
send(a, "End", 5000, 5000)
World.run(0.3)
check("second End ignored", la.n.Result == 1)
send(a, "Home")
World.run(0.3)
check("home frees the character", not a.Character.HumanoidRootPart.Anchored)

pa.Coins = 300
send(a, "Buy", "King")
World.run(0.2)
check("too expensive", pa.Glove == "Bare" and pa.Coins == 300)
send(a, "Buy", "Garden")
World.run(0.2)
check("glove bought", pa.Glove == "Garden" and pa.Coins == 50 and a:GetAttribute("Glove") == "Garden", pa.Coins)
send(a, "Buy", "Bare")
World.run(0.2)
send(a, "Buy", "Garden")
World.run(0.2)
check("switching is free", pa.Glove == "Garden" and pa.Coins == 50)

send(a, "Wear", "Dragon:1")
World.run(0.2)
check("cannot wear unowned tail", #pa.Worn == 0)
send(a, "Wear", "Pig:1")
World.run(0.2)
check("wear a tail", pa.Worn[1] == "Pig:1" and a:GetAttribute("Worn") == "Pig:1")
send(a, "Wear", name .. ":" .. variant)
World.run(0.2)
check("slots are limited", #pa.Worn == Grip.slots(select(2, Grip.count(pa.Tails))), #pa.Worn)
for _, info in shared("Animals").List do
	pa.Tails[info.Name] = 15
end
for _, info in shared("Animals").List do
	send(a, "Wear", info.Name .. ":4")
	World.run(0.05)
end
World.run(0.2)
check("nine tails at most", #pa.Worn == 9, #pa.Worn)

local before = pa.Coins
send(a, "Gift")
World.run(0.2)
send(a, "Gift")
World.run(0.2)
check("gift once a day", pa.Coins == before + 150, pa.Coins - before)
Engine.DayShift = 1
send(a, "Gift")
World.run(0.2)
check("second day pays more", pa.Coins == before + 450 and pa.Gift.Streak == 2, pa.Coins - before)
Engine.DayShift = 4
send(a, "Gift")
World.run(0.2)
check("streak resets after a gap", pa.Gift.Streak == 1)
send(a, "Set", "Music", false)
World.run(0.2)
check("setting kept", pa.Set.Music == false and pa.Set.Sound == true)

Products.Items[1].Id, Products.Items[2].Id = 501, 502
local receipt = game:GetService("MarketplaceService").ProcessReceipt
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

local b = World.join(12, "Ben")
World.run(1.5)
local lb = listen(b)
World.run(0.5)
local pb = Data.get(b)
state(a, row(a, 400))
World.run(0.3)
check("others see the rider", lb.State and lb.State[1] == 11 and lb.State[2][1] == 400)
send(b, "Follow", 11)
World.run(0.3)
check("guest joins", Runs.Live[b] and Runs.Live[b].Lead == a and la.Join and la.Join[1] == 12)
for _ = 1, 10 do
	send(b, "Pull")
	World.run(0.05)
end
World.run(0.2)
check("pull reaches the leader but is limited", la.n.Pull and la.n.Pull >= 3 and la.n.Pull <= 5, la.n.Pull)
send(b, "Grab", 9, 500, "Land", 1)
World.run(0.3)
check("guest cannot grab", next(pb.Tails) == nil)
World.run(5)
state(a, row(a, 1400))
World.run(0.2)
send(a, "End", 1400, 200)
World.run(0.5)
check("both get a result", lb.Result and la.n.Result == 2)
check("guest earns a share", lb.Result[1].Coins > 0 and pb.Trained > 0 and pb.Runs == 0 and pb.Best == 0, lb.Result[1].Coins)
send(b, "Home")
send(b, "Start", 1)
World.run(3)
state(b, row(b, 300))
World.run(0.2)
local late = World.join(13, "Cem")
World.run(1)
World.leave(late)
World.run(2)
send(a, "Home")
send(a, "Follow", 12)
World.run(0.4)
World.leave(b)
World.run(1.5)
check("leader leaves: guest gets a result", Runs.Live[a] == nil and la.n.Result == 3, la.n.Result)
check("leader's ride is saved", Engine.Stores[store].u12.Profile.Runs == 1 and Engine.Stores[store].u12.Profile.Best >= 300 and Engine.Stores[store].u12.Lock == nil)

local coins, best = pa.Coins, pa.Best
World.leave(a)
World.run(1.5)
local saved = Engine.Stores[store].u11
check("saved on leave, lock released", saved.Profile.Coins == coins and saved.Lock == nil)
a = World.join(11, "Ada")
World.run(2)
check("progress restored", Data.get(a).Coins == coins and Data.get(a).Best == best and #Data.get(a).Worn == 9 and Data.get(a).Glove == "Garden")
World.leave(a)
World.run(1.5)

Engine.Stores[store].u11.Lock = { Job = "other", At = os.time() + 1e9 }
a = World.join(11, "Ada")
World.run(6)
check("waits while another server holds the save", Data.get(a) == nil)
Engine.Stores[store].u11.Lock = nil
World.run(4)
check("then loads it", Data.get(a) and Data.get(a).Coins == coins)
Engine.Stores[store].u11.Lock = { Job = "other", At = os.time() + 1e9 }
Data.get(a).Coins = 1
World.within(World.serverContext, function()
	Engine.task.spawn(Data.save, a)
end)
World.run(1)
check("never writes over another server", Engine.Stores[store].u11.Profile.Coins == coins and Engine.Kicked ~= nil and not Data.live(a))
World.leave(a)
World.run(1)
Engine.Stores[store].u11.Lock = nil

Engine.StoreDown = true
a = World.join(11, "Ada")
World.run(40)
check("plays without saving when the store is down", Data.get(a) and a:GetAttribute("NoSave") == true)
Engine.StoreDown = false
Data.get(a).Coins = 7
World.leave(a)
World.run(8)
check("a blank profile never replaces a save", Engine.Stores[store].u11.Profile.Coins == coins, Engine.Stores[store].u11.Profile.Coins)

a = World.join(11, "Ada")
World.run(2)
Data.get(a).Coins = 4242
Engine.in_(World.serverContext, Engine.CloseHandler)
World.run(3)
check("shutdown saves", Engine.Stores[store].u11.Profile.Coins == 4242 and Engine.Stores[store].u11.Lock == nil)
World.run(80)
World.within(World.serverContext, function()
	World.server("Badges").reached(a, 7100)
end)
World.run(1)
local badges = {}
for _, badge in shared("Badges") do
	badges[badge.Key] = Engine.Badges["11:" .. badge.Id] == true
end
check("badges follow the worlds reached", badges.Tail and badges.Savanna and badges.Jungle and not badges.Snow and not badges.Dino)
check("boards filled", Engine.Stores[store .. "_Best"] and next(Engine.Stores[store .. "_Best"]) ~= nil)
print(pass .. " passed, " .. fail .. " failed, problems " .. World.problems())
