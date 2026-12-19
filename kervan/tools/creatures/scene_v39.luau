-- Preview of the v39 things: the wandering merchant's cart and the new rare items (items at 3x so they read).
-- lune run tools/creatures/scene_v39.luau out.json, then tools/preview/shoot.js
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Scene = require("../../map/lib/Scene")
local Items = require("../../src/shared/Items")
local Cart = require("../../src/shared/WandererCart")
local CF, V3 = roblox.CFrame, roblox.Vector3

local world = roblox.Instance.new("Folder")
world.Name = "world"
local ground = roblox.Instance.new("Part")
ground.Size = V3.new(120, 1, 120)
ground.CFrame = CF.new(0, -0.5, 0)
ground.Color = roblox.Color3.fromRGB(228, 180, 116)
ground.Parent = world

local cart = Cart.build()
local T = CF.Angles(0, math.rad(-35), 0)
for _, p in cart:GetDescendants() do
	if p:IsA("BasePart") then
		p.CFrame = T * p.CFrame
	end
end
cart.Parent = world

local function scaled(id, at, k)
	local m = Items.build(id, { anchored = true })
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Size = p.Size * k
			local rel = p.CFrame.Position
			p.CFrame = CF.new(at + rel * k) * (p.CFrame - p.CFrame.Position)
		end
	end
	m.Parent = world
end
for i, id in { "OilLamp", "Hourglass", "GoldSkin", "Goggles", "Whip", "Darbuka" } do
	scaled(id, V3.new(-22 + i * 6, 0, 30), 3)
end
local hand = Items.build("Whip", { anchored = true, hand = true })
for _, p in hand:GetDescendants() do
	if p:IsA("BasePart") then
		p.CFrame = CF.new(22, 0, 30) * p.CFrame
	end
end
hand.Parent = world

fs.writeFile(process.args[1] or "build/v39.json", serde.encode("json", { world = Scene.of(world) }))
print("parts", Scene.count(world))
