-- Preview: both camels loaded with cargo (Cargo.SLOTS) and every item in a row. Run from kervan/:
-- lune run tools/creatures/scene_cargo.luau out.json, then tools/preview/shoot.js
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Scene = require("../../map/lib/Scene")
local Items = require("../../src/shared/Items")
local Cargo = require("../../src/shared/Cargo")
local env = { Instance = roblox.Instance, CFrame = roblox.CFrame, Vector3 = roblox.Vector3, Vector2 = roblox.Vector2, Color3 = roblox.Color3, PhysicalProperties = roblox.PhysicalProperties, Enum = roblox.Enum, math = math, table = table, string = string, pairs = pairs, ipairs = ipairs, setmetatable = setmetatable }
local function load(path)
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local Rig = load("src/shared/Creatures/Rig.luau")
local DATA = { Ride = load("src/shared/Creatures/CamelRideData.luau"), Pack = load("src/shared/Creatures/CamelPackData.luau") }
local COLLIDER = roblox.Vector3.new(3.2, 6.4, 7.2)
local CF, V3 = roblox.CFrame, roblox.Vector3
local world = roblox.Instance.new("Folder")
world.Name = "world"
local ground = roblox.Instance.new("Part")
ground.Size = V3.new(80, 1, 80)
ground.CFrame = CF.new(0, -0.5, 0)
ground.Color = roblox.Color3.fromRGB(228, 180, 116)
ground.Parent = world
local function put(kind, cf, items)
	local model = Rig.build(DATA[kind], { collider = COLLIDER, name = "Camel" .. kind })
	local base = cf * CF.new(0, COLLIDER.Y / 2, 0)
	local rootCF = model.Root.CFrame
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = base * (rootCF:Inverse() * d.CFrame)
			if d.Name == "Root" or d.Transparency >= 1 then
				d:Destroy()
			end
		end
	end
	model.Parent = world
	local slots = Cargo.layout("Camel", items)
	for i, id in items do
		local x, y, z = Cargo.slotPlace("Camel", slots[i], Cargo.size("Camel", id))
		local m = Items.build(id, { anchored = true })
		local at = cf * CF.new(x, y, z) * CF.Angles(0, math.rad(90), 0)
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") then
				local pc = p.CFrame
				p.Size = p.Size * Cargo.SCALE
				p.CFrame = at * (CF.new(pc.Position * Cargo.SCALE) * (pc - pc.Position))
				p.Parent = world
			end
		end
	end
end
put("Ride", CF.new(0, 0, 0), { "Waterskin", "Waterskin", "FeedSack", "WaterBarrel", "Carpet", "Silk", "Dates", "Rope", "Spice", "Pottery" })
put("Ride", CF.new(12, 0, 0), { "Waterskin", "Dates", "Salt", "Rope" })
-- all items on the ground, 12 a row
for i, it in Items.LIST do
	local m = Items.build(it.id, { anchored = true })
	local col, row = (i - 1) % 12, (i - 1) // 12
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			p.CFrame = CF.new(-6 + col * 3.2, 0, 12 + row * 4) * p.CFrame
			p.Parent = world
		end
	end
end
fs.writeFile(process.args[1], serde.encode("json", { world = Scene.of(world) }))
