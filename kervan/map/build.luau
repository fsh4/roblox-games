local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")

local Lobby = require("./lobby_blockout")
local Road = require("./road_blockout")

local OUT = "build"

local function sceneOf(root)
	local parts = {}
	for _, inst in root:GetDescendants() do
		if inst:IsA("BasePart") then
			local cf = inst.CFrame
			local _, _, _, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents()
			local c = inst.Color
			table.insert(parts, {
				n = inst.Name,
				p = { cf.Position.X, cf.Position.Y, cf.Position.Z },
				s = { inst.Size.X, inst.Size.Y, inst.Size.Z },
				r = { r00, r01, r02, r10, r11, r12, r20, r21, r22 },
				c = { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) },
				t = inst.Transparency,
				l = inst:GetAttribute("Label"),
			})
		end
	end
	return parts
end

local function count(root)
	local n = 0
	for _, inst in root:GetDescendants() do
		if inst:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

if not fs.isDir(OUT) then
	fs.writeDir(OUT)
end

local lobby = Lobby.build(nil)
local road = Road.build(nil)
local kit = roblox.Instance.new("Folder")
kit.Name = "JourneyKit"

fs.writeFile(OUT .. "/Lobby.rbxm", roblox.serializeModel({ lobby }))
fs.writeFile(OUT .. "/RoadPreview.rbxm", roblox.serializeModel({ road }))
fs.writeFile(OUT .. "/JourneyKit.rbxm", roblox.serializeModel({ kit }))
fs.writeFile(OUT .. "/scene.json", serde.encode("json", { lobby = sceneOf(lobby), road = sceneOf(road) }))

print(string.format("Lobby parts: %d  RoadPreview parts: %d", count(lobby), count(road)))
