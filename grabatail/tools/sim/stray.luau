local World = require("./world")
World.load("build/game.rbxl", { 844, 390 }, true)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.6)
local ctx = World.client(p)
local Run = World.module(ctx, "Run")
local workspace = World.game:GetService("Workspace")
local bad = 0
local seen = {}

local function check(when)
	local spots = {}
	for _, item in workspace:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 1 then
			local at = item.CFrame.Position
			if at.Magnitude < 0.5 or (at.X == 0 and at.Z == 0 and at.Y > -20 and item.ClassName == "MeshPart" and item.Parent.Name ~= "Hub" and item.Parent.Name ~= "Lobby" and at.Y < 1) then
				local key = when .. " " .. item:GetFullName()
				if not seen[key] then
					seen[key] = true
					bad += 1
					print("AT ORIGIN", key)
				end
			end
			local size = item.Size
			local key = string.format("%s %.2f %.2f %.2f", item.Name, at.X, at.Y, at.Z)
			if at.Y > -500 and size.Magnitude > 1 then
				if spots[key] and not seen[key] then
					seen[key] = true
					bad += 1
					print("DOUBLE", when, key, item.Parent.Name)
				end
				spots[key] = item
			end
		end
	end
end

for index = 1, 12 do
	World.run(0.25)
	check("join")
end
World.run(1)
World.within(ctx, function()
	Run.begin(1, true)
end)
for index = 1, 10 do
	World.run(0.4)
	check("ride")
end
print("stray", bad)
