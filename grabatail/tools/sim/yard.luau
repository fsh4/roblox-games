local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local Data, Pens = World.server("Data"), World.server("Pens")
local a = Suite.arrive(31, "Ada")
World.within(World.serverContext, function()
	for i, name in { "Pig", "Cow", "Chicken", "Reindeer", "Lion", "Duck" } do
		Pens.add(a, { Id = 100 + i, Name = name, Variant = 1, Size = 1, Odds = 5 })
	end
	Pens.changed(a)
end)
Data.get(a).Runs = 4
World.run(1)
local ctx = World.client(a)
World.run(6)
local yard = World.module(ctx, "Pen").List[a:GetAttribute("Pen")]
local guest
for _, one in yard.Guests do
	if not guest or one.Speed > guest.Speed then
		guest = one
	end
end
for frame = 1, 6 do
	World.run(0.13, 60)
	local at = guest.At
	local side = CFrame.Angles(0, guest.Yaw, 0).RightVector
	local eye = at + side * 13 + Vector3.new(0, 6, 0)
	World.snapshot("yard" .. frame, a, { cf = CFrame.lookAt(eye, at + Vector3.new(0, 2, 0)), fov = 50 })
end
World.write("build/yard.json")
print("problems", World.problems())
