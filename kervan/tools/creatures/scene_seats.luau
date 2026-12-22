-- Preview: a loaded camel with a rider on the saddle and a friend on the seat behind (Config.CAMEL.SEAT, PILLION).
-- Run from kervan/: lune run tools/creatures/scene_seats.luau out.json, then tools/preview/shoot.js
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Scene = require("../../map/lib/Scene")
local Items = require("../../src/shared/Items")
local Cargo = require("../../src/shared/Cargo")
local CF, V3, RGB = roblox.CFrame, roblox.Vector3, roblox.Color3.fromRGB
local env = { Instance = roblox.Instance, CFrame = CF, Vector3 = V3, Vector2 = roblox.Vector2, Color3 = roblox.Color3, PhysicalProperties = roblox.PhysicalProperties, Enum = roblox.Enum, math = math, table = table, string = string, pairs = pairs, ipairs = ipairs, setmetatable = setmetatable }
local function load(path)
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local C = load("src/shared/Config.luau").CAMEL
local Rig = load("src/shared/Creatures/Rig.luau")
local world = roblox.Instance.new("Folder")
world.Name = "world"

local function box(size, cf, color)
	local p = roblox.Instance.new("Part")
	p.Size, p.CFrame, p.Color, p.Anchored = size, cf, color, true
	p.Parent = world
end
box(V3.new(60, 1, 60), CF.new(0, -0.5, 0), RGB(228, 180, 116))

local model = Rig.build(load("src/shared/Creatures/CamelRideData.luau"), { collider = C.COLLIDER, name = "Camel" })
local rootCF = model.Root.CFrame
for _, d in model:GetDescendants() do
	if d:IsA("BasePart") then
		d.CFrame = CF.new(0, C.COLLIDER.Y / 2, 0) * (rootCF:Inverse() * d.CFrame)
		if d.Name == "Root" or d.Transparency >= 1 then
			d:Destroy()
		end
	end
end
model.Parent = world

local items = { "Waterskin", "Waterskin", "FeedSack", "WaterBarrel", "Carpet", "Silk", "Dates", "Rope", "Spice", "Pottery" }
for i, id in items do
	local slots = Cargo.layout("Camel", items)
	if slots[i] then
		local x, y, z = Cargo.slotPlace("Camel", slots[i], Cargo.size("Camel", id))
		local at = CF.new(x, y, z) * CF.Angles(0, math.rad(90), 0)
		for _, p in Items.build(id, { anchored = true }):GetChildren() do
			if p:IsA("BasePart") then
				local pc = p.CFrame
				p.Size *= Cargo.SCALE
				p.CFrame = at * (CF.new(pc.Position * Cargo.SCALE) * (pc - pc.Position))
				p.Parent = world
			end
		end
	end
end

-- a blocky R15 body as a Seat holds it: the root part 1.5 + HipHeight-ish over the seat, thighs forward
local function sitter(seat, shirt)
	local at = CF.new(seat + V3.new(0, 0.2, 0))
	local skin, pants = RGB(240, 190, 140), RGB(70, 66, 80)
	box(V3.new(2, 2, 1), at * CF.new(0, 1.3, 0), shirt)
	box(V3.new(1.2, 1.2, 1.2), at * CF.new(0, 2.95, 0), skin)
	for _, s in { -1, 1 } do
		box(V3.new(0.95, 0.95, 2), at * CF.new(s * 0.5, 0.3, -0.9), pants)
		box(V3.new(0.95, 2, 0.95), at * CF.new(s * 1.5, 0.9, -0.8) * CF.Angles(math.rad(50), 0, 0), skin)
	end
end
sitter(C.SEAT, RGB(168, 50, 45))
sitter(C.PILLION, RGB(60, 110, 200))
fs.writeFile(process.args[1], serde.encode("json", { world = Scene.of(world) }))
