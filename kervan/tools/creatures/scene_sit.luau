-- Preview of the v44 sitting poses (Shared/Creatures/SitPose) on a boxy R15 body: the four carpet spots and the
-- podium rider. lune run tools/creatures/scene_sit.luau out.json, then tools/preview/shoot.js
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Scene = require("../../map/lib/Scene")
local SitPose = require("../../src/shared/Creatures/SitPose")
local CF, V3 = roblox.CFrame, roblox.Vector3

local world = roblox.Instance.new("Folder")
world.Name = "world"
local function box(name, size, cf, color)
	local p = roblox.Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.Color = color
	p.Parent = world
	return p
end
box("Ground", V3.new(80, 1, 40), CF.new(0, -0.5, 0), roblox.Color3.fromRGB(228, 180, 116))

local SKIN = roblox.Color3.fromRGB(240, 190, 140)
local SHIRT = roblox.Color3.fromRGB(70, 120, 200)
local PANTS = roblox.Color3.fromRGB(96, 90, 86)
local HIP = 2

local function ang(pose, name)
	local a = pose[name]
	if not a then
		return CF.new()
	end
	return CF.Angles(math.rad(a[1]), math.rad(a[2]), math.rad(a[3]))
end

local function figure(at: CFrame, pose)
	local lower = at * CF.new(0, 2.4 - pose.drop * HIP, 0)
	box("LowerTorso", V3.new(1.94, 0.4, 1), lower, PANTS)
	local upper = lower * CF.new(0, 0.2, 0) * ang(pose, "Waist") * CF.new(0, 0.85, 0)
	box("UpperTorso", V3.new(1.94, 1.7, 1), upper, SHIRT)
	local head = upper * CF.new(0, 0.85, 0) * ang(pose, "Neck") * CF.new(0, 0.6, 0)
	box("Head", V3.new(1.16, 1.18, 1.16), head, SKIN)
	box("Face", V3.new(0.6, 0.3, 0.1), head * CF.new(0, 0.1, -0.6), roblox.Color3.fromRGB(40, 30, 30))
	for _, side in { 1, -1 } do
		local s = if side == 1 then "Right" else "Left"
		local thigh = lower * CF.new(0.5 * side, -0.2, 0) * ang(pose, s .. "Hip") * CF.new(0, -0.55, 0)
		box("UpperLeg", V3.new(0.9, 1.1, 0.9), thigh, PANTS)
		local shin = thigh * CF.new(0, -0.55, 0) * ang(pose, s .. "Knee") * CF.new(0, -0.55, 0)
		box("LowerLeg", V3.new(0.85, 1.1, 0.85), shin, PANTS)
		box("Foot", V3.new(0.85, 0.3, 1.1), shin * CF.new(0, -0.7, -0.15), roblox.Color3.fromRGB(60, 40, 30))
		local arm = upper * CF.new(0.97 * side, 0.6, 0) * ang(pose, s .. "Shoulder") * CF.new(0, -0.55, 0)
		box("UpperArm", V3.new(0.9, 1.1, 0.9), arm, SHIRT)
		local fore = arm * CF.new(0, -0.55, 0) * ang(pose, s .. "Elbow") * CF.new(0, -0.55, 0)
		box("LowerArm", V3.new(0.85, 1.1, 0.85), fore, SKIN)
	end
end

for i, pose in SitPose.CARPET do
	figure(CF.new(-15 + (i - 1) * 6, 0, 0) * CF.Angles(0, math.rad(-35), 0), pose)
end
box("Saddle", V3.new(1.6, 2.1, 3), CF.new(11, 1.05, 0), roblox.Color3.fromRGB(180, 120, 60))
local ride = table.clone(SitPose.RIDE)
for k, v in SitPose.WAVE do
	ride[k] = v
end
figure(CF.new(11, 0.1, 0) * CF.Angles(0, math.rad(-35), 0), ride)
fs.writeFile(process.args[1] or "build/sit.json", serde.encode("json", { world = Scene.of(world) }))
print("parts", Scene.count(world))
