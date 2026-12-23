local process = require("@lune/process")
local roblox = require("@lune/roblox")
local World = require("./world")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
local shape = process.env.SHAPE
if shape then
	local s = string.split(shape, ",")
	Engine.Shape = roblox.Vector3.new(tonumber(s[1]), tonumber(s[2]), tonumber(s[3]))
end
World.boot()
World.run(0.3)
local p1, p2 = World.join(1, "Farx"), World.join(2, "Mika")
World.run(0.6)
local Data = World.server("Data")
local profile, other = Data.get(p1), Data.get(p2)
profile.Coins, profile.Runs, profile.Best, profile.Trained = 1500, 4, 3120, 420
profile.Slots = 6
other.Bar, other.Runs = 4, 9
p2:SetAttribute("Bar", 4)
for index, row in { { "Zebra", 1, 2 }, { "Pig", 2, 1 }, { "Cow", 1, 3 }, { "Lion", 1, 1 }, { "Chicken", 4, 1 }, { "Elephant", 1, 1 } } do
	table.insert(profile.Pets, { Id = 100 + index, Name = row[1], Variant = row[2], Size = row[3], Odds = 12 })
end
World.server("Pens").changed(p1)
local c1 = World.client(p1)
World.run(0.6)
local c2 = World.client(p2)
World.run(2)
local failed = 0
print("profile", World.module(c1, "Store").Profile ~= nil, World.module(c2, "Store").Profile ~= nil, p1:GetAttribute("Loaded"), "problems", World.problems())
local function check(name, ok)
	print(if ok then "ok  " else "FAIL", name)
	failed += if ok then 0 else 1
end
local Gym, Layout = World.module(c1, "Gym"), World.within(c1, function()
	return World.Engine.require(World.game:GetService("ReplicatedStorage").Shared.Pens)
end)
local index = p1:GetAttribute("Pen")
local home = Layout.at(index)
local function view(name, x, y, z, ax, ay, az)
	World.snapshot(name, p1, { cf = roblox.CFrame.lookAt(home * roblox.Vector3.new(x, y, z), home * roblox.Vector3.new(ax, ay, az)), fov = 60 })
end
local function face(name, at)
	World.snapshot(name, p1, { cf = roblox.CFrame.lookAt(at * roblox.Vector3.new(9.6, 8.6, -8.6), at * roblox.Vector3.new(0, 6.2, 0)), fov = 70 })
end
view("pen", 10, 14, -52, 0, 5, -16)
view("top", 0, 95, -10, 0, 0, -9)
World.within(c1, function()
	p1.Character:PivotTo(Layout.gym(index) * roblox.CFrame.new(0, 3, -5.5))
end)
World.run(0.6)
World.snapshot("near", p1)
local before = profile.Trained
World.within(c1, Gym.begin)
World.run(0.35)
face("up1", Layout.gym(index))
World.run(0.5)
face("up2", Layout.gym(index))
World.run(0.25)
face("up3", Layout.gym(index))
World.run(5.5)
local slow = profile.Trained - before
check("three slow reps give 6 grip, got " .. slow, slow == 6)
check("the attribute is on", p1:GetAttribute("Training") == 1)
before = profile.Trained
for _ = 1, 26 do
	World.within(c1, Gym.tap)
	World.run(0.25)
end
local quick = profile.Trained - before
check("tapping is about twice as fast, got " .. quick, quick >= 10 and quick <= 16)
World.snapshot("train", p1, { keep = true })
local Engine = require("./engine")
local tell = Engine.game:GetService("ReplicatedStorage").Net.Tell
for index, spot in { 1, 2, 3, 4, 5 } do
	Engine.in_(World.serverContext, function()
		tell:FireClient(p1, "Bubble", index, index, spot)
	end)
	World.run(0.7)
	World.snapshot("bub" .. index, p1, { keep = true })
end
World.button(c1, "Tails.Bubble.Pop")
World.run(0.12)
World.snapshot("pop1", p1, { keep = true })
Engine.in_(World.serverContext, function()
	tell:FireClient(p1, "Popped", 4)
end)
World.run(0.5)
World.within(c1, Gym.tap)
World.run(1.15)
World.snapshot("pop2", p1, { keep = true })
World.run(1)
face("face", Layout.gym(index))
World.within(c1, function()
	World.module(c1, "Net").send("Bar")
end)
World.run(0.6)
check("the next bar is bought", profile.Bar == 2)
print("coins", profile.Coins, "bar", profile.Bar)
face("bought", Layout.gym(index))
World.within(c2, function()
	World.module(c2, "Gym").begin()
end)
World.run(1)
face("other", Layout.gym(p2:GetAttribute("Pen")))
World.within(c1, Gym.stop)
World.run(0.5)
check("letting go frees the player", not Gym.On and p1:GetAttribute("Training") == nil and not p1.Character.HumanoidRootPart.Anchored)
World.within(c2, function()
	World.module(c2, "Gym").stop()
end)
World.run(0.5)
check("the other player is free as well", p2:GetAttribute("Training") == nil)
before = profile.Trained
World.within(c1, function()
	for _ = 1, 40 do
		World.module(c1, "Net").send("Rep", true)
	end
end)
World.run(0.5)
check("reps without a bar count for nothing", profile.Trained == before)
World.write(if phone then "build/mgym.json" else "build/gym.json")
print("problems", World.problems(), "failed", failed)
