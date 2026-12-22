local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Instance, CFrame, Vector3 = roblox.Instance, roblox.CFrame, roblox.Vector3

local data = luau.load(fs.readFile("src/shared/Data/World.luau"), { environment = { Vector3 = Vector3 } })()
local props = {}
for _, n in { "P_1", "P_2", "P_3", "P_4", "H_Hub" } do
	for _, folder in roblox.deserializeModel(fs.readFile("assets/models/" .. n .. ".rbxm")) do
		for _, part in folder:GetChildren() do
			props[part.Name] = part
		end
	end
end
local hub = Instance.new("Folder")
hub.Name = "Hub"
for name, spec in data.Hub.parts do
	local part = props[name]:Clone()
	part.Size = spec.size
	part.CFrame = CFrame.new(spec.centre)
	part.CastShadow = false
	part.Parent = hub
end
for _, row in data.Hub.props do
	local name, scale = row[1], row[6]
	local info = data.Props[name]
	local part = props[name]:Clone()
	part.Size = info.size * scale
	part.CFrame = CFrame.new(row[2], row[3], row[4]) * CFrame.Angles(0, math.rad(row[5]), 0) * CFrame.new((info.pivot + info.centre) * scale)
	part.CastShadow = part.Size.Y > 5
	part.Parent = hub
end
local water = Instance.new("Part")
water.Name = "Pond"
water.Anchored = true
water.CanCollide, water.CanTouch, water.CanQuery, water.CastShadow = false, false, false, false
water.Size = Vector3.new(96, 1, 96)
water.CFrame = CFrame.new(66, -1.9, 110)
water.Color = roblox.Color3.fromHex("2fc6d8")
water.Transparency = 0.2
water.Reflectance = 0.12
water.Parent = hub
fs.writeDir("build")
fs.writeFile("build/hub.rbxm", roblox.serializeModel({ hub }))
print("hub", #hub:GetChildren())
