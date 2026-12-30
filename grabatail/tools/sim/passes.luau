local World = require("./world")
local Suite = require("./suite")
local Engine = World.Engine
Suite.boot()
local check, act, send, state, row = Suite.check, Suite.act, Suite.send, Suite.state, Suite.row
local Products, Config, Cart = Suite.shared("Products"), Suite.shared("Config"), Suite.shared("Cart")
local ids = {}
for index, item in Products.Passes do
	if item.Id == 0 then
		item.Id = 900 + index
	end
	ids[item.Key] = item.Id
end
Engine.Owned[1] = {}
Engine.Owned[2] = { [ids.Vip] = true, [ids.Trailer] = true, [ids.Auto] = true, [ids.Night] = true, [ids.Coins] = true }
Engine.Flaky = 5
local a, la, pa = Suite.arrive(1, "Poor")
local b, lb, pb = Suite.arrive(2, "Rich")
World.run(4)
check("no pass, no perk", not a:GetAttribute("Vip") and la.Profile[1].Passes.Vip == false)
for _, key in { "Vip", "Trailer", "Auto", "Night", "Coins" } do
	check(key .. " is found after failed checks", b:GetAttribute(key) == true)
end
check("nobody gets a pass they lack", not b:GetAttribute("Luck") and not b:GetAttribute("Grip"))
local Money, Pens, Spares, Data = World.server("Money"), World.server("Pens"), World.server("Spares"), World.server("Data")
for _, p in { pa, pb } do
	p.Pets = { { Id = 1, Name = "Pig", Variant = 1, Size = 1, Odds = 2 } }
end
check("VIP and 2x coins stack to 2.4", math.abs(Money.rate(b) / Money.rate(a) - 2.4) < 1e-6, Money.rate(b) / Money.rate(a))
pa.Seen -= 24 * 3600
pb.Seen -= 24 * 3600
local x, y = Pens.away(a, 1e30) / Money.rate(a), Pens.away(b, 1e30) / Money.rate(b)
local rest = Suite.shared("Config").Pen
check("away pays under 10 minutes, night shift twice the pay for 12 hours", math.abs(x - rest.Away * rest.AwayRate) < 2 and math.abs(y - rest.Night * rest.NightRate) < 2 and math.abs(rest.Away * rest.AwayRate - 576) < 1e-6 and math.abs(rest.NightRate - 2 * rest.AwayRate) < 1e-9 and rest.Night == 12 * 3600, x .. " " .. y)
pa.Best, pa.Seen = 9000, pa.Seen - 24 * 3600
local weak = Pens.away(a, 5) / Money.rate(a)
check("a weak hand earns about a third while away", math.abs(weak - rest.Away * rest.AwayRate * rest.AwayLeast) < 2, weak)
pa.Best = 0
local calm = Money.asleep(a)
World.within(World.serverContext, function()
	World.server("Perks").give(a, "Coins", 10)
end)
check("a coin boost does not run while away", Money.asleep(a) == calm and Money.rate(a) > calm)
pa.Spare, pb.Spare = 0, 0
pa.SpareAt -= 25 * 3600
pb.SpareAt -= 25 * 3600
check("VIP gets a free jump each day", Spares.read(a, pa).Count == 0 and Spares.read(b, pb).Count == 1)
pa.Gift.Day, pb.Gift.Day, pa.Best, pb.Best = 0, 0, 0, 0
pa.Pets, pb.Pets = {}, {}
pa.Runs, pb.Runs = 5, 5
act(a, "Gift")
act(b, "Gift")
check("VIP daily gift is double", lb.Patch_Won == la.Patch_Won * 2, tostring(la.Patch_Won) .. " " .. tostring(lb.Patch_Won))
check("trailer room", Cart.room() == 2 and Cart.room(true) == 3)
local function ride(player, log)
	act(player, "Start", 1)
	World.run(9)
	local run = World.server("Runs").Live[player]
	run.At -= 900
	for _ = 1, 3 do
		state(player, row(500))
		World.run(0.4)
	end
	run.Log[1] = { K = 1, Name = "Cow", Variant = 1, World = 1, At = run.At - 60, Till = run.At - 20 }
	run.Log[2] = { K = 2, Name = "Horse", Variant = 1, World = 1, At = run.At - 60, Till = run.At - 20 }
	run.Log[0].At = run.At - 80
	send(player, "End", 500, 0, "Home", { 0, 1, 1, 2, 1 })
	World.run(0.5)
	local list = log.Result[1].List
	local crates = 0
	for _, item in list do
		crates += if item.Count then 1 else 0
	end
	return crates, #list
end
local crates, all = ride(a, la)
check("two animals without the pass", crates == 2 and all == 2, crates .. " " .. all)
crates, all = ride(b, lb)
check("three with the pass", crates == 3 and all == 3, crates .. " " .. all)
act(a, "Home")
act(b, "Home")
local Market = World.game:GetService("MarketplaceService")
World.within(World.serverContext, function()
	Engine.signal(Market, "PromptGamePassPurchaseFinished"):Fire(a, ids.Vip, false)
end)
World.run(0.3)
check("a closed prompt gives nothing", not a:GetAttribute("Vip"))
World.within(World.serverContext, function()
	Engine.Owned[a.UserId] = Engine.Owned[a.UserId] or {}
	Engine.Owned[a.UserId][ids.Vip] = true
	Engine.signal(Market, "PromptGamePassPurchaseFinished"):Fire(a, ids.Vip, true)
end)
World.run(0.3)
check("buying works at once", a:GetAttribute("Vip") == true and la.Patch_Passes.Vip == true and la.Toast ~= nil)
local ctx = World.client(b)
World.run(12)
local Gym = World.module(ctx, "Gym")
local trained = pb.Trained
World.within(ctx, Gym.begin)
World.run(20)
local reps = (pb.Trained - trained) / Config.Train.Gain[pb.Bar]
check("auto train runs at full speed", reps >= 26 and reps < 90, reps)
World.within(ctx, Gym.stop)
World.run(1)
World.within(ctx, function()
	World.module(ctx, "Run").begin(1)
end)
World.run(4)
local held = b:FindFirstChildOfClass("PlayerGui"):FindFirstChild("Slot1", true).Parent
local seen, edge = 0, {}
for index = 1, 3 do
	local slot = held["Slot" .. index]
	if slot.Visible then
		seen += 1
		table.insert(edge, slot.Position.X.Offset)
	end
end
check("three trailer slots with the pass", seen == 3 and edge[3] == -4 and edge[1] == -228, table.concat(edge, " "))
check("the first two are open", held.Slot2:FindFirstChildWhichIsA("ImageLabel").ImageTransparency ~= nil)
Suite.finish()
