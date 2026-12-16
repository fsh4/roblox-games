-- Preview of Yusuf's showroom stage: lune run tools/showroom/scene.luau
-- Builds the stage at the origin, a rest-pose camel on the turntable and stand-ins for Yusuf and a player,
-- writes build/scene_showroom.json for tools/preview (three.js) and prints the in-game camera for each tab.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Scene = require("../../map/lib/Scene")

local env = {
	Instance = roblox.Instance, CFrame = roblox.CFrame, Vector3 = roblox.Vector3, Vector2 = roblox.Vector2,
	Color3 = roblox.Color3, Enum = roblox.Enum, PhysicalProperties = roblox.PhysicalProperties, math = math, table = table, string = string, pairs = pairs,
	ipairs = ipairs, setmetatable = setmetatable, print = print, type = type,
}
local function load(path)
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local Stage = load("src/shared/ShowroomStage.luau")
local Rig = load("src/shared/Creatures/Rig.luau")
local Props = load("src/shared/ShowroomProps.luau")
local CamelData = load("src/shared/Creatures/CamelRideData.luau")
local O = roblox.CFrame.new()
local stage = Stage.build(O)

local function move(model, cf)
	local rootCF = model.Root.CFrame
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = cf * (rootCF:Inverse() * d.CFrame)
		end
	end
end

local function camelSet(yaw, gear)
	local f = roblox.Instance.new("Folder")
	local m = Rig.build(CamelData, { collider = roblox.Vector3.new(3.2, 6.4, 7.2), name = "Camel" })
	local base = Stage.subject(O, yaw)
	move(m, base * roblox.CFrame.new(0, 3.2, 0))
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Root" then
			d.Transparency = 1
		end
	end
	m.Parent = f
	for _, g in gear do
		for _, p in Props.gear(g) do
			p.part.CFrame = base * p.cf
			p.part.Parent = f
		end
	end
	return f
end

local function dummy(feet, h, color)
	local p = roblox.Instance.new("Part")
	p.Size = roblox.Vector3.new(2, h, 1)
	p.Color = color
	p.CFrame = feet * roblox.CFrame.new(0, h / 2, 0)
	return p
end

local sets = { stage = Scene.of(stage) }
local y1 = roblox.Instance.new("Folder")
dummy(Stage.yusuf(O, "Camels"), 5.6, roblox.Color3.fromRGB(60, 90, 150)).Parent = y1
sets.yusufC = Scene.of(y1)
local y2 = roblox.Instance.new("Folder")
dummy(Stage.yusuf(O, "Classes"), 5.6, roblox.Color3.fromRGB(60, 90, 150)).Parent = y2
sets.yusufK = Scene.of(y2)
sets.camel = Scene.of(camelSet(-0.7, {}))
sets.camelGear = Scene.of(camelSet(-1.2, { "Bell", "Cover", "Saddlebags" }))
sets.camelSide = Scene.of(camelSet(-math.pi / 2, { "Bell", "Cover", "Saddlebags" }))
local k = roblox.Instance.new("Folder")
local body = dummy(Stage.subject(O, 0.4), 5, roblox.Color3.fromRGB(120, 124, 132))
body.Parent = k
sets.person = Scene.of(k)
fs.writeFile("build/scene_showroom.json", serde.encode("json", sets))

local views = {}
for _, v in { { "Camels", 1.6, 0.62, 1600, 1000 }, { "Classes", 1.6, 0.62, 1600, 1000 }, { "Camels", 2.16, 0.55, 1560, 720 } } do
	local cam = Stage.camera(O, v[1], 24, v[2], v[3])
	local aim = cam.Position + cam.LookVector * 30
	table.insert(views, { kind = v[1], pos = { cam.Position.X, cam.Position.Y, cam.Position.Z }, target = { aim.X, aim.Y, aim.Z }, w = v[4], h = v[5] })
end
print(serde.encode("json", views))
