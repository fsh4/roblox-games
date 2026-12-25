local process = require("@lune/process")
local World = require("./world")
local roblox = require("@lune/roblox")
local Engine = World.Engine
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else nil, phone)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(2.5)
local c1 = World.client(p1)
local Guide, Store, Gym = World.module(c1, "Guide"), World.module(c1, "Store"), World.module(c1, "Gym")
local Pointer, Modal, Pen = World.module(c1, "UI.Pointer"), World.module(c1, "UI.Modal"), World.module(c1, "Pen")
local Data = World.server("Data")
local bad = 0
local function check(name, ok, more)
	print(if ok then "ok  " else "FAIL", name, Guide.Step, Pointer.on(), more or "")
	bad += if ok then 0 else 1
end
local function walk(at, time)
	Engine.data(p1.Character:FindFirstChildOfClass("Humanoid")).goal = roblox.Vector3.new(at.X, 3, at.Z)
	World.run(time)
end
local function shot(name)
	World.snapshot(name, p1, { settle = Modal.Current == nil and not Gym.On })
end
local function give(values)
	local profile = Data.get(p1)
	for key, value in values do
		profile[key] = value
	end
	Store.patch(values)
end
local pets = {}
for index = 1, 5 do
	pets[index] = { Id = index, Name = ({ "Pig", "Cow", "Horse", "Pig", "Chicken" })[index], Variant = 1, Size = 1, Odds = 8 }
end
walk({ X = 0, Z = 70 }, 1.2)
check("walk to the animal", Guide.Step == "Grab" and Pointer.on() == "")
walk({ X = 0, Z = 36 }, 2.4)
check("the hand is on Grab", Pointer.on() == "GrabAskButton", World.module(c1, "UI.Menu").asks())
shot("grab")
Data.get(p1).Egg.First = true
local seen = table.clone(Store.Profile.Egg)
seen.First = true
Store.patch({ Egg = seen })
walk({ X = 0, Z = 70 }, 2)
local mine = Pen.mine()
local Layout
World.within(c1, function()
	Layout = Engine.require(World.game:GetService("ReplicatedStorage").Shared.Pens)
end)
local home, gym, sign = Layout.at(mine).Position, Layout.gym(mine), Layout.sign(mine)
p1.Character:PivotTo(roblox.CFrame.new(home + roblox.Vector3.new(0, 3, 0)))
give({ Runs = 1, Income = 3, Pets = { pets[1] }, Coins = 80 })
World.run(1.5)
check("nothing points at the coins", Pointer.on() == nil or Pointer.on() == "")
shot("coins")
World.run(6.5)
check("then ride again", Guide.Step == "Ride")
World.run(0.2)
shot("again")
give({ Runs = 2 })
World.run(1.5)
check("training is next", Guide.Step == "Train")
shot("train")
walk(gym * roblox.Vector3.new(0, 0, -6), 2.5)
check("the hand is on Train", Pointer.on() == "TrainAskButton", World.module(c1, "UI.Menu").asks())
shot("gym")
World.within(c1, Gym.begin)
World.run(1.4)
check("the hand is on Pull", Gym.On and Pointer.on() == "TrainAskButton")
shot("pull")
for _ = 1, 40 do
	World.within(c1, Gym.tap)
	World.run(0.25)
	if Gym.Reps >= 5 then
		break
	end
end
World.run(0.4)
shot("strong")
World.run(1)
check("training is learned", Data.get(p1).Learn.Train == true, Gym.Reps)
World.within(c1, Gym.stop)
World.run(3)
check("nothing else yet", Guide.Step == "" or Guide.Step == "Ride", Guide.Step)
give({ Coins = 640 })
World.run(0.8)
check("gloves", Guide.Step == "Glove", Pointer.on())
shot("shop")
World.within(c1, function()
	World.module(c1, "UI.Shop").open("Gloves")
end)
World.run(0.8)
check("the hand is on the glove", Pointer.on() == "PanelButton")
shot("glove")
World.within(c1, function()
	World.module(c1, "Net").send("Buy", "Garden")
end)
World.run(1.6)
check("then on the close button", Pointer.on() == "PanelClose", tostring(Data.get(p1).Learn.Glove))
shot("close")
World.within(c1, function()
	Modal.shut()
end)
World.run(0.6)
give({ Coins = 1600, Pets = pets, Runs = 4 })
World.run(1.6)
check("pen", Guide.Step == "Pen")
walk(sign + roblox.Vector3.new(0, 0, 0), 3)
walk(sign + (home - sign).Unit * 9, 2)
shot("pen")
check("the hand is on the sign", Guide.Step == "Pen" and Pointer.on() == "PenWorld", tostring(Pen.sign()))
World.within(c1, Pen.Raise)
World.run(1)
check("pen is learned", Data.get(p1).Learn.Pen == true, Data.get(p1).Slots)
local function lesson(key, values, panel, open, word)
	give(values)
	for _ = 1, 14 do
		World.run(0.5)
		if Guide.Step == key then
			break
		end
	end
	check(key .. " is next", Guide.Step == key)
	shot(string.lower(key))
	World.within(c1, open)
	World.run(0.9)
	check(key .. " panel shows the button", Modal.Current ~= nil and Pointer.on() == word)
	shot(string.lower(key) .. "2")
	World.within(c1, Modal.shut)
	World.run(0.4)
end
lesson("Album", { Tails = { Pig = 7, Cow = 7, Horse = 7, Chicken = 7 }, Coins = 0 }, "Index", function()
	World.module(c1, "UI.Index").open()
end, "PanelClaim")
World.within(c1, function()
	World.module(c1, "Net").send("Album", "All")
end)
World.run(3)
check("index is learned", Data.get(p1).Learn.Album == true)
local many = table.clone(pets)
many[6] = { Id = 6, Name = "Chicken", Variant = 1, Size = 1, Odds = 8, Barn = true }
many[7] = { Id = 7, Name = "Pig", Variant = 1, Size = 1, Odds = 8, Barn = true }
lesson("Sell", { Pets = many }, "Pets", function()
	World.module(c1, "UI.Pets").open()
end, "PanelSell")
give({ Pets = pets })
World.run(3)
check("selling is learned", Data.get(p1).Learn.Sell == true)
lesson("Rebirth", { Runs = 6, Coins = 5e6, Best = 4000 }, "Rebirth", function()
	World.module(c1, "UI.Rebirth").open()
end, "PanelGo")
World.run(24)
check("a lesson nobody follows goes away", Guide.Step ~= "Rebirth")
print("failed", bad, "problems", World.problems())
World.write(if phone then "build/mlessons.json" else "build/lessons.json")
