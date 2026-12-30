local process = require("@lune/process")
local roblox = require("@lune/roblox")
local World = require("./world")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local draw = process.args[1] == "draw"
local place = World.load("build/game.rbxl")
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.join(2, "Mia")
World.run(0.4)
local profile = World.server("Data").get(p1)
profile.Runs, profile.Best, profile.Coins = 9, 5200, 48200
profile.Rebirths = 1
for index = 1, if draw then 3 else 22 do
	table.insert(profile.Pets, { Id = index, Name = ({ "Lion", "Cow", "Chicken", "TRex", "Giraffe", "Penguin", "Pig", "Elephant" })[index % 8 + 1], Variant = 1, Size = 1 + index % 3, Odds = 10, Barn = index > 6 })
end
profile.NextId = 60
local ctx = World.client(p1)
local Nest, Pen = World.module(ctx, "Nest"), World.module(ctx, "Pen")
local bad, checks = 0, 0
local function check(name, ok, extra)
	checks += 1
	if not ok then
		bad += 1
		print("FAIL " .. name, extra)
	end
end
local root = p1.Character.HumanoidRootPart
local Place = World.within(ctx, function()
	return World.Engine.require(place:GetService("ReplicatedStorage").Shared.Pens)
end)
for level = 1, 9 do
	profile.Slots = 6 + (level - 1) * 2
	for index, pet in profile.Pets do
		pet.Barn = index > profile.Slots
	end
	World.server("Pens").changed(p1)
	World.run(1.5)
	local mine = Pen.mine()
	local at, scale = Place.nest(mine, profile.Slots)
	local stand = at * CFrame.new(0, 2.5, -8.5)
	root.CFrame = stand * CFrame.Angles(0, math.pi, 0)
	local eye = CFrame.lookAt((at * CFrame.new(3, 6.5, -11.5)).Position, (at * CFrame.new(0, 2.5, 0)).Position)
	local least = 99
	World.run(4, 30, function()
		World.Engine.camera(ctx).CFrame = eye
		for _, guest in Pen.List[mine].Guests do
			least = math.min(least, ((guest.At - at.Position) * Vector3.new(1, 0, 1)).Magnitude - guest.Round)
		end
	end)
	check("nest is inside the pen " .. level, Place.inside(mine, profile.Slots, at.Position) and Place.inside(mine, profile.Slots, Nest.goal()))
	check("nest fits the door " .. level, scale * 8.9 <= Place.house(profile.Slots) - 2.4, scale)
	check("standing in front opens it " .. level, Nest.far(stand.Position) < Nest.Reach, Nest.far(stand.Position))
	check("animals keep away from the nest " .. level, least > 2.5, least)
	local count, near = 0, 99
	for _, item in p1.Character.Parent:GetDescendants() do
		if item:IsA("MeshPart") and item.Name == "EggNest" and item.CFrame.Position.Y > -100 then
			count += 1
			near = math.min(near, (item.CFrame.Position - at.Position).Magnitude)
		end
	end
	check("every pen has one nest " .. level, count == Place.Count and near < 3, count)
	print(level, "nest", string.format("%.2f", scale), "closest animal", string.format("%.1f", least), "nests", count)
	if draw then
		World.snapshot("n" .. level, p1, { cf = eye })
	end
end
if draw then
	World.write("build/nest.json")
end
print("checks", checks, "failed", bad, "problems", World.problems())
