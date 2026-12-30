local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local Engine = require("./engine")
local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check, act = Suite.check, Suite.act
local Rules, Wild, Money = Suite.shared("Jar"), Suite.shared("Stampede"), World.server("Money")
local a, la, pa = Suite.arrive(11, "Ada")
local b, lb, pb = Suite.arrive(12, "Bob")
World.run(12)
local space = Suite.Game:GetService("Workspace")
local serial = 50
local function now()
	return space:GetServerTimeNow()
end
local function call(kinds, span)
	local line = "0,0,9999999999,0,1"
	serial += 1
	for _, kind in kinds do
		line ..= string.format("|%d,0,%.2f,%d,0", kind, now() + span, math.floor(now()) + serial)
	end
	space:SetAttribute("EventCalls", line)
end
local function put(player, at)
	player.Character.HumanoidRootPart.CFrame = CFrame.new(at)
end
pa.Pets = { { Id = 1, Name = "Dragon", Variant = 1, Size = 1, Odds = 2 } }
pb.Pets = { { Id = 1, Name = "Pig", Variant = 1, Size = 1, Odds = 2 } }
pa.Coins, pb.Coins = 1e9, 1e5
act(a, "JarGive", "1", 3)
check("no jar, no donation", pa.JarPending == nil or next(pa.JarPending) == nil)
call({ 9 }, 200)
World.run(3)
local id = space:GetAttribute("JarId")
check("the jar opens for the event", id ~= nil and space:GetAttribute("JarGoal") == Rules.goal(2), space:GetAttribute("JarGoal"))
put(a, Vector3.new(80, 3, 160))
act(a, "JarGive", id, 3)
check("nobody donates from far away", space:GetAttribute("JarTotal") == 0)
put(a, Vector3.new(7, 3, 72))
for _, bad in { 0 / 0, 1 / 0, -1, 0, 5, 1.5, "2", {}, true } do
	act(a, "JarGive", id, bad)
	act(a, "JarGive", bad, 2)
end
World.run(3)
check("broken donations do nothing", space:GetAttribute("JarTotal") == 0, space:GetAttribute("JarTotal"))
local cost = Rules.cost(Money.rate(a), 10)
local before = pa.Coins
for _ = 1, 10 do
	Suite.send(a, "JarGive", id, 4)
end
World.run(0.2)
check("spam gives one donation", space:GetAttribute("JarTotal") == 10 and before - pa.Coins > cost * 0.99, space:GetAttribute("JarTotal"))
check("the player is held for the throw", a:GetAttribute("JarThrow") == true)
World.run(3)
check("and is free again", a:GetAttribute("JarThrow") == nil and not a.Character.HumanoidRootPart.Anchored)
act(a, "JarGive", id, 4)
World.run(3)
check("one player gives fifteen minutes at most", space:GetAttribute("JarTotal") == 10)
act(a, "JarGive", id, 3)
World.run(3)
put(b, Vector3.new(-7, 3, 72))
local poor, rich = pb.Coins, pa.Coins
act(b, "JarGive", id, 1)
World.run(5)
local gainB, gainA = pb.Coins - poor, pa.Coins - rich
check("a small player never gets the coins of a rich one", gainB > 0 and gainB < Rules.cost(Money.rate(b), 1) * 12, gainB)
check("the rich player gets the donation back and more", gainA > Rules.cost(Money.rate(a), 15) and gainA < Rules.cost(Money.rate(a), 15) * 2.2, gainA / Rules.cost(Money.rate(a), 1))
check("a full jar gives luck", (space:GetAttribute("LuckTimes") or 0) == 2)
check("nothing stays pending", next(pa.JarPending) == nil and next(pb.JarPending) == nil)
local paid = pa.Coins
World.run(30)
check("the jar pays once and does not open again", pa.Coins - paid < Rules.cost(Money.rate(a), 1) and space:GetAttribute("JarId") == nil, pa.Coins - paid)
local held = pa.Pets
pa.Pets = {}
World.run(1)
Money.settle(a)
pa.JarPending = { old = { Debit = 5000, Deadline = 1, Own = true } }
paid = pa.Coins
World.run(20)
check("an unfinished donation comes back once", next(pa.JarPending) == nil and math.abs(pa.Coins - paid - 5000) < 200, pa.Coins - paid)
pa.Pets = held

call({ 8, 1, 6 }, 100)
World.run(2)
local folder = space:FindFirstChild("PetEscape")
check("pets escape", folder ~= nil and #folder:GetChildren() == 12)
check("three events at once", #Wild.live(now()) == 3)
local pet = folder:GetChildren()[1]
local prompt = pet.PetEscapeThrow
local function fire(name, player)
	Engine.signal(prompt, name):Fire(player)
end
put(b, pet.CFrame.Position + Vector3.new(60, 1.7, 0))
before = pb.Coins
fire("Triggered", b)
World.run(4)
check("no throw without holding", b:GetAttribute("PetThrow") == nil)
put(b, pet.CFrame.Position + Vector3.new(3, 1.7, 0))
fire("PromptButtonHoldBegan", b)
World.run(0.3)
fire("Triggered", b)
World.run(2)
check("a rushed throw is refused", b:GetAttribute("PetThrow") == nil)
put(b, pet.CFrame.Position + Vector3.new(3, 1.7, 0))
World.run(0.2)
put(b, pet.CFrame.Position + Vector3.new(3, 1.7, 0))
fire("PromptButtonHoldBegan", b)
World.run(1.2)
fire("Triggered", b)
World.run(0.4)
check("a real throw works", b:GetAttribute("PetThrow") == true, tostring(b:GetAttribute("PetThrow")))
World.run(6)
check("it pays a little", pb.Coins - before >= 40 and pb.Coins - before < 5000, pb.Coins - before)
check("the thrower walks again", b:GetAttribute("PetThrow") == nil and not b.Character.HumanoidRootPart.Anchored)
space:SetAttribute("EventCalls", "0,0,9999999999,0,1")
World.run(1)
check("the pets leave with the event", space:FindFirstChild("PetEscape") == nil)

local luck = la.Offer[1][1].Luck
check("a quiet calendar has no bonus", luck.Wild == nil and luck.Stampede == false)
pa.Runs, pb.Runs = 20, 20
call({ 2, 6, 7, 4 }, 100)
World.run(3)
luck = la.Offer[1][1].Luck
check("the offer carries every event", Wild.has(luck.Wild, 2) and Wild.has(luck.Wild, 6) and Wild.has(luck.Wild, 7) and not Wild.has(luck.Wild, 1) and luck.Meteor ~= nil, luck.Wild)

local Calls = World.server("Calls")
local topic = Engine.Topics.calls1
local function hear(data)
	World.within(World.serverContext, function()
		topic[1]({ Data = data })
	end)
	World.run(1.2)
end
space:SetAttribute("EventCalls", nil)
World.run(2)
local good = string.format('{"V":%d,"L":"5,%d,%d,%d,0"}', math.floor(now() * 10) + 50, math.floor(now()), math.floor(now()) + 60, math.floor(now()))
hear(good)
check("another server can start an event here", Wild.find(now(), 5) ~= nil and Wild.find(now(), 5).Called)
for _, bad in { "", "x", "{}", '{"V":"9","L":3}', '{"V":99999999999999,"L":"99,1,2,3,0"}', string.rep("9", 2000) } do
	hear(bad)
end
check("broken messages are ignored", World.problems() == 0)
World.within(World.serverContext, function()
	Calls.normal(true)
end)
World.run(1.5)
check("back to normal everywhere", not (Wild.find(now(), 5) and Wild.find(now(), 5).Called))
Suite.finish()
