local Engine = require("./engine")
local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check, send, state, row, act = Suite.check, Suite.send, Suite.state, Suite.row, Suite.act
local Data, Runs, Money = World.server("Data"), World.server("Runs"), World.server("Money")
local Config, Quests, Rebirth, Bubbles, Rules, Season = Suite.shared("Config"), Suite.shared("Quests"), Suite.shared("Rebirth"), Suite.shared("Bubbles"), Suite.shared("Perks"), Suite.shared("Season")
local space = Suite.Game:GetService("Workspace")

Engine.Ranks[21], Engine.Ranks[22], Engine.Ranks[23], Engine.Ranks[24] = 254, 253, 1, "down"
local boss, lb, pb = Suite.arrive(21, "Boss")
local mod, lm, pm = Suite.arrive(22, "Mod")
local thief, lt, pt = Suite.arrive(23, "Thief")
local dark, ld = Suite.arrive(24, "Dark")
World.run(1)
local command = Suite.Game:GetService("TextChatService"):FindFirstChild("AdminMenuCommand", true)
local function menu(id, text)
	Engine.signal(command, "Triggered"):Fire({ UserId = id }, text or ";menu")
	World.run(0.3)
end
for id = 21, 24 do
	menu(id)
end
menu(99)
World.run(0.5)
check("only the admin gets the menu", lb.OpenAdminMenu ~= nil and lm.OpenAdminMenu == nil and lt.OpenAdminMenu == nil and ld.OpenAdminMenu == nil)

Engine.Kicked = nil
act(mod, "Admin", "Coins", 22, 1e6)
act(mod, "Admin", "Look")
check("rank 253 is refused", pm.Coins == 0 and lm.Admin == nil and Engine.Kicked == nil)
act(thief, "Admin", "SetCoins", 23, 1e9)
act(thief, "Admin", "Luck", "All", 100, 100)
act(dark, "Admin", "Coins", 24, 1e6)
check("a stranger changes nothing", pt.Coins == 0 and thief:GetAttribute("LuckX") == 1)
act(thief, "Admin", "Coins", 23, 5)
check("three tries end in a kick", Engine.Kicked ~= nil)
Engine.Kicked = nil

local function admin(...)
	World.run(0.3)
	act(boss, "Admin", ...)
end
admin("Look")
check("the admin sees every player", lb.Admin and #lb.Admin[1].Players == 4, lb.Admin and #lb.Admin[1].Players)
admin("Coins", 22, 5000)
check("coins arrive", pm.Coins == 5000 and lb.AdminDone[1] == true, pm.Coins)
for _, bad in { 0 / 0, 1 / 0, -5, "9", {}, true, 1e300 } do
	admin("Coins", 22, bad)
	admin("SetCoins", 22, bad)
	admin("SetGrip", 22, bad)
	admin("SetBest", 22, bad)
	admin("SetRebirths", 22, bad)
	admin("Luck", 22, bad, bad)
	admin("Pet", 22, bad, bad, bad)
	admin("Start", 22, bad, bad)
	admin("Road", 22, bad, bad)
	admin("Event", nil, bad, bad)
	admin("Bubble", 22, bad)
	admin("Say", nil, bad)
	admin(bad, bad, bad)
end
check("bad values are refused", pm.Coins == 5000 and pm.Trained == 0 and pm.Best == 0 and pm.Rebirths == 0 and #pm.Pets == 0 and space:GetAttribute("EventCalls") == nil, pm.Coins)
admin("SetGrip", 22, 900)
admin("SetBest", 22, 9000)
admin("SetRebirths", 22, 2)
admin("SetBar", 22, 3)
admin("SetSlots", 22, 20)
check("values can be set", pm.Trained == 900 and pm.Best == 9000 and pm.Rebirths == 2 and pm.Bar == 3 and pm.Slots == 20, pm.Slots)
check("best opens the worlds", Runs.Offers[mod][3] ~= nil)
admin("Luck", 22, 50, 5)
check("luck reaches one player", mod:GetAttribute("LuckX") == 50 and boss:GetAttribute("LuckX") == 1, mod:GetAttribute("LuckX"))
admin("AllLuck", nil, 2, 1)
check("server luck stacks", mod:GetAttribute("LuckX") == 100 and boss:GetAttribute("LuckX") == 2)
admin("Pet", 22, "Reindeer", 7, 5)
check("a pet can be given", #pm.Pets == 1 and pm.Pets[1].Name == "Reindeer" and pm.Pets[1].Variant == 7 and pm.Pets[1].Size == 5 and pm.Tails.Reindeer == 64)
admin("Start", 22, "Dragon", 4)
check("the start animal changes", Runs.Offers[mod][1].Name == "Dragon" and lm.Offer[1][1].Name == "Dragon")
admin("Road", 22, "Unicorn", 4)
check("no road animal without a ride", lm.Spawn == nil and lb.AdminDone[1] == false)
act(mod, "Start", 1)
local run = Runs.Live[mod]
check("the ride starts with the chosen animal", run and run.Held.Name == "Dragon" and run.Held.Variant == 4)
admin("Road", 22, "Unicorn", 4)
local k = lm.Spawn and lm.Spawn[1]
check("the road animal is announced", k and lm.Spawn[2] == "Unicorn")
state(mod, row(120))
World.run(0.6)
send(mod, "Grab", k + 1, 130, "Land")
World.run(0.6)
check("a made up animal is refused", run.Held.Name == "Dragon")
send(mod, "Grab", k, 130, "Land")
World.run(0.6)
check("the road animal can be grabbed", run.Held.Name == "Unicorn" and run.Held.Variant == 4)
send(mod, "End", 130, 0, "Fall")
World.run(0.6)
act(mod, "Home")
admin("Event", nil, 2, 60, false)
local Wild = Suite.shared("Stampede")
local function live(kind)
	return Wild.find(space:GetServerTimeNow(), kind)
end
check("an event starts", live(2) ~= nil and live(2).Called == true)
admin("Event", nil, 7, 60, false)
check("two events run together", live(2) ~= nil and live(7) ~= nil and Wild.has(Wild.mask(space:GetServerTimeNow()), 2) and Wild.has(Wild.mask(space:GetServerTimeNow()), 7))
admin("EventStop", nil, 2, false)
check("one event can stop alone", live(2) == nil and live(7) ~= nil)
admin("Quiet", nil, false)
check("events can stop", #Wild.live(space:GetServerTimeNow()) == 0)
admin("Clear", nil, false)
check("the calendar comes back", (space:GetAttribute("EventCalls") or "") == "")
admin("Event", nil, 6, 120, true)
check("an event goes to all servers", live(6) ~= nil and World.Engine.Messages[#World.Engine.Messages][1] == "calls1")
admin("EventStop", nil, 6, true)
check("and stops in all servers", live(6) == nil)
admin("Clear", nil, true)
admin("Say", nil, "hello badword")
check("messages are filtered", lm.Say and lm.Say[1] == "hello #######")
check("the sender comes from the server", lm.Say and type(lm.Say[2]) == "number" and lm.Say[2] > 0 and type(lm.Say[3]) == "string", lm.Say and lm.Say[2])
admin("Kick", 21)
check("admins cannot be kicked", Engine.Kicked == nil)
admin("Look")
check("the log is kept", #lb.Admin[1].Log > 10, #lb.Admin[1].Log)
Engine.Ranks[21] = 1
World.run(130)
local before = pm.Coins
Money.settle(mod)
before = pm.Coins
send(boss, "Admin", "SetCoins", 22, 7)
World.run(0.2)
lb.OpenAdminMenu = nil
menu(21)
check("a lost role shuts the menu", lb.OpenAdminMenu == nil and pm.Coins >= before and Engine.Kicked == nil, pm.Coins)

local function pet(profile, id, name)
	table.insert(profile.Pets, { Id = id, Name = name, Variant = 1, Size = 1, Odds = 5 })
	profile.NextId = math.max(profile.NextId, id + 1)
end
pt.Rebirths, pb.Rebirths = 3, 3
pet(pt, 500, "Lion")
pet(pt, 501, "Pig")
pet(pb, 600, "Cow")
local function total()
	return #pt.Pets + #pb.Pets
end
local start = total()
act(thief, "TradeYes", 21)
check("no trade without asking", lt.Trade == nil)
act(thief, "TradeAsk", 23)
act(thief, "TradeAsk", 21)
check("the other player is asked", lb.TradeAsk and lb.TradeAsk[1] == 23)
act(boss, "TradeYes", 23)
check("the trade opens on both sides", lt.Trade and lt.Trade[1].With == 21 and lb.Trade[1].With == 23)
act(thief, "TradePut", 600)
check("you cannot offer their pet", #lt.Trade[1].Mine == 0)
act(thief, "TradePut", 501)
act(boss, "TradePut", 600)
act(thief, "TradeReady", true)
check("ready needs a moment", lt.Trade[1].Ready == false)
World.run(1.6)
act(thief, "TradeReady", true)
act(boss, "TradeReady", true)
check("the countdown runs", lt.Trade[1].Count == 3)
act(thief, "TradePut", 501)
World.run(4)
check("a late change stops the swap", total() == start and #pt.Pets == 2 and lt.Trade[1].Ready == false)
act(thief, "TradePut", 500)
World.run(1.6)
act(thief, "TradeReady", true)
act(boss, "TradeReady", true)
for index = #pt.Pets, 1, -1 do
	if pt.Pets[index].Id == 500 then
		table.remove(pt.Pets, index)
	end
end
World.run(4)
check("a pet that is gone cannot be traded", #pb.Pets == 1 and pb.Pets[1].Name == "Cow" and lt.Trade.n >= 2 and lt.Trade[1] == nil)
World.run(5)
act(thief, "TradeAsk", 21)
act(boss, "TradeYes", 23)
act(thief, "TradePut", 501)
act(boss, "TradePut", 600)
World.run(1.6)
act(thief, "TradeReady", true)
act(boss, "TradeReady", true)
World.run(3.5)
check("the swap happens once", #pt.Pets == 1 and pt.Pets[1].Name == "Cow" and #pb.Pets == 1 and pb.Pets[1].Name == "Pig")
World.run(5)
act(thief, "TradeAsk", 21)
act(boss, "TradeYes", 23)
act(thief, "Start", 1)
check("a ride ends the trade", lb.Trade[1] == nil and Runs.Live[thief] ~= nil)
send(thief, "End", 5, 0)
World.run(0.5)
act(thief, "Home")

local kid, lk, pk = Suite.arrive(31, "Kid")
check("three quests a day", lk.Patch_Quest and #lk.Patch_Quest.Rows == 3)
pk.Runs = 20
local quest = pk.Quest.Rows[1]
act(kid, "Quest", 1)
check("an open quest pays nothing", pk.Coins == 0)
for _, item in pk.Quest.Rows do
	item.Have = item.Goal
end
act(kid, "Quest", 1)
local once = pk.Coins
check("a quest pays", once >= Quests.Coins and quest.Done)
act(kid, "Quest", 1)
check("a quest pays once", pk.Coins == once)
act(kid, "Quest", 2)
act(kid, "Quest", 3)
World.run(1.2)
check("all quests give luck", kid:GetAttribute("LuckX") == 4 or kid:GetAttribute("LuckX") == 2, kid:GetAttribute("LuckX"))

act(kid, "Rebirth")
check("rebirth needs coins and distance", pk.Rebirths == 0)
pk.Coins, pk.Trained, pk.Best = Rebirth.step(0).Coins + 60, 300, Suite.shared("Worlds").List[Rebirth.step(0).World].From
act(kid, "Rebirth")
check("rebirth works", pk.Rebirths == 1 and pk.Coins < 100 and pk.Trained == 150 and pk.Best > 0 and lk.Raised and lk.Raised[2] == 1, pk.Coins)
check("rebirth raises coins", World.server("Perks").coins(kid) == 1.5)
act(kid, "Rebirth")
check("rebirth only once", pk.Rebirths == 1)

act(kid, "Code", "nope")
check("a wrong code says no", lk.Code and lk.Code[1] == false)
act(kid, "Code", " tails ")
local paid = pk.Coins
check("a code pays", lk.Code[1] == true and paid >= 2500, paid)
act(kid, "Code", "TAILS")
check("a code works once", lk.Code[1] == false)
for _ = 1, 8 do
	act(kid, "Code", "x")
end
check("codes cannot be guessed fast", string.find(lk.Code[2], "Too many") ~= nil)

act(kid, "Train", true)
pk.Trained = 0
for _ = 1, 40 do
	if lk.Bubble then
		break
	end
	send(kid, "Rep", true)
	World.run(0.5)
end
check("a bubble comes while training", lk.Bubble ~= nil and Bubbles.Kinds[lk.Bubble[2]] ~= nil)
local reps = pk.Trained
act(kid, "Pop", lk.Bubble[1] + 7)
check("a made up bubble does nothing", lk.Popped == nil)
act(kid, "Pop", lk.Bubble[1])
check("a bubble pops", lk.Popped ~= nil)
act(kid, "Pop", lk.Bubble[1])
check("a bubble pops once", lk.n.Popped == 1)
World.run(0.6)
reps = pk.Trained
send(kid, "Rep", true)
World.run(0.2)
local gain = Config.Train.Gain[pk.Bar] * Rebirth.train(1) * Bubbles.Kinds[lk.Popped[1]].Times
check("the bubble multiplies the grip", math.abs(pk.Trained - reps - gain) < 0.01, pk.Trained - reps)
World.run(Bubbles.Last)
reps = pk.Trained
send(kid, "Rep", true)
World.run(0.2)
check("the bubble ends", math.abs(pk.Trained - reps - Config.Train.Gain[pk.Bar] * Rebirth.train(1)) < 0.01, pk.Trained - reps)
act(kid, "Train", false)

Engine.Joined[41] = { ReferredByPlayerId = 31 }
local guest, lg, pg = Suite.arrive(41, "Guest")
check("an invited player gets a gift", pg.Host == 31 and pg.Coins >= Rules.Welcome.Coins, pg.Coins)
check("the host waits for a ride", pk.Invites == 0)
act(guest, "Start", 1)
state(guest, row(60))
World.run(1)
send(guest, "End", 60, 0, "Fall")
World.run(95)
check("the host is thanked", pk.Invites == 1 and pg.Thanked == true, pk.Invites)
act(guest, "Home")
act(guest, "Start", 1)
World.run(1)
send(guest, "End", 60, 0, "Fall")
World.run(95)
check("the host is thanked once", pk.Invites == 1)
check("the season animal is on", Season.now(1798000000) == "Reindeer" and Season.now(1900000000) == nil)


local cs = World.client(kid)
World.run(0.5)
local Crate, Shop = World.module(cs, "Crate"), World.module(cs, "Store")
local function sifted(max, name, variant, size, odds)
	Shop.Profile.Max, Shop.Profile.Crates = max, 400
	return #Crate.sift({ { Pet = { Id = 1, Name = name, Variant = variant, Size = size, Odds = odds }, New = true } })
end
check("a beginner sees every animal", sifted(500, "Chicken", 1, 1, 5) == 1)
check("one zone ahead still sees them", sifted(Suite.shared("Grip").need(Suite.shared("Worlds").List[2].From) * 1.05, "Chicken", 1, 1, 5) == 1)
check("600K skips a chicken", sifted(600000, "Chicken", 1, 1, 5) == 0)
check("600K skips a golden savanna animal", sifted(600000, "Lion", 2, 1, 2000) == 0)
check("600K still sees a rainbow chicken", sifted(600000, "Chicken", 4, 1, 3000) == 1)
check("600K still sees a very rare one", sifted(600000, "Chicken", 1, 1, 200000) == 1)
check("600K sees a dino", sifted(600000, "TRex", 1, 1, 900) == 1)
local Might = Suite.shared("Grip")
check("a strong player heals in full", Might.might(6000, 1000) == 1 and Might.might(1500, 1000) < 0.5 and Might.might(500, 1000) < 0.12, Might.might(1500, 1000))

local List = Suite.shared("Worlds").List
for index, world in List do
	local need = Might.need(world.From)
	check("enough grip drains as before in " .. world.Name, Might.strain(need, world.From + 5) == 1 and Might.strain(need * 9, world.From + 5) == 1)
	check("too little grip drains faster in " .. world.Name, if index < 3 then Might.strain(need / 2, world.From + 5) == 1 else Might.strain(need / 2, world.From + 5) > 2.5 and Might.strain(0, world.From + 5) == 4)
end

Suite.finish()
