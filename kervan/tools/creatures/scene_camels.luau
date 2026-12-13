-- Preview: builds the lobby + live-camel spots with the real Rig builder (Lune), writes build/scene_camels.json
-- for tools/preview (three.js). Checks the in-game model: orientation, colours, scale against the stable and a player.
-- Run from kervan/:  lune run tools/creatures/scene_camels.luau
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local Lobby = require("../../map/lobby")
local Scene = require("../../map/lib/Scene")

local env = {
	Instance = roblox.Instance,
	CFrame = roblox.CFrame,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	Color3 = roblox.Color3,
	PhysicalProperties = roblox.PhysicalProperties,
	Enum = roblox.Enum,
	math = math,
	table = table,
	string = string,
	pairs = pairs,
	ipairs = ipairs,
	setmetatable = setmetatable,
}
local function load(path)
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end

local Rig = load("src/shared/Creatures/Rig.luau")
local DATA = { Ride = load("src/shared/Creatures/CamelRideData.luau"), Pack = load("src/shared/Creatures/CamelPackData.luau") }
local COLLIDER = roblox.Vector3.new(3.2, 6.4, 7.2)

local lobby = Lobby.build(nil)
local camels = roblox.Instance.new("Folder")
camels.Name = "Camels"

local function put(kind, cf)
	local model = Rig.build(DATA[kind], { collider = COLLIDER, name = "Camel" .. kind })
	-- Lune has no PivotTo: move every part by the same offset
	local base = cf * roblox.CFrame.new(0, COLLIDER.Y / 2, 0)
	local rootCF = model.Root.CFrame
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = base * (rootCF:Inverse() * d.CFrame)
		end
	end
	model.Parent = camels
end

local n = 0
for _, d in lobby:GetDescendants() do
	if d:IsA("BasePart") and d.Name == "CamelSlot" then
		put("Ride", d.CFrame)
		n += 1
	elseif d:IsA("BasePart") and d.Name == "PackSlot" then
		put("Pack", d.CFrame)
		n += 1
		-- a 5-stud player stand-in beside the pack camel, for scale
		local dummy = roblox.Instance.new("Part")
		dummy.Size = roblox.Vector3.new(2, 5, 1)
		dummy.Color = roblox.Color3.fromRGB(120, 124, 132)
		dummy.CFrame = d.CFrame * roblox.CFrame.new(5, 2.5, 0)
		dummy.Parent = camels
	end
end
print("camels placed", n)

fs.writeFile("build/scene_camels.json", serde.encode("json", { lobby = Scene.of(lobby), camels = Scene.of(camels) }))
