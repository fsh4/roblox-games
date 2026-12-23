local process = require("@lune/process")
local World = require("./world")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else nil, phone)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.join(2, "Mia")
World.run(0.4)
local Data = World.server("Data")
local profile = Data.get(p1)
profile.Coins, profile.Slots, profile.Best = 48200, 10, 5200
for index, row in { { "Lion", 1, 1, 768 }, { "Cow", 1, 3, 160 }, { "Chicken", 4, 1, 2400 }, { "TRex", 2, 1, 90000 }, { "Giraffe", 1, 1, 60 }, { "Penguin", 3, 2, 800 }, { "Pig", 2, 1, 200 }, { "Unicorn", 1, 1, 20000 }, { "Elephant", 1, 2, 5000 } } do
	table.insert(profile.Pets, { Id = index, Name = row[1], Variant = row[2], Size = row[3], Odds = row[4], Barn = false })
end
profile.NextId = 40
World.server("Pens").changed(p1)
World.run(0.2)
local c1 = World.client(p1)
World.run(2)
local spots = {
	{ "t_plaza", 0, 63, 0, 30 }, { "t_back", 0, 63, 0, 96 }, { "t_shop", -56, 56, -56, 40 }, { "t_trade", 56, 56, 56, 40 }, { "t_portals", 80, 52, 92, 25 }, { "t_portals2", -80, 52, -92, 25 },
	{ "t_boards", -128, 60, -146, 60 }, { "t_mine", -32, 84, -32, 110 }, { "t_in", -40, 104, -26, 130 }, { "t_row", 0, 84, 70, 104 }, { "t_podium", 118, 76, 138, 72 }, { "t_cannon", 122, 60, 134, 44 },
	{ "t_fall", 10, 160, 0, 190 }, { "t_river", 40, 172, 110, 184 }, { "t_ferris", 70, 172, 96, 218 }, { "t_road", 0, 44, 0, 10 },
}
local root = p1.Character.HumanoidRootPart
for _, spot in spots do
	local at, to = Vector3.new(spot[2], 3.5, spot[3]), Vector3.new(spot[4], 3.5, spot[5])
	root.CFrame = CFrame.new(at) * (CFrame.lookAt(at, to).Rotation)
	local back = (at - to).Unit
	local cf = CFrame.lookAt(at + back * 15 + Vector3.new(0, 7, 0), at + Vector3.new(0, 3, 0) - back * 6)
	World.run(0.7, 30, function()
		World.Engine.camera(c1).CFrame = cf
	end)
	World.snapshot(spot[1], p1, { cf = cf })
end
World.write(if phone then "build/mtour.json" else "build/tour.json")
print("problems", World.problems())
