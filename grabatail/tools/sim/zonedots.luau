local process = require("@lune/process")
local World = require("./world")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.6)
local Data = World.server("Data")
local profile = Data.get(p)
local failed = 0
local function want(ok, text)
	if not ok then
		failed += 1
		print("FAIL", text)
	end
end
profile.Runs, profile.Best, profile.Coins = 6, 9000, 5e6
for _, name in { "Pig", "Cow", "Chicken", "Sheep", "Goat", "Duck", "Horse", "Zebra", "Lion", "Giraffe", "Elephant", "Rhino", "Hippo" } do
	profile.Tails[name] = 1
end
World.server("Pens").changed(p)
local c = World.client(p)
World.run(1.5)
local gui = p:FindFirstChildOfClass("PlayerGui")
local function open(name)
	World.within(c, function()
		World.module(c, "UI." .. name).open()
	end)
	World.run(1.2)
end
local function dots()
	local on = {}
	for _, item in gui:GetDescendants() do
		if item.Name == "Badge" and item.Parent.Parent.Name == "Tabs" and item.Visible then
			table.insert(on, item.Parent.Name)
		end
	end
	table.sort(on)
	return table.concat(on, " ")
end
local function gate()
	for _, item in gui:GetDescendants() do
		if item.Name == "Gate" and item:IsA("Frame") then
			for _, child in item:GetDescendants() do
				if child:IsA("TextLabel") and child.Text ~= "" then
					return child.Text
				end
			end
		end
	end
	return ""
end
open("Index")
print("dots", dots())
want(string.find(dots(), "Meadow") ~= nil, "a waiting reward shows a dot")
World.snapshot("dots", p)
World.within(c, function()
	World.module(c, "Net").send("Album", "Meadow")
	World.module(c, "Net").send("Album", "Meadow")
end)
World.run(1.5)
World.within(c, function()
	World.module(c, "Net").send("Album", "Meadow")
end)
World.run(1.5)
print("dots", dots())
want(string.find(dots(), "Meadow") == nil, "the dot goes after the claim")
for _, row in { { 0, 9000, "This rebirth opens Jungle!" }, { 2, 16600, "This rebirth opens Snow Peaks!" }, { 4, 40000, "This rebirth opens The Moon!" }, { 5, 50000, "This rebirth opens Myth Temple!" }, { 6, 60000, "This rebirth opens Crystal Rift!" }, { 7, 90000, "This rebirth opens Storybook!" }, { 8, 120000, "Every zone is open" } } do
	profile.Rebirths, profile.Best = row[1], row[2]
	World.server("Tell").to(p, "Patch", { Rebirths = row[1], Best = row[2] })
	World.run(0.5)
	open("Rebirth")
	want(gate() == row[3], row[3] .. " / " .. gate())
	World.snapshot("gate" .. row[1], p)
end
World.write("build/zonedots.json")
print("failed", failed, "problems", World.problems())
