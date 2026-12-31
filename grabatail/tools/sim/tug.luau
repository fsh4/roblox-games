local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check, act, send = Suite.check, Suite.act, Suite.send
local Rules, Money, Runs = Suite.shared("Tug"), World.server("Money"), World.server("Runs")
local a, la, pa = Suite.arrive(11, "Ada")
local b, _, pb = Suite.arrive(12, "Bob")
World.run(12)
local space = Suite.Game:GetService("Workspace")
local serial = 80
local function now()
	return space:GetServerTimeNow()
end
local function call(span)
	serial += 1
	local id = math.floor(now()) + serial
	space:SetAttribute("EventCalls", string.format("0,0,9999999999,0,1|10,0,%.2f,%d,0", now() + span, id))
	World.run(2.5)
	return space:GetAttribute("TugId")
end
local function put(player, at)
	player.Character.HumanoidRootPart.CFrame = CFrame.new(at)
end
local function fill()
	return space:GetAttribute("TugFill")
end
local function beat()
	return Rules.beat(now(), space:GetAttribute("TugStart"))
end
local function wait()
	local from = beat()
	for _ = 1, 60 do
		World.run(0.05)
		local index, gap = beat()
		if index > from and gap >= 0 and gap < 0.2 then
			return
		end
	end
end
pa.Pets = { { Id = 1, Name = "Dragon", Variant = 1, Size = 1, Odds = 2 } }
pb.Pets = {}
act(a, "TugIn", "1")
act(a, "TugPull", "1")
act(a, "TugOut")
check("no tail, no seat", a:GetAttribute("Tugging") == nil)
local id = call(400)
check("the event opens a tail", id ~= nil and space:GetAttribute("TugRound") == 1 and fill() == 0, id)
put(a, Vector3.new(-60, 3, 160))
act(a, "TugIn", id)
check("nobody joins from far away", a:GetAttribute("Tugging") == nil)
act(a, "TugPull", id)
check("nobody pulls without a seat", fill() == 0)
put(a, Vector3.new(30, 3, 74))
for _, bad in { 0 / 0, 1, -1, {}, true, "", "0", "1e9" } do
	act(a, "TugIn", bad)
end
World.run(4)
check("a wrong name of the event gives no seat", a:GetAttribute("Tugging") == nil)
a:SetAttribute("Training", 1)
act(a, "TugIn", id)
check("not while training", a:GetAttribute("Tugging") == nil)
a:SetAttribute("Training", nil)
World.run(2)
act(a, "TugIn", id)
local root = a.Character.HumanoidRootPart
check("a player nearby gets the first seat", a:GetAttribute("Tugging") == 1 and root.Anchored and (root.CFrame.Position - Rules.seat(1).Position).Magnitude < 0.1)
act(a, "Start", 1)
check("no ride with the tail in the hands", Runs.Live[a] == nil)
World.run(2)
wait()
local before = fill()
for _ = 1, 40 do
	send(a, "TugPull", id)
end
World.run(0.1)
local one = 1 / Rules.Rounds[1].Beats
check("spam pulls once", math.abs(fill() - before - one) < 1e-6, fill() - before)
for _, bad in { 0 / 0, 5, {}, "x" } do
	World.run(1.2)
	act(a, "TugPull", bad)
end
check("a wrong event moves nothing", fill() <= before + one + 1e-6, fill())
local held = fill()
World.run(4)
check("the animal pulls back when nobody pulls", fill() < held, fill())
put(b, Vector3.new(34, 3, 66))
act(b, "TugIn", id)
check("a friend gets another seat", b:GetAttribute("Tugging") == 2)
wait()
send(a, "TugPull", id)
World.run(0.05)
local alone = fill()
send(b, "TugPull", id)
World.run(0.05)
check("two players share the work", math.abs(fill() - alone - one / 2) < 0.001, fill() - alone)
act(b, "TugOut")
World.run(0.2)
check("leaving sets the player free", b:GetAttribute("Tugging") == nil and not b.Character.HumanoidRootPart.Anchored)
World.run(1)
act(b, "TugIn", id)
wait()
send(b, "TugPull", id)
World.run(0.2)
local coins, poor, rate = pa.Coins, pb.Coins, Money.rate(a)
local from, turns = os.clock(), 0
while space:GetAttribute("TugWin") == nil and turns < 40 do
	wait()
	send(a, "TugPull", id)
	World.run(0.05)
	turns += 1
end
check("good pulls bring it out", space:GetAttribute("TugWin") ~= nil, turns)
local full = pa.Coins
World.run(Rules.Reveal + 0.4)
local paid = pa.Coins - full
check("the round pays its seconds of the pen", paid >= rate * 20 and paid < rate * 20 + rate * 9, paid / rate)
check("one pull is not enough for the prize", pb.Coins == poor, pb.Coins - poor)
for _ = 1, 5 do
	send(a, "TugPull", id)
end
World.run(0.5)
check("no pulls while the animal shows itself", fill() == 1)
World.run(Rules.Show)
check("the next tail comes with the same seats", space:GetAttribute("TugRound") == 2 and a:GetAttribute("Tugging") == 1 and fill() == 0, space:GetAttribute("TugRound"))
World.run(Rules.Idle + 2)
check("who only stands there loses the seat", a:GetAttribute("Tugging") == nil and not root.Anchored)
space:SetAttribute("EventCalls", "0,0,9999999999,0,1")
World.run(3)
check("the end clears everything", space:GetAttribute("TugId") == nil and space:GetAttribute("TugWin") == nil and b:GetAttribute("Tugging") == nil)
local sum = 0
for index in Rules.Rounds do
	sum += Rules.Rounds[index].Pay
end
check("a whole event never pays more than the pen makes in it", sum <= 120, sum)
local same = true
for round = 1, 3 do
	for try = 1, 50 do
		same = same and Rules.animal(try, round) == Rules.animal(try, round)
	end
end
check("every server shows the same animal", same)
World.run(12)
id = call(400)
act(a, "TugIn", id)
World.run(1)
check("a new event has a new tail", a:GetAttribute("Tugging") == 1)
World.leave(a)
World.run(1)
check("a player who leaves gives the seat back", (function()
	put(b, Vector3.new(34, 3, 66))
	act(b, "TugIn", id)
	return b:GetAttribute("Tugging") == 1
end)(), b:GetAttribute("Tugging"))
Suite.finish()
