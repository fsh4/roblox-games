-- Exports the game's own models, each in its own local space, for tools/thumbs/render.py.
-- Run from kervan/: lune run tools/thumbs/export.luau <out.json>
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Scene = require("../../map/lib/Scene")
local Kit = require("../../map/lib/Kit")
local Region = require("../../map/journey/Region")
local Items = require("../../src/shared/Items")
local CF, V3 = roblox.CFrame, roblox.Vector3

local env = { Instance = roblox.Instance, CFrame = CF, Vector3 = V3, Vector2 = roblox.Vector2, Color3 = roblox.Color3, PhysicalProperties = roblox.PhysicalProperties, Enum = roblox.Enum, math = math, table = table, string = string, pairs = pairs, ipairs = ipairs, setmetatable = setmetatable }
local function load(path, extra)
	local e = table.clone(env)
	for k, v in extra or {} do
		e[k] = v
	end
	return luau.load(fs.readFile(path), { debugName = path, environment = e })()
end
local Rig = load("src/shared/Creatures/Rig.luau")
local RigAnimator = load("src/shared/Creatures/RigAnimator.luau")
local Ride = load("src/shared/Creatures/CamelRideData.luau")
local Clips = load("src/shared/Creatures/CamelClips.luau")
local out = {}

local function deg(t)
	return CF.Angles(math.rad(t[1]), math.rad(t[2]), math.rad(t[3]))
end

-- a clip frame, then extra bone turns in degrees on top
local function camel(name, clip, frame, extra)
	local anim = RigAnimator.new(Clips)
	anim:Play(clip, false, 0)
	local pose = anim:Step(frame / RigAnimator.FPS)
	for bone, t in extra do
		pose[bone] = pose[bone] * deg(t)
	end
	local model, bones = Rig.build(Ride, { collider = V3.new(1, 1, 1) })
	local world, heads = {}, {}
	for _, b in Ride.Bones do
		heads[b[1]] = b[3]
		local base = if b[2] then world[b[2]] * CF.new(b[3] - heads[b[2]]) else CF.new(b[3])
		world[b[1]] = base * pose[b[1]]
	end
	local f = roblox.Instance.new("Folder")
	for _, p in model:GetChildren() do
		local w = p:IsA("BasePart") and p:FindFirstChildOfClass("Weld")
		if w then
			p.CFrame = world[string.sub(w.Part0.Name, 3)] * w.C0
			p.Parent = f
		end
	end
	out[name] = Scene.of(f)
	local bodyCF = world.body * CF.new(heads.body * -1)
	out[name .. "_body"] = { bodyCF:GetComponents() }
	out[name .. "_head"] = { world.head:GetComponents() }
	return bones
end
camel("CamelStrain", "Walk", 6, { neck1 = { 6, 0, 0 }, neck2 = { 4, -14, 0 }, head = { 6, -16, 6 }, jaw = { -14, 0, 0 }, ["ear.L"] = { 0, 0, 20 }, ["ear.R"] = { 0, 0, -20 } })
camel("CamelRest", "Rest", 0, { head = { 2, 0, 0 } })
camel("CamelStand", "Walk", 0, { neck2 = { 8, 0, 0 }, head = { 0, 0, 0 }, jaw = { -16, 0, 0 }, ["ear.L"] = { 0, 0, 25 }, ["ear.R"] = { 0, 0, -25 } })
camel("CamelRun", "Gallop", 6, {})

for _, it in Items.LIST do
	out["Item_" .. it.id] = Scene.of(Items.build(it.id, { anchored = true }))
end

local kit = {}
for _, e in Region.props() do
	kit[e.name] = e.k
end
for _, n in string.split("House_1,Cactus_1,Cactus_2,Cactus_3,Wreck_1,Rock_2,Bush_2,Skull_1,Chest,Hamlet_1", ",") do
	if kit[n] then
		local f = roblox.Instance.new("Folder")
		Kit.build(kit[n], f, CF.new(), nil, n)
		out[n] = Scene.of(f)
	else
		print("no", n)
	end
end

local CampModels = require("../../src/shared/CampModels")
out.Fire = Scene.of(CampModels.fire(CF.new(), 7))
out.Tent = Scene.of(CampModels.tent(CF.new()))

local Enemies = load("src/shared/Enemies.luau")
local JackalRig = load("src/shared/JackalRig.luau", {
	script = { Parent = { Enemies = "Enemies" } },
	require = function()
		return Enemies
	end,
	Random = { new = function()
		return { NextNumber = function()
			return 0.5
		end }
	end },
})
local function jackal(name, tf)
	local m = JackalRig.build(CF.new(0, Enemies.JACKAL_FEET, 0))
	local done, joints, names = { [m:FindFirstChild("HumanoidRootPart")] = true }, {}, {}
	for _, d in m:GetDescendants() do
		if d:IsA("Motor6D") or d:IsA("Weld") then
			table.insert(joints, d)
			if d:IsA("Motor6D") then
				table.insert(names, d.Name)
			end
		end
	end
	print("jackal joints", table.concat(names, " "))
	local moved = true
	while moved do
		moved = false
		for _, j in joints do
			if done[j.Part0] and not done[j.Part1] then
				local t = j:IsA("Motor6D") and tf[j.Name] and deg(tf[j.Name]) or CF.new()
				local c1 = j:IsA("Motor6D") and j.C1 or CF.new()
				j.Part1.CFrame = j.Part0.CFrame * j.C0 * t * c1:Inverse()
				done[j.Part1] = true
				moved = true
			end
		end
	end
	m:FindFirstChild("HumanoidRootPart"):Destroy()
	out[name] = Scene.of(m)
end
jackal("Jackal", { Jaw = { -32, 0, 0 }, Head = { 6, 0, 0 }, LegFL = { 18, 0, 0 }, LegBR = { -18, 0, 0 } })
jackal("JackalRun", { Jaw = { -28, 0, 0 }, LegFL = { 40, 0, 0 }, LegFR = { 31, 0, 0 }, LegBL = { -34, 0, 0 }, LegBR = { -43, 0, 0 } })

fs.writeFile(process.args[1], serde.encode("json", out))
for k, v in out do
	if string.sub(k, 1, 5) ~= "Item_" then
		print(k, #v)
	end
end
