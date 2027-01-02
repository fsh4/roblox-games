local process = require("@lune/process")
local roblox = require("@lune/roblox")
local World = require("./world")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1366, 690 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.6)
local profile = World.server("Data").get(p)
profile.Coins, profile.Runs, profile.Best, profile.Bar, profile.Trained = 100, 12, 3120, 3, 900
profile.Runs = 60
profile.Gloves = { Bare = true, Garden = true, Oven = true }
local names = { "Chicken", "Pig", "Cow", "Zebra", "Lion", "Duck", "Goat" }
for index = 1, 16 do
	table.insert(profile.Pets, { Id = index, Name = names[index % #names + 1], Variant = 1, Size = 1, Odds = 9 * index, Barn = if index > 6 then true else nil })
end
profile.NextId = 200
World.server("Pens").changed(p)
local c = World.client(p)
World.run(4)
local failed = 0
local function check(name, ok, note)
	failed += if ok then 0 else 1
	print(if ok then "ok  " else "FAIL", name, note or "")
end
local function gui(name)
	for _, item in p.PlayerGui:GetDescendants() do
		if item.Name == name and item:IsA("TextButton") then
			return item
		end
	end
	return nil
end
local function press(name)
	local item = gui(name)
	if item then
		item.Activated:Fire()
		World.run(0.4)
	else
		check("button " .. name, false)
	end
end
local Modal = World.module(c, "UI.Modal")
local function offer()
	return p.PlayerGui.TailsTop:FindFirstChild("GloveOffer", true)
end
World.run(6)
check("no offer while poor", not offer().Visible)
profile.Coins = 31000
World.server("Money").tell(p, { Coins = 31000 })
local seen = false
World.run(14, 30, function()
	seen = offer().Visible
	return not seen
end)
check("offer comes", seen)
World.run(0.6)
World.snapshot("offer", p)
local root = p.Character.HumanoidRootPart
root.CFrame = CFrame.new(-10, 3, 150)
press("BuyGlove")
World.run(1)

check("taken to the shop", math.abs(root.CFrame.Position.X + 62) < 9 and math.abs(root.CFrame.Position.Z - 42.6) < 7, tostring(root.CFrame.Position))
check("shop is open", Modal.Current ~= nil)
check("nothing bought by itself", profile.Gloves.Cowboy == nil and profile.Coins >= 31000)
check("offer is gone", not offer().Visible)
World.run(0.8)
World.snapshot("bought", p)
World.within(c, function()
	Modal.shut()
end)
root.CFrame = CFrame.new(0, 3, 90)
local again = 0
World.run(30, 20, function()
	again += if offer().Visible then 1 else 0
end)
check("does not nag", again == 0, again)

local Pets = World.module(c, "UI.Pets")
World.within(c, function()
	Pets.sell()
end)
World.run(0.6)
local function price()
	local side = gui("Pet1").Parent.Parent:FindFirstChild("Side", true)
	local button = side and side:FindFirstChild("Sell", true)
	return button
end
local function sold(names_)
	local had = #profile.Pets
	for _, name in names_ do
		press(name)
	end
	World.snapshot("sell" .. #names_ .. had, p)
	press("Sell")
	if #profile.Pets == had then
		press("Sell")
	end
	return had - #profile.Pets
end
check("single: three taps sell one", sold({ "Pet7", "Pet8", "Pet9" }) == 1)
press("Multi")
check("multi: three taps sell three", sold({ "Pet7", "Pet8", "Pet10" }) == 3)
press("Pet11")
press("Pet12")
press("Multi")
check("multi off keeps the last one", sold({}) == 1)
World.within(c, function()
	Modal.shut()
end)
World.run(0.5)

local target = p.PlayerGui.Parent and nil
for _, item in World.game:GetService("Workspace"):GetDescendants() do
	if item.Name == "Target" and item:FindFirstChildOfClass("ClickDetector") then
		target = item
	end
end
local function leaps(at, time)
	root.CFrame = at
	World.run(0.3)
	local count, was, top, low = 0, false, -99, 99
	if process.env.TRACE then
		print("at", tostring(root.CFrame.Position), "fish", tostring(target.CFrame.Position))
	end
	World.run(time, 30, function()
		local up = target.CFrame.Position.Y > -20
		count += if up and not was then 1 else 0
		if process.env.TRACE and up ~= was then
			print(string.format("%.1f", World.Engine.Time), up, tostring(target.CFrame.Position), tostring(root.CFrame.Position))
		end
		if up then
			top, low = math.max(top, target.CFrame.Position.Y), math.min(low, target.CFrame.Position.Y)
		end
		was = up
	end)
	return count, top, low
end
local count = leaps(CFrame.new(30, 3, 90), 40)
check("no fish from far away", count == 0, count)
local top, low
count, top, low = leaps(CFrame.new(60, 3, 197), 60)
check("fish sometimes", count >= 3 and count <= 10, count .. " in 60 s, top " .. string.format("%.1f", top))
for _ = 1, 2400 do
	World.run(1 / 60, 60)
	if target.CFrame.Position.Y > 1.4 then
		break
	end
end
World.snapshot("fish", p, { cf = CFrame.lookAt(target.CFrame.Position + Vector3.new(0, 2, -6), target.CFrame.Position) })
local click = target:FindFirstChildOfClass("ClickDetector")
local coins = profile.Coins
World.within(c, function()
	click.MouseClick:Fire(p)
	click.MouseClick:Fire(p)
end)
World.run(0.2)
World.snapshot("flip", p, { cf = CFrame.lookAt(target.CFrame.Position + Vector3.new(0, 2, -6), target.CFrame.Position) })
check("click gives nothing", profile.Coins - coins < 200, profile.Coins - coins)
local voices = 0
for _, item in World.game:GetService("Workspace"):GetDescendants() do
	if item:IsA("Sound") and item.Name == "Yahoo" then
		voices += 1
	end
end
check("yahoo once", voices == 1, voices)
World.snapshot("lawn", p, { cf = CFrame.lookAt(Vector3.new(-60, 26, 128), Vector3.new(-150, 4, 30)) })
World.snapshot("lawn2", p, { cf = CFrame.lookAt(Vector3.new(60, 26, 128), Vector3.new(150, 4, 30)) })
World.write("build/" .. (if phone then "m" else "") .. "lobbyfix.json")
print("failed", failed, "problems", World.problems())
