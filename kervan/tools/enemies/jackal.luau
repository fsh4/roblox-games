-- Preview of the jackal rig: rest, mid-gallop, howl, fear. lune run tools/enemies/jackal.luau
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Scene = require("../../map/lib/Scene")
local env = { Instance = roblox.Instance, CFrame = roblox.CFrame, Vector3 = roblox.Vector3, Color3 = roblox.Color3, Enum = roblox.Enum, math = math, table = table, string = string }
local Enemies = luau.load(fs.readFile("src/shared/Enemies.luau"), { environment = env })()
local renv = table.clone(env)
renv.script = { Parent = { Enemies = "Enemies" } }
renv.require = function()
	return Enemies
end
renv.Random = { new = function()
	return { NextNumber = function()
		return 0.5
	end }
end }
local JackalRig = luau.load(fs.readFile("src/shared/JackalRig.luau"), { environment = renv })()
local CF, A = roblox.CFrame.new, roblox.CFrame.Angles

-- pose: joint name -> Transform; parts follow their joints from the root down
local function pose(model, tf)
	local root = model:FindFirstChild("HumanoidRootPart")
	local done = { [root] = true }
	local joints = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") or d:IsA("Weld") then
			table.insert(joints, d)
		end
	end
	local moved = true
	while moved do
		moved = false
		for _, j in joints do
			if done[j.Part0] and not done[j.Part1] then
				local t = (j:IsA("Motor6D") and tf[j.Name]) or CF()
				local c1 = j:IsA("Motor6D") and j.C1 or CF()
				j.Part1.CFrame = j.Part0.CFrame * j.C0 * t * c1:Inverse()
				done[j.Part1] = true
				moved = true
			end
		end
	end
end

local f = roblox.Instance.new("Folder")
local floor = roblox.Instance.new("Part")
floor.Size = roblox.Vector3.new(40, 1, 14)
floor.CFrame = CF(6, -0.5, 0)
floor.Color = roblox.Color3.fromRGB(214, 186, 140)
floor.Parent = f
local poses = {
	{},
	{ LegFL = A(0.7, 0, 0), LegFR = A(0.55, 0, 0), LegBL = A(-0.6, 0, 0), LegBR = A(-0.75, 0, 0), PawFL = A(-0.6, 0, 0), PawBR = A(0.7, 0, 0), Tail1 = A(-0.2, 0, 0) },
	{ Head = A(1.0, 0, 0), Chest = A(0.3, 0, 0), Body = A(-0.12, 0, 0) },
	{ Head = A(-0.35, 0, 0), Tail1 = A(0.95, 0, 0), Tail2 = A(0.4, 0, 0), Body = CF(0, -0.2, 0), LegFL = A(0.15, 0, 0), LegFR = A(0.15, 0, 0), LegBL = A(-0.3, 0, 0), LegBR = A(-0.3, 0, 0) },
}
for i, tf in poses do
	local m = JackalRig.build(CF((i - 1) * 5, Enemies.JACKAL_FEET, 0) * A(0, math.rad(90), 0))
	pose(m, tf)
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			p.Parent = f
		end
	end
end
fs.writeFile("build/scene_jackal.json", serde.encode("json", { o = Scene.of(f) }))
