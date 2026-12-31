local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check, act, send = Suite.check, Suite.act, Suite.send
local Rules, Money = Suite.shared("Heist"), World.server("Money")
local a, _, pa = Suite.arrive(11, "Ada")
pa.Runs, pa.Best = 20, 42000
World.run(12)
local space = Suite.Game:GetService("Workspace")
local serial = 80
local function now()
	return space:GetServerTimeNow()
end
local function call(span)
	serial += 1
	local id = math.floor(now()) + serial
	space:SetAttribute("EventCalls", string.format("0,0,9999999999,0,1|12,0,%.2f,%d,0", now() + span, id))
	World.run(2.5)
	return space:GetAttribute("HeistId")
end
local root = a.Character.HumanoidRootPart
local function put(x, z)
	root.CFrame = CFrame.new(x, 3.2, z)
end
local id = call(600)
check("the event opens", id ~= nil, id)
put(0, Rules.Nest)
World.run(0.2)
act(a, "HeistGrab", id)
check("a jump to the nest gives no egg", a:GetAttribute("HeistEgg") == nil)
local function look()
	return Rules.at(id, now() - space:GetAttribute("HeistFrom"))
end
local function walk(from, to, cheat)
	local z, spent = from, 0
	local way = if to > from then 1 else -1
	while (to - z) * way > 0 and spent < 60 do
		if cheat or look() == "Sleep" then
			z += way * 21 * 0.1
		end
		put(0, z)
		World.run(0.1)
		spent += 0.1
		if math.abs(root.CFrame.Position.Z - z) > 4 then
			return false, spent
		end
	end
	return true, spent
end
put(0, 100)
World.run(1)
local _, there = walk(100, Rules.Nest)
for _, bad in { 0 / 0, tostring(id), {}, -1, 1e9 } do
	act(a, "HeistGrab", bad)
end
check("a wrong event gives no egg", a:GetAttribute("HeistEgg") == nil)
World.run(2)
act(a, "HeistGrab", id)
check("a real walk gives an egg", a:GetAttribute("HeistEgg") == true)
local coins = pa.Coins
local rate = Money.rate(a)
local ok, back = walk(Rules.Nest, 100)
World.run(0.4)
check("the egg is home and paid once", ok and a:GetAttribute("HeistEgg") == nil and a:GetAttribute("HeistWon") == 1, a:GetAttribute("HeistWon"))
check("the first egg is coins", pa.Coins - coins >= Rules.pay(rate) and pa.Coins - coins <= Rules.pay(rate) + rate * (back + 9), pa.Coins - coins)
print("walk there", there, "back", back)
World.run(1)
check("running through its look sends you back", not walk(100, Rules.Nest, true))
check("and you stand behind the line, free", root.CFrame.Position.Z < Rules.Line and not root.Anchored)
World.run(1)
walk(100, Rules.Nest)
act(a, "HeistGrab", id)
put(0, 100)
World.run(0.4)
check("a jump home with the egg is not paid", a:GetAttribute("HeistWon") == 1, a:GetAttribute("HeistWon"))
for round = 2, 4 do
	put(0, 100)
	World.run(1)
	walk(100, Rules.Nest)
	act(a, "HeistGrab", id)
	walk(Rules.Nest, 100)
	World.run(0.5)
end
check("three eggs are the most", a:GetAttribute("HeistWon") == Rules.Most and a:GetAttribute("HeistEgg") == nil, a:GetAttribute("HeistWon"))
space:SetAttribute("EventCalls", "0,0,9999999999,0,1")
World.run(3)
check("the end clears everything", space:GetAttribute("HeistId") == nil and not a:GetAttribute("HeistEgg"))
World.leave(a)
World.run(1)
