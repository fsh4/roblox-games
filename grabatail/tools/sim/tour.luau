local process = require("@lune/process")
local World = require("./world")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else nil, phone)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(0.4)
local Data = World.server("Data")
local profile = Data.get(p1)
profile.Coins, profile.Slots, profile.Best = 48200, 9, 5200
for index, row in { { "Lion", 1, 1, 768 }, { "Cow", 1, 3, 160 }, { "Chicken", 4, 1, 2400 }, { "TRex", 2, 1, 90000 }, { "Giraffe", 1, 1, 60 }, { "Penguin", 3, 2, 800 }, { "Pig", 2, 1, 200 }, { "Unicorn", 1, 1, 20000 }, { "Elephant", 1, 2, 5000 } } do
	table.insert(profile.Pets, { Id = index, Name = row[1], Variant = row[2], Size = row[3], Odds = row[4], Barn = false })
end
profile.NextId = 40
World.server("Pens").changed(p1)
World.run(0.2)
local c1 = World.client(p1)
World.run(2)
local spots = {
	{ "t_plaza", 0, 60, 0, 130 }, { "t_podium", 0, 92, 0, 60 }, { "t_shop", -30, 66, -47, 30 }, { "t_trade", 26, 70, 47, 30 }, { "t_portals", 86, 62, 100, 20 }, { "t_portals2", -80, 60, -102, 20 },
	{ "t_mine", -64, 80, -100, 80 }, { "t_in", -84, 84, -108, 78 }, { "t_statue", 0, 100, 0, 118 },
	{ "t_street", 0, 150, 0, 230 }, { "t_pen", -70, 134, -100, 134 }, { "t_lake", 10, 236, 0, 300 }, { "t_wheel", 60, 230, 106, 274 }, { "t_mill", -70, 226, -117, 254 }, { "t_cannon", 118, 66, 129, 30 },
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
