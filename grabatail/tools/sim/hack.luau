local CFrame = require("@lune/roblox").CFrame
local Engine = require("./engine")
local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check, send, state, row, act = Suite.check, Suite.send, Suite.state, Suite.row, Suite.act
local Runs, Tell = World.server("Runs"), World.server("Tell")
local Config, Grip, Worlds, Herd = Suite.shared("Config"), Suite.shared("Grip"), Suite.shared("Worlds"), Suite.shared("Herd")
local a, la, pa = Suite.arrive(11, "Ada")
local b, lb = Suite.arrive(12, "Bob")
World.run(12)

local function tails()
	return (Grip.count(pa.Tails))
end
local function clear()
	pa.Pets, pa.Tails, pa.Worn, pa.Grabs = {}, {}, {}, 0
end

clear()
for _ = 1, 2 do
	send(a, "Start", 1, 999999999)
	World.run(1)
	send(a, "Grab", 99, 999999999999, "Scramble", 9999, true)
	World.run(1)
	send(a, "Grab", 99, 999999999999, "Land", 9999, true)
	World.run(1)
	send(a, "End", 999999999999, 999999999999, "Fall", { 99 })
	World.run(1)
	send(a, "Grab", 99, 999999999999, "Land", 9999, true)
	World.run(1)
end
check("the reported script grabs nothing", pa.Grabs <= 2 and tails() <= 3, pa.Grabs .. " " .. tails())
for _, pet in pa.Pets do
	check("only the animal at the start can come home", pet.Name == "Pig" or pa.Runs > 1, pet.Name)
end
check("the reported script earns no coins or distance", pa.Coins < 1200 and pa.Best < 150, pa.Coins .. " " .. pa.Best)

clear()
World.run(60)
for _ = 1, 60 do
	send(a, "Start", 1)
	send(a, "Grab", 5, 200, "Land", 1, true)
	World.run(0.1)
	send(a, "End", 1e6, 1e9, "Home", { 5 })
	World.run(0.4)
end
check("a start and end storm gives no animals", #pa.Pets == 0 and pa.Grabs <= 11, #pa.Pets .. " pets " .. pa.Grabs .. " grabs")

clear()
World.run(60)
act(a, "Start", 1)
local run = Runs.Live[a]
World.run(5)
local grabs = run.Grabs
for k = 1, 40 do
	send(a, "Grab", k, run.S + 20, "Land", 1, true)
	World.run(0.1)
end
check("grabs keep a human pace", run.Grabs - grabs <= 5, run.Grabs - grabs)
World.run(4)
grabs = run.Grabs
act(a, "Grab", 90, run.S + 20, "Land", 1, true)
check("an animal far down the list is refused", run.Grabs == grabs)
act(a, "Grab", run.Fair.High + 1, 5000, "Land", 1, true)
check("a place far down the road is refused", run.Grabs == grabs)
act(a, "Grab", run.Fair.High + 1, 0 / 0, "Land", 1, true)
act(a, "Grab", run.Fair.High + 1, math.huge, "Land", 1, true)
act(a, "Grab", run.Fair.High + 1, run.S, "Magic", 1, true)
check("broken values are refused", run.Grabs == grabs)
act(a, "Grab", run.Fair.High + 2, run.S + 30, "Land", 1, true)
check("a real grab still works", run.Grabs == grabs + 1)
World.run(600)
for _ = 1, 20 do
	state(a, row(1e9))
	World.run(0.06)
end
check("waiting saves up no distance", run.S < 3200, run.S)
for _ = 1, 600 do
	state(a, row(1e9))
	World.run(0.1)
end
check("a weak hand cannot reach the far zones", run.S < Worlds.List[4].From, run.S)
local need = Grip.need(run.S) / Runs.max(a)
check("the wall follows the power", need <= Config.Fair.Strength * 1.05, need)

lb.State = nil
state(a, { run.S, 1e9, -1e9, 77, 1e6, 99, 1e12, 5e5, 5e5, 9, 9, 1e9, 1e9, 3.5, -4, 1e5, 32 * 3 + 2, 400 })
World.run(0.2)
local seen = lb.State and lb.State[2]
check("other players only get clean values", seen and seen[2] == 60 and seen[3] == -40 and seen[4] == 6 and seen[5] == #Suite.shared("Animals").List and seen[6] == #Suite.shared("Animals").Variants and math.abs(seen[7] - seen[1]) <= 400 and seen[12] == 24 and seen[13] == 0 and seen[17] == 32 * 3 + 2 and seen[18] == 5)
lb.State = nil
state(a, { run.S, 0 / 0, 0, 2, 1, 1, run.S, 0, 0, 0, 0, 0 })
state(a, { run.S, math.huge, 0, 2, 1, 1, run.S, 0, 0, 0, 0, 0 })
World.run(0.2)
check("a broken packet reaches nobody", lb.State == nil)
send(a, "End", 1e9, 1e9, "Home", { 1, 2, 3 })
World.run(0.5)
check("coins stay near what the road can pay", la.Result[1].Coins < 60000, la.Result[1].Coins)
act(a, "Home")

pa.Coins = 1e15
pa.Pets = {}
World.run(5)
for _, id in { "Octopus", "Phoenix", "King", "Oven", "Cowboy", "Nope", 3, "1", "garden", "__index" } do
	act(a, "Buy", id)
	World.run(0.4)
end
local count = 0
for _ in pa.Gloves do
	count += 1
end
check("no glove can be skipped", count == 1 and pa.Glove == "Bare" and pa.Coins >= 1e15, count)
pa.Gloves.Boxing = true
act(a, "Buy", "King")
World.run(0.4)
check("an old later glove opens only the one after it", pa.Gloves.King == nil)
act(a, "Buy", "Goo")
World.run(0.4)
check("the one after it can be bought", pa.Gloves.Goo == true and pa.Glove == "Goo")
pa.Gloves, pa.Glove = { Bare = true }, "Bare"
pa.Coins = 1e6
World.run(5)
local told = la.n.Patch
for _ = 1, 200 do
	send(a, "Buy", "Garden")
	send(a, "Buy", "Oven")
	World.run(0.03)
end
check("glove spam pays once", pa.Coins == 1e6 - 500 - 6000, pa.Coins)
check("glove spam is cooled down", la.n.Patch - told < 45, la.n.Patch - told)
World.run(10)
act(a, "Buy", "Garden")
check("a normal glove change works", pa.Glove == "Garden")
local tools = Suite.shared("Stations")
pa.Bar, pa.Coins = 11, tools.Price[12] - 1
World.run(5)
send(a, "Bar", 26)
World.run(0.4)
check("a late tool is not given on credit", pa.Bar == 11, pa.Bar)
pa.Coins = tools.Price[12]
send(a, "Bar", 26)
send(a, "Bar", 26)
World.run(0.4)
check("one price buys one tool, not the asked one", pa.Bar == 12 and pa.Coins < tools.Price[12] * 0.01, pa.Bar)
pa.Bar, pa.Coins = #tools.List, 1e300
send(a, "Bar")
World.run(0.4)
check("there is nothing after the last tool", pa.Bar == #tools.List)
pa.Bar, pa.Coins = 1, 1e6
act(a, "Start", 1)
act(a, "Buy", "Oven")
check("no glove change on the road", pa.Glove == "Garden" and Runs.Live[a].Glove == "Garden")
World.run(4)
send(a, "End", 100, 0, "Fall")
World.run(0.5)
act(a, "Home")

pa.Tails, pa.Worn = { Pig = 1 }, {}
local births = pa.Rebirths
pa.Rebirths, pa.Open = 0, nil
act(a, "Wear", "Pig:1")
World.run(0.5)
act(a, "WearBest")
World.run(0.5)
check("no worn tails before the first rebirth", #pa.Worn == 0 and a:GetAttribute("Worn") ~= "Pig:1", table.concat(pa.Worn, ","))
pa.Rebirths = 1
local most = 0
for index, key in { "Pig:1", "Pig:01", "Pig:1.0", "Pig:0x1", "Pig: 1", "Pig:1e0", "Pig:1:2" } do
	act(a, "Wear", key)
	World.run(0.5)
	most = math.max(most, #pa.Worn)
end
check("one tail is worn once", most == 1, table.concat(pa.Worn, ","))
check("old doubles give nothing", Grip.worn({ Pig = 1 }, { "Pig:1", "Pig:1.0", "Pig:01" }) == Grip.power("Pig", 1))
pa.Rebirths = births

World.run(20)
act(a, "Hello")
World.run(2)
local first = la.Offer[1][1].Seed
World.run(8)
act(a, "Hello")
World.run(2)
check("saying hello again never rolls new animals", la.Offer[1][1].Seed == first)
local sent = la.n.Profile
for _ = 1, 60 do
	send(a, "Hello")
	World.run(0.03)
end
World.run(5)
pa.Seen -= 3 * 3600
local rich = pa.Coins
pa.Pets = { { Id = 1, Name = "Dragon", Variant = 1, Size = 1, Odds = 2 } }
local pay = World.server("Money").rate(a)
act(a, "Hello")
World.run(8)
act(a, "Hello")
check("hello again pays no second offline bonus", pa.Coins - rich < pay * 60, (pa.Coins - rich) / pay)
check("hello spam is cooled down", la.n.Profile - sent <= 4, la.n.Profile - sent)

local deep = { { { { 1 } } } }
local called = 0
World.within(World.serverContext, function()
	Tell.on("Probe", function()
		called += 1
	end)
end)
for _, bad in { deep, 0 / 0, math.huge, -math.huge, { 0 / 0 }, string.rep("x", 301), table.create(400, 1) } do
	act(a, "Probe", bad)
end
check("broken arguments never reach the game", called == 0, called)
act(a, "Probe", { 1, 2, "x" }, "ok", 5, nil, true)
check("normal arguments do", called == 1)

local Market = Suite.Game:GetService("MarketplaceService")
local vip
for _, item in Suite.shared("Products").Passes do
	vip = if item.Key == "Vip" then item.Id else vip
end
Engine.signal(Market, "PromptGamePassPurchaseFinished"):Fire(a, vip, true)
World.run(60)
check("a faked purchase gives no pass", a:GetAttribute("Vip") ~= true)
do
	local kept = { pa.Best, pa.Trained, pa.Rebirths, pa.Tails, pa.Worn }
	send(a, "End", 100, 0, "Fall")
	World.run(1)
	act(a, "Home")
	World.run(2)
	pa.Best, pa.Rebirths, pa.Tails, pa.Worn, pa.Pets = 90000, 9, {}, {}, {}
	pa.Trained = Grip.gate(8) - Config.Grip.Base - 5
	send(a, "Start", 8, 77)
	World.run(1)
	check("a weak hand cannot start far away", Runs.Live[a] == nil)
	pa.Trained = Grip.gate(8)
	send(a, "Start", 8, 77)
	World.run(1)
	check("a trained hand can", Runs.Live[a] ~= nil)
	local list = {}
	for index in Worlds.List do
		table.insert(list, Worlds.List[index].Show .. " " .. Grip.gate(index))
	end
	print(table.concat(list, ", "))
	send(a, "End", 100, 0, "Fall")
	World.run(1)
	act(a, "Home")
	pa.Best, pa.Trained, pa.Rebirths, pa.Tails, pa.Worn = table.unpack(kept)
end

do
	local space = Suite.Game:GetService("Workspace")
	local Rules = Suite.shared("Tug")
	local till = space:GetServerTimeNow() + 600
	space:SetAttribute("EventCalls", string.format("0,0,9999999999,0,1|10,0,%.2f,%d,0", till, math.floor(till)))
	World.run(4)
	local id = space:GetAttribute("TugId")
	local root = a.Character.HumanoidRootPart
	root.CFrame = CFrame.new(-80, 3, 170)
	act(a, "TugIn", id)
	check("no seat at the tail from across the map", a:GetAttribute("Tugging") == nil)
	for _ = 1, 30 do
		send(a, "TugPull", id)
		World.run(0.05)
	end
	check("no pull without a seat", space:GetAttribute("TugFill") == 0)
	root.CFrame = CFrame.new(33, 3, 71)
	World.run(3)
	for _, bad in { 0 / 0, math.huge, -1, 1.5, {}, true, "", "x", string.rep("9", 40) } do
		act(a, "TugIn", bad)
		World.run(0.6)
	end
	check("a made up event gives no seat", a:GetAttribute("Tugging") == nil)
	World.run(3)
	act(a, "TugIn", id)
	check("an honest player gets one", a:GetAttribute("Tugging") == 1)
	World.run(1)
	local before, from = space:GetAttribute("TugFill"), space:GetServerTimeNow()
	for _ = 1, 240 do
		send(a, "TugPull", id)
		World.run(0.02)
	end
	local beats = (space:GetServerTimeNow() - from) / Rules.Beat + 1
	check("a pull script is no faster than the beat", space:GetAttribute("TugFill") - before <= beats / Rules.Rounds[1].Beats + 0.01, space:GetAttribute("TugFill"))
	local coins = pa.Coins
	for _ = 1, 20 do
		send(a, "TugOut")
		send(a, "TugIn", id)
		World.run(0.1)
	end
	check("in and out pays nothing", pa.Coins - coins < World.server("Money").rate(a) * 5 + 1, pa.Coins - coins)
	act(a, "TugOut")
	World.run(1)
	check("and leaves nobody stuck", a:GetAttribute("Tugging") == nil and not root.Anchored)
	space:SetAttribute("EventCalls", nil)
	World.run(2)
end

do
	local space = Suite.Game:GetService("Workspace")
	local Rules = Suite.shared("Race")
	local root = a.Character.HumanoidRootPart
	local till = space:GetServerTimeNow() + 600
	space:SetAttribute("EventCalls", string.format("0,0,9999999999,0,1|12,0,%.2f,%d,0", till, math.floor(till)))
	World.run(4)
	local id = space:GetAttribute("RaceId")
	for _, bad in { 0 / 0, math.huge, {}, true, "x", string.rep("9", 40) } do
		act(a, "RaceIn", bad, 0)
		act(a, "RaceIn", id, if bad == true then "0" else bad)
		World.run(0.6)
	end
	check("a made up race or pet gives no place", a:GetAttribute("RaceIn") == nil and space:GetAttribute("RaceMany") == 0)
	World.run(3)
	act(a, "RaceIn", id, 0)
	check("an honest player gets a place", a:GetAttribute("RaceIn") == id)
	local limit = 0
	while not a:GetAttribute("Racing") and limit < 40 do
		World.run(0.2)
		limit += 0.2
	end
	local start = space:GetAttribute("RaceGo")
	local points, coins = pa.Race.Points, pa.Coins
	while space:GetServerTimeNow() < start + 2 do
		World.run(0.1)
	end
	for tick = 1, 200 do
		local step = math.floor((space:GetServerTimeNow() - start) / Rules.Step)
		send(a, "RaceTurn", id, 3, step + 100000)
		send(a, "RaceTurn", id, 99, step + 1)
		send(a, "RaceTurn", id, 1, -step)
		send(a, "RaceTurn", id, 0 / 0, 0 / 0)
		send(a, "RaceTurn", id, -1, step + 1)
		send(a, "RaceTurn", id, 10, step + 1)
		send(a, "RaceTurn", id, 2.5, step + 1)
		send(a, "RaceTurn", id, "4", {})
		World.run(0.02)
	end
	limit = 0
	while a:GetAttribute("Racing") and limit < 80 do
		World.run(0.5)
		limit += 0.5
	end
	check("wrong turns win nothing", pa.Race.Points == points, pa.Race.Points)
	check("and the player is free again", not root.Anchored and a:GetAttribute("Racing") == nil, limit)
	till = space:GetServerTimeNow() + 600
	space:SetAttribute("EventCalls", string.format("0,0,9999999999,0,1|13,0,%.2f,%d,0", till, math.floor(till)))
	World.run(4)
	local heist = space:GetAttribute("HeistId")
	coins = pa.Coins
	root.CFrame = CFrame.new(0, 3, 172)
	for _ = 1, 40 do
		send(a, "HeistGrab", heist)
		root.CFrame = CFrame.new(0, 3, if _ % 2 == 0 then 172 else 100)
		World.run(0.1)
	end
	check("jumping to the nest and back brings no egg", (a:GetAttribute("HeistWon") or 0) == 0 and pa.Coins - coins < World.server("Money").rate(a) * 12 + 1, a:GetAttribute("HeistWon"))
	space:SetAttribute("EventCalls", nil)
	World.run(2)
end

do
	local space = Suite.Game:GetService("Workspace")
	local Rules = Suite.shared("Conga")
	local kept = { pa.Best, pa.Trained }
	pa.Best, pa.Trained = 9000, 90000
	local function ride(on, how, step, wait, count)
		local till = space:GetServerTimeNow() + 900
		space:SetAttribute("EventCalls", string.format("0,0,9999999999,0,1%s", if on then string.format("|11,0,%.2f,%d,0", till, math.floor(till)) else ""))
		World.run(8)
		send(a, "Start", 1, 0)
		World.run(1.7)
		local live = Runs.Live[a]
		assert(live, "no ride")
		local first = nil
		for index = 0, count - 1 do
			local size = live.Held.Size
			local fair = live.Fair
			send(a, "Grab", if step == 0 then 1 else fair.High + step, live.S + 12, how, size, true)
			World.run(wait)
			if live.Danced and not first then
				first = index + 1
			end
		end
		local got = { live.Line, live.Danced, first, live.Fair.High }
		send(a, "End", live.S, 0, "Fall")
		World.run(1)
		act(a, "Home")
		World.run(2)
		return table.unpack(got)
	end
	local line, danced = ride(false, "Land", 1, 1.7, 12)
	check("no conga pet without the event", line == 0 and not danced, line)
	line, danced = ride(true, "Land", 0, 1.7, 12)
	check("the same animal over and over is one step", line <= 1 and not danced, line)
	line, danced = ride(true, "Scramble", 1, 1.7, 12)
	check("scrambles never build a line", line == 0 and not danced, line)
	line, danced = ride(true, "Land", 1, 0.02, 60)
	check("a leap script is held to a hand's pace", line < Rules.Need and not danced, line)
	local seen
	line, danced, seen = ride(true, "Land", 1, 1.7, 14)
	check("eight real leaps give the pet", danced and seen >= Rules.Need, seen)
	pa.Best, pa.Trained = kept[1], kept[2]
	space:SetAttribute("EventCalls", nil)
	World.run(2)
end

Suite.finish()
