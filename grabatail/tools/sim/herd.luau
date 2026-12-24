local process = require("@lune/process")
local roblox = require("@lune/roblox")
local World = require("./world")
local CFrame = roblox.CFrame
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.6)
local Data, Pens = World.server("Data"), World.server("Pens")
local profile = Data.get(p)
profile.Runs, profile.Trained, profile.Slots, profile.Coins = 6, 9000, 10, 41000
local names = { "Chicken", "Pig", "Cow", "Zebra", "Lion", "Giraffe", "Duck", "Goat", "Gorilla", "Sheep", "Elephant", "Tiger" }
for index = 1, 34 do
	table.insert(profile.Pets, { Id = index, Name = names[index % #names + 1], Variant = if index % 9 == 0 then 3 elseif index % 5 == 0 then 2 else 1, Size = if index % 7 == 0 then 2 else 1, Odds = 9 * index, Barn = if index > 10 then true else nil })
end
table.insert(profile.Pets, { Id = 35, Name = "Elephant", Variant = 7, Size = 3, Odds = 9e6, Barn = true })
profile.NextId = 200
Pens.changed(p)
local c = World.client(p)
World.run(1.5)
local function shot(name, wait, options)
	World.run(wait or 0.7)
	World.snapshot(name, p, options)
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
		print("missing", name)
	end
end
local Panel = World.module(c, "UI.Pets")
local function act(name)
	World.within(c, function()
		Panel[name]()
	end)
	World.run(0.3)
end
act("open")
shot("mine")
press("Move")
shot("moved")
World.within(c, function()
	World.module(c, "UI.Modal").shut()
end)
act("sell")
shot("sell")
press("Weak")
shot("weak")
local had, coins = #profile.Pets, profile.Coins
press("Sell")
print("sold", had - #profile.Pets, profile.Coins - coins)
press("Pet35")
press("Pet9")
press("Sell")
shot("sure")
had = #profile.Pets
press("Sell")
print("dear", had - #profile.Pets)
World.within(c, function()
	World.module(c, "UI.Modal").shut()
end)
local Layout = World.within(World.serverContext, function()
	return World.Engine.require(World.game:GetService("ReplicatedStorage").Shared.Pens)
end)
local home = Layout.at(p:GetAttribute("Pen"))
local function look(slots, coinsNow, name)
	profile.Slots, profile.Coins = slots, coinsNow
	Pens.changed(p)
	World.run(1.2)
	p.Character.HumanoidRootPart.CFrame = home * CFrame.new(-6, 3, -16)
	World.run(0.4)
	if slots == 10 then
		World.snapshot(name, p, { cf = CFrame.lookAt((home * CFrame.new(-6, 6, -15)).Position, (home * CFrame.new(-9, 6.4, 0)).Position) })
	else
		World.snapshot(name, p, { cf = CFrame.lookAt((home * CFrame.new(-30, 26, -13)).Position, (home * CFrame.new(4, 2, 40)).Position) })
	end
end
look(10, 41000, "poor")
look(10, 9e9, "rich")
press("Raise")
print("slots", profile.Slots)
look(20, 9e14, "eight")
look(22, 9e14, "nine")
World.write("build/" .. (if phone then "m" else "") .. "herd.json")
print("problems", World.problems())
