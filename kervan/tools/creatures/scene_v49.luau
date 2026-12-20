local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Scene = require("../../map/lib/Scene")
local Items = require("../../src/shared/Items")
local CF, V3 = roblox.CFrame, roblox.Vector3
local world = roblox.Instance.new("Folder")
world.Name = "world"
local ground = roblox.Instance.new("Part")
ground.Size = V3.new(120, 1, 120)
ground.CFrame = CF.new(0, -0.5, 0)
ground.Color = roblox.Color3.fromRGB(228, 180, 116)
ground.Parent = world
for i, id in { "Binoculars", "Painting", "CactusTap" } do
	local m = Items.build(id, { anchored = true })
	local at = V3.new(-14 + i * 7, 0, 0)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Size = p.Size * 3
			p.CFrame = CF.new(at + p.CFrame.Position * 3) * (p.CFrame - p.CFrame.Position)
		end
	end
	m.Parent = world
end
fs.writeFile(process.args[1], serde.encode("json", { world = Scene.of(world) }))
print("parts", Scene.count(world))
