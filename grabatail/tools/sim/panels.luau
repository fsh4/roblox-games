local process = require("@lune/process")
local World = require("./world")
local roblox = require("@lune/roblox")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(0.6)
local Data = World.server("Data")
local profile = Data.get(p1)
profile.Coins = 48250
profile.Gloves.Garden, profile.Gloves.Cowboy = true, true
profile.Glove = "Cowboy"
profile.Runs = 4
profile.Tails.Pig, profile.Tails.Cow, profile.Tails.Chicken, profile.Tails.Zebra = 3, 1, 9, 5
profile.Best = 3120
profile.Slots = 7
for index, row in { { "Zebra", 1, 2 }, { "Pig", 2, 1 }, { "Cow", 1, 3 }, { "Lion", 1, 1 }, { "Chicken", 4, 1 }, { "Giraffe", 1, 1 }, { "Sheep", 1, 2 }, { "Goat", 1, 1, true }, { "Duck", 3, 1, true } } do
	table.insert(profile.Pets, { Id = 100 + index, Name = row[1], Variant = row[2], Size = row[3], Odds = 12 * index ^ 3, Barn = row[4] })
end
profile.NextId = 200
World.server("Pens").changed(p1)
local c1 = World.client(p1)
World.run(1.5)
local function shot(name, wait)
	World.run(wait or 0.7)
	World.snapshot(name, p1)
end
local function open(module, ...)
	local args = { ... }
	local item = World.module(c1, "UI." .. module)
	World.within(c1, function()
		item.open(table.unpack(args))
	end)
end
shot("lobby", 1)
open("Shop", "Gloves")
shot("shop")
open("Shop", "Passes")
shot("passes")
open("Shop", "Coins")
shot("coins")
open("Index")
shot("index")
open("Pets")
shot("pets")
open("Gift")
shot("gift")
open("Settings")
shot("settings")
open("Odds")
shot("odds")
World.within(c1, function()
	World.module(c1, "UI.Odds").flip()
end)
shot("odds2")
World.within(c1, function()
	World.module(c1, "UI.Odds").turn()
end)
shot("odds3")
profile = World.module(c1, "Store").Profile
profile.Gated = true
open("Shop", "Passes")
shot("locked")
profile.Gated = nil
World.within(c1, function()
	World.module(c1, "UI.Modal").shut()
	World.module(c1, "UI.Chance").ask("Lion", 2, function() end)
end)
shot("second")
World.within(c1, function()
	World.module(c1, "UI.Modal").shut()
end)
World.within(c1, function()
	World.module(c1, "UI.Toast").say("Not enough coins", true)
	World.module(c1, "UI.Toast").news("Derick", { Id = 1, Name = "Unicorn", Variant = 4, Size = 3, Odds = 77000 })
end)
shot("toast", 0.5)
local p2, p3 = World.join(2, "Mia"), World.join(3, "BlockyBuilder99")
World.run(1.5)
Data.get(p2).Runs, Data.get(p3).Runs = 5, 5
Data.get(p2).Pets = { { Id = 900, Name = "Dragon", Variant = 4, Size = 3, Odds = 9 }, { Id = 901, Name = "Zebra", Variant = 2, Size = 1, Odds = 9 } }
profile.Best = 3500
profile.Rebirths = 0
profile.Quest.Rows[1].Have = profile.Quest.Rows[1].Goal
profile.Quest.Rows[2].Have, profile.Quest.Rows[2].Done = profile.Quest.Rows[2].Goal, true
World.server("Quests").send(p1)
World.server("Money").tell(p1, { Best = 3500 })
p1:SetAttribute("Friend2", true)
p1:SetAttribute("Friend3", true)
p1:SetAttribute("Pals", 2)
open("Friends")
shot("friends")
open("Quests")
shot("quests")
open("Rebirth")
shot("rebirth")
profile.Trained, Data.get(p2).Trained = 2000, 2000
World.run(3)
open("Trade")
shot("trade")
World.within(c1, function()
	World.module(c1, "UI.Modal").shut()
end)
shot("lobby2", 1)
local Engine = require("./engine")
local net = Engine.game:GetService("ReplicatedStorage").Net
local function tell(...)
	Engine.Context = World.serverContext
	net.Tell:FireClient(p1, ...)
end
tell("TradeAsk", 2, "Mia")
shot("tradeask")
tell("Trade", { With = 2, Name = "Mia", Mine = { 101, 104 }, Theirs = Data.get(p2).Pets, Bag = { Mutation = 2 }, Bottles = {}, Ready = false, Other = true })
shot("deal")
tell("Trade", nil, "Trade done!", true)
tell("AdminDoor", true)
World.run(0.5)
open("Admin")
tell("Admin", { Players = { { Id = 1, Name = "Farx", Coins = 48250, Trained = 320, Best = 3500, Rebirths = 0, Slots = 7, Bar = 2, Luck = 2, Pets = 7, Riding = false, Steady = true }, { Id = 2, Name = "Mia", Coins = 5, Trained = 0, Best = 0, Rebirths = 0, Slots = 6, Bar = 1, Luck = 1, Pets = 0, Riding = true, Steady = false }, { Id = 3, Name = "BlockyBuilder99", Coins = 5, Trained = 0, Best = 0, Rebirths = 0, Slots = 6, Bar = 1, Luck = 1, Pets = 0, Riding = true, Steady = false } }, Log = { "12-23 00:01 Farx: Mia: +5000 coins", "12-23 00:02 Farx: server luck x2 for 5 min" } })
shot("admin1")
for index, key in { "Luck", "Spawn", "Event", "Log" } do
	World.button(c1, "Admin.Tabs." .. key)
	shot("admin" .. index + 1)
end
local now = World.game:GetService("Workspace"):GetServerTimeNow()
World.game:GetService("Workspace"):SetAttribute("EventCalls", string.format("7,0,%.1f,9,0|2,0,%.1f,9,0|6,0,%.1f,9,0|9,0,%.1f,9,0", now + 100, now + 60, now + 80, now + 90))
World.button(c1, "Admin.Tabs.Event")
World.run(1.5)
shot("adminlive")
open("JarDonation")
World.run(0.5)
shot("jar")
World.within(c1, function()
	World.module(c1, "UI.Modal").shut()
end)
tell("Say", "Double luck for everyone tonight, bring your friends!", 1, "4Farx")
shot("say")
World.write(if phone then "build/mpanels.json" else "build/panels.json")
print("problems", World.problems())
local _ = roblox
