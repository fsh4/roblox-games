local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local World = require("./world")
World.load("build/game.rbxl", { 844, 390 }, true)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.6)
local ctx = World.client(p)
World.run(2)
local Data = World.module(ctx, "Hub")
local walk = World.game:GetService("Workspace").Walk
local open, probes = 0, 0
for x = -270, 270, 2 do
	for y = 1, 58, 3 do
		probes += 1
		local shut = false
		for _, item in walk:GetChildren() do
			local at = item.CFrame:PointToObjectSpace(Vector3.new(x, y, 14))
			if item.CanCollide and math.abs(at.X) <= item.Size.X / 2 and math.abs(at.Y) <= item.Size.Y / 2 and math.abs(at.Z) <= item.Size.Z / 2 then
				shut = true
				break
			end
		end
		open += if shut then 0 else 1
	end
end
local function stand(x, z)
	p.Character:PivotTo(CFrame.new(x, 3, z) * CFrame.Angles(0, 0, 0))
	World.run(0.6)
	local body = p.Character.PrimaryPart
	local held = false
	for _, item in walk:GetChildren() do
		local at = item.CFrame:PointToObjectSpace(body.CFrame.Position)
		held = held or (item.Name == "Front" and math.abs(at.Z) < item.Size.Z / 2 + 0.5)
	end
	return held
end
for _, x in { -28, 0, 28 } do
	print("stand", x, "inside wall", stand(x, 18.6))
end
print("open", open, "of", probes, "problems", World.problems())
p.Character:PivotTo(CFrame.new(20, 3, 19.6))
World.run(1.2)
World.snapshot("line1", p)
World.write("build/line.json")
