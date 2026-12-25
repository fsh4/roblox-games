local process = require("@lune/process")
local World = require("./world")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(0.6)
local Data, Runs = World.server("Data"), World.server("Runs")
local profile = Data.get(p1)
profile.Coins, profile.Runs, profile.Best, profile.Trained, profile.Crates = 90000, 20, 9120, 9000, 40
for index = 1, 66 do
	local row = ({ { "Zebra", 1, 2 }, { "Pig", 2, 1 }, { "Cow", 1, 1 }, { "Lion", 3, 2 }, { "Chicken", 1, 1 } })[index % 5 + 1]
	table.insert(profile.Pets, { Id = 100 + index, Name = row[1], Variant = row[2], Size = row[3], Odds = 12 * index, Barn = if index > 6 then true else nil })
end
profile.NextId = 200
World.server("Pens").changed(p1)
local c1 = World.client(p1)
World.run(3)
local Run, Modal, Full = World.module(c1, "Run"), World.module(c1, "UI.Modal"), World.module(c1, "UI.Full")
local function within(fn)
	local out
	World.within(c1, function()
		out = fn()
	end)
	return out
end
local failed = 0
local function check(name, ok)
	if not ok then
		failed += 1
	end
	print(if ok then "ok" else "FAIL", name)
end
local began = within(function()
	return Run.begin(1)
end)
World.run(0.8)
World.snapshot("full", p1)
check("a full barn stops the ride and says why", began == false and Run.State == "Hub" and Modal.Current ~= nil and Runs.Live[p1] == nil)
local owned = #profile.Pets
local sell
for _, item in p1.PlayerGui:GetDescendants() do
	if item.Name == "SellWeak" then
		sell = item
	end
end
check("the sell button is there", sell ~= nil)
within(function()
	sell.Activated:Fire()
end)
World.run(0.8)
check("one tap makes room", #profile.Pets < owned and not Full.now() and Modal.Current == nil)
began = within(function()
	return Run.begin(1)
end)
World.run(2)
check("then the ride starts", began == true and Runs.Live[p1] ~= nil)
World.within(c1, Run.tap)
World.run(2.5)
local sim = Run.now()
for k, name in { "Lion", "Cow", "Pig", "Zebra" } do
	table.insert(if k == 1 then sim.Cart else sim.Pack, { K = 900 + k, Name = name, Variant = 1, World = 1, Worth = 50 - k, Size = 1 })
end
World.run(0.6)
World.snapshot("packed", p1)
World.write(if phone then "build/mfull.json" else "build/full.json")
print(failed .. " failed, problems " .. World.problems())
