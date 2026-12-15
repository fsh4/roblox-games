local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Scene = require("./lib/Scene")
local CampModels = require("../src/shared/CampModels")

local root = roblox.Instance.new("Folder")
CampModels.fire(roblox.CFrame.new(0, 0, 0), 7).Parent = root
CampModels.tent(roblox.CFrame.new(16, 0, 4) * roblox.CFrame.Angles(0, math.rad(200), 0)).Parent = root
local ground = roblox.Instance.new("Part")
ground.Size = roblox.Vector3.new(80, 1, 80)
ground.CFrame = roblox.CFrame.new(8, -0.5, 0)
ground.Color = roblox.Color3.fromRGB(226, 190, 134)
ground.Parent = root
local views = {
	{ name = "camp_fire", sets = { "kit" }, target = { 0, 0.8, 0 }, pos = { -4, 4, -6 }, w = 900, h = 700, fov = 45, shadow = 40 },
	{ name = "camp_tent_front", sets = { "kit" }, target = { 16, 2.5, 4 }, pos = { 12, 5, 16 }, w = 1000, h = 700, fov = 50, shadow = 60 },
	{ name = "camp_tent_back", sets = { "kit" }, target = { 16, 2.5, 4 }, pos = { 24, 8, -10 }, w = 1000, h = 700, fov = 50, shadow = 60 },
	{ name = "camp_all", sets = { "kit" }, target = { 8, 2, 2 }, pos = { -10, 14, -22 }, w = 1200, h = 700, fov = 50, shadow = 80 },
}
fs.writeDir("build/camp")
fs.writeFile("build/camp/scene.json", serde.encode("json", { kit = Scene.of(root) }))
fs.writeFile("build/camp/views.json", serde.encode("json", views))
