local process = require("@lune/process")
local World = require("./world")
local roblox = require("@lune/roblox")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else nil, phone)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(2.5)
local c1 = World.client(p1)
local Guide, Store, Pen = World.module(c1, "Guide"), World.module(c1, "Store"), World.module(c1, "Pen")
local Menu, Goal, Nest, Events = World.module(c1, "UI.Menu"), World.module(c1, "UI.Goal"), World.module(c1, "Nest"), World.module(c1, "UI.Events")
local Data = World.server("Data")
local bad = 0
local function check(name, ok, more)
	print(if ok then "ok  " else "FAIL", name, more or "")
	bad += if ok then 0 else 1
end
local Layout
World.within(c1, function()
	Layout = World.Engine.require(World.game:GetService("ReplicatedStorage").Shared.Pens)
end)
local home = Layout.at(Pen.mine()).Position
p1.Character:PivotTo(roblox.CFrame.new(home + roblox.Vector3.new(0, 3, 0)))
local function give(values)
	local profile = Data.get(p1)
	for key, value in values do
		profile[key] = value
	end
	World.server("Tell").to(p1, "Patch", values)
end
local function seen()
	local list = {}
	for _, name in { "SHOP", "SELL", "Pets", "Index", "Gift", "Quests", "Trade", "Rebirth" } do
		local item = Menu.find(name)
		local side = item and item.Parent
		if item and item.Visible and side and side.Visible then
			table.insert(list, name)
		end
	end
	return table.concat(list, " ")
end
local function hatch()
	World.within(c1, function()
		World.module(c1, "Net").send("Hatch")
	end)
	World.run(0.6)
	return Data.get(p1).Egg.First
end
local pets = {}
for index, name in { "Pig", "Cow", "Horse" } do
	pets[index] = { Id = index, Name = name, Variant = 1, Size = 1, Odds = 8 }
end
World.run(40)
check("nothing but the first ride", seen() == "" and Nest.goal() == nil and not Goal.Root.Visible, seen())
check("an egg cannot hatch yet", not hatch())
give({ Runs = 1, Income = 3, Coins = 90, Pets = { pets[1] } })
World.within(c1, function() Menu.ridden() Menu.show(true) Goal.show(true) end)
World.run(1.2)
check("after one ride only the pen", seen() == "SHOP Pets" and Nest.goal() == nil and not Goal.Root.Visible and Events.Place == "", seen())
World.snapshot("one", p1, { settle = true })
give({ Runs = 2, Pets = { pets[1], pets[2] }, Crates = 2 })
World.run(0.3)
World.within(c1, function() Goal.show(true) end)
World.run(2)
check("after two rides the goal", seen() == "SHOP Pets" and Nest.goal() == nil and Goal.Root.Visible, seen() .. " goal " .. Data.get(p1).Goal)
World.snapshot("two", p1, { settle = true })
give({ Runs = 3, Pets = pets, Crates = 3 })
World.run(2.5)
check("after three rides nothing new but the pen", seen() == "SHOP Pets" and Nest.goal() == nil and Guide.Step ~= "Egg", seen() .. " " .. Guide.Step)
World.snapshot("three", p1, { settle = true })
give({ Runs = 5 })
World.run(1)
check("after five rides selling and the gift", seen() == "SHOP SELL Pets Gift", seen())
give({ Runs = 8 })
World.run(1)
check("after eight rides index and quests", seen() == "SHOP SELL Pets Index Gift Quests", seen())
check("many rides alone never open the nest or trading", not hatch() and Nest.goal() == nil and p1:GetAttribute("TradeOpen") == false)
local title = Goal.Root:FindFirstChild("Title", true)
Data.get(p1).Goal = 8
World.run(1.5)
check("rebirth goal asks for the Savanna first", title.Text == "Reach Savanna", title.Text)
give({ Best = 6700, Coins = 500 })
World.run(2)
check("then for the coins", title.Text == "Save 10K coins", title.Text)
check("the rebirth button is there now", string.find(seen(), "Rebirth") ~= nil, seen())
World.snapshot("save", p1, { settle = true })
give({ Coins = 20000 })
World.run(2.5)
check("rebirth is only named when it works", title.Text == "You can Rebirth now!" and World.module(c1, "UI.Rebirth").Ready, title.Text)
World.snapshot("now", p1, { settle = true })
check("the lesson points at a button that is there", Guide.Step == "Rebirth" and Menu.find("Rebirth").Visible, Guide.Step)
World.within(c1, function()
	World.module(c1, "Net").send("Rebirth")
end)
World.run(1.2)
World.snapshot("risen", p1)
World.run(6)
check("the first rebirth opens the nest", Data.get(p1).Rebirths == 1 and Nest.goal() ~= nil and Guide.Step == "Egg", Guide.Step)
check("trading is still shut", not string.find(seen(), "Trade"), seen())
World.snapshot("nest", p1, { settle = true })
check("the egg hatches", hatch())
World.run(14)
Data.get(p1).Rebirths = 3
World.within(World.serverContext, function()
	World.server("Tell").to(p1, "Patch", { Rebirths = 3 })
end)
World.run(4)
check("the third rebirth opens trading", string.find(seen(), "Trade") ~= nil and p1:GetAttribute("TradeOpen") == true, seen())
World.snapshot("trade", p1, { settle = true })
print("failed", bad, "problems", World.problems())
World.write(if phone then "build/mstart.json" else "build/start.json")
