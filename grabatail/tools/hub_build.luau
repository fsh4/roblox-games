local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Instance, CFrame, Vector3 = roblox.Instance, roblox.CFrame, roblox.Vector3

local data = luau.load(fs.readFile("src/shared/Data/World.luau"), { environment = { Vector3 = Vector3 } })()
local props = {}
for _, n in { "P_1", "P_2", "P_3", "P_4", "P_5", "P_8", "P_9", "P_14", "P_20", "H_Hub" } do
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
	part.DoubleSided = true
	part.Parent = hub
end
for _, row in data.Hub.props do
	local name, scale = row[1], row[6]
	local info = data.Props[name]
	local part = props[name]:Clone()
	part.Size = info.size * scale
	part.CFrame = CFrame.new(row[2], row[3], row[4]) * CFrame.Angles(0, math.rad(row[5]), 0) * CFrame.new((info.pivot + info.centre) * scale)
	part.CastShadow = part.Size.Y > 5
	part.DoubleSided = true
	part.Parent = hub
end
fs.writeDir("build")
fs.writeFile("build/hub.rbxm", roblox.serializeModel({ hub }))
print("hub", #hub:GetChildren())
