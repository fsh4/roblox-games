local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Kit = require("./lib/Kit")
local Scene = require("./lib/Scene")

local which = process.args[1] or "common"
local list = require("./props/sheet_" .. which)

local root = roblox.Instance.new("Folder")
local x = 0
local views = {}
for _, item in list do
	local prop = item.prop
	local w = item.w or 12
	x += w / 2
	Kit.build(prop, root, roblox.CFrame.new(x, 0, 0) * roblox.CFrame.Angles(0, math.rad(item.yaw or 0), 0))
	local h = item.h or 8
	local d = math.max(w, h) * 1.25
	table.insert(views, { name = which .. "_" .. item.name .. "_f", sets = { "kit" }, target = { x, h * 0.45, 0 }, pos = { x - d * 0.45, h * 0.75, -d }, w = 800, h = 800, fov = 45, shadow = 80 })
	table.insert(views, { name = which .. "_" .. item.name .. "_b", sets = { "kit" }, target = { x, h * 0.45, 0 }, pos = { x + d * 0.5, h * 0.9, d }, w = 800, h = 800, fov = 45, shadow = 80 })
	x += w / 2 + 6
	print(item.name, Kit.count(prop))
end
local ground = roblox.Instance.new("Part")
ground.Size = roblox.Vector3.new(x + 40, 1, 80)
ground.CFrame = roblox.CFrame.new(x / 2, -0.5, 0)
ground.Color = roblox.Color3.fromRGB(226, 190, 134)
ground.Parent = root
table.insert(views, { name = which .. "_sheet", sets = { "kit" }, target = { x / 2, 4, 0 }, pos = { x / 2, x * 0.35, -x * 0.55 }, w = 1600, h = 700, fov = 40, shadow = x })
fs.writeDir("build/kit")
fs.writeFile("build/kit/scene.json", serde.encode("json", { kit = Scene.of(root) }))
fs.writeFile("build/kit/views_" .. which .. ".json", serde.encode("json", views))
