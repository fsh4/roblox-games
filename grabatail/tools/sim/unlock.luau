local process = require("@lune/process")
local World = require("./world")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(2)
local ctx = World.client(p)
local Data, Runs = World.server("Data"), World.server("Runs")
local profile, bad = Data.get(p), 0
local function check(name, ok, more)
	print(if ok then "ok  " else "FAIL", name, more or "")
	bad += if ok then 0 else 1
end
local function send(...)
	local args = table.pack(...)
	World.within(ctx, function()
		World.module(ctx, "Net").send(table.unpack(args))
	end)
	World.run(0.6)
end
local function shown()
	local wear, count = p.Character:FindFirstChild("Wear"), 0
	for _, part in if wear then wear:GetChildren() else {} do
		count += if part.Name:find("Glove") then 0 else 1
	end
	return count
end
local function open(name)
	World.within(ctx, function()
		World.module(ctx, "UI." .. name).open()
	end)
	World.run(0.9)
	World.snapshot(string.lower(name) .. tostring(profile.Rebirths), p)
	World.within(ctx, function()
		World.module(ctx, "UI.Modal").shut()
	end)
	World.run(0.4)
end
profile.Runs = 20
local bare = Runs.max(p)
for _, name in { "Pig", "Cow", "Duck", "Lion" } do
	Runs.own(p, name, 1)
end
World.run(0.5)
check("nothing on a new player's back", p:GetAttribute("Worn") == "" and shown() == 0, p:GetAttribute("Worn"))
local low = Runs.max(p)
check("the index still gives power", low > bare)
local kept = table.concat(profile.Worn, ",")
send("Wear", "Lion:1")
send("WearBest")
check("the lock holds against sent messages", table.concat(profile.Worn, ",") == kept and p:GetAttribute("Worn") == "")
open("Index")
profile.Coins, profile.Best = 1e7, 9000
World.server("Pens").changed(p)
World.run(0.5)
open("Rebirth")
profile.Trained = 0
low = Runs.max(p)
send("Rebirth")
check("one rebirth opens it", profile.Rebirths == 1, profile.Rebirths)
World.run(5)
check("the best tails go on by themselves", #profile.Worn >= 1 and p:GetAttribute("Worn") == table.concat(profile.Worn, ","), p:GetAttribute("Worn"))
check("only one tail is drawn", shown() == 1, shown())
check("and it gives power", Runs.max(p) > low)
local mine = World.module(ctx, "Store").Profile
check("the screen knows it", #mine.Worn == #profile.Worn and mine.Max == Runs.max(p))
open("Index")
local part
for _, item in p.Character.Wear:GetChildren() do
	part = if item.Name:find("Glove") then part else item
end
local joint = part:FindFirstChildOfClass("Weld")
local worst, last = 0, nil
for step = 1, 240 do
	p.Character.HumanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, if step // 30 % 2 == 0 then 21 else 0)
	World.run(1 / 60, 60)
	local look = joint.C0.LookVector
	worst = math.max(worst, if last then math.deg(math.acos(math.clamp(look:Dot(last), -1, 1))) else 0)
	last = look
end
check("the tail never jumps when you start or stop", worst < 4, string.format("%.1f degrees a frame", worst))
profile.Rebirths, profile.Open = 0, true
Runs.wear(p, profile)
check("a player from before keeps the tails", p:GetAttribute("Worn") ~= "")
print("failed", bad, "problems", World.problems())
World.write(if phone then "build/munlock.json" else "build/unlock.json")
