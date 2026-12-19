-- Preview of the v40 holds: a boxy R15 body posed with the real joint offsets and what it holds, placed with the same
-- maths as Controllers/HeldController. lune run tools/creatures/scene_hold.luau out.json, then tools/preview/shoot.js
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Scene = require("../../map/lib/Scene")
local Items = require("../../src/shared/Items")
local HoldPose = require("../../src/shared/Creatures/HoldPose")
local HoldGrip = require("../../src/shared/HoldGrip")
local CF, V3 = roblox.CFrame, roblox.Vector3

local world = roblox.Instance.new("Folder")
world.Name = "world"
local function box(name, size, cf, color, shape)
	local p = roblox.Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.Color = color
	if shape then
		p.Shape = shape
	end
	p.Parent = world
	return p
end
local ground = box("Ground", V3.new(200, 1, 60), CF.new(0, -0.5, 0), roblox.Color3.fromRGB(228, 180, 116))

local SKIN = roblox.Color3.fromRGB(240, 190, 140)
local SHIRT = roblox.Color3.fromRGB(230, 230, 230)
local PANTS = roblox.Color3.fromRGB(96, 90, 86)

-- joint data read from a real R15 rig
local J = {
	Shoulder = { c0 = V3.new(0.97, 0.60, 0), c1 = V3.new(-0.5, 0.42, 0) },
	Elbow = { c0 = V3.new(0, -0.36, 0), c1 = V3.new(0, 0.27, 0) },
	Wrist = { c0 = V3.new(0, -0.53, 0), c1 = V3.new(0, 0.13, 0) },
}
local function mirror(v, side)
	return V3.new(v.X * side, v.Y, v.Z)
end

-- HoldPose builds its CFrames with the game's global; here the same angles by hand
local function absolute(pose, joint)
	local a = HoldPose.OVERRIDE[pose] and HoldPose.ARMS[joint] and HoldPose.POSES[pose][joint]
	if not a then
		return CF.new()
	end
	return CF.Angles(math.rad(a[1]), math.rad(a[2]), math.rad(a[3]))
end

local function arm(torso, side, pose, joints)
	local sh = absolute(pose, side == 1 and "RightShoulder" or "LeftShoulder")
	local el = absolute(pose, side == 1 and "RightElbow" or "LeftElbow")
	local upper = torso * CF.new(mirror(J.Shoulder.c0, side)) * sh * CF.new(mirror(J.Shoulder.c1, side) * -1)
	local lower = upper * CF.new(J.Elbow.c0) * el * CF.new(J.Elbow.c1 * -1)
	local hand = lower * CF.new(J.Wrist.c0) * CF.new(J.Wrist.c1 * -1)
	box("UpperArm", V3.new(1, 1.24, 1), upper, SHIRT)
	box("LowerArm", V3.new(1, 1.12, 1), lower, SKIN)
	box("Hand", V3.new(0.98, 0.32, 1.03), hand, SKIN)
	return hand
end

local function figure(at: CFrame, pose: string, id: string)
	local torso = at * CF.new(0, 3.5, 0)
	box("UpperTorso", V3.new(1.94, 1.7, 1), torso, SHIRT)
	box("LowerTorso", V3.new(1.94, 0.4, 1), torso * CF.new(0, -1.05, 0), PANTS)
	box("Head", V3.new(1.16, 1.18, 1.16), torso * CF.new(0, 1.45, 0), SKIN)
	box("LegR", V3.new(1, 2.0, 1), torso * CF.new(0.5, -2.3, 0), PANTS)
	box("LegL", V3.new(1, 2.0, 1), torso * CF.new(-0.5, -2.3, 0), PANTS)
	local hand = arm(torso, 1, pose, true)
	local left = arm(torso, -1, pose, true)
	local it = Items.BY_ID[id]
	local m = Items.build(id, { anchored = true, hand = true })
	local lo, hi = math.huge, -math.huge
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			lo = math.min(lo, p.CFrame.Position.Y - p.Size.Y / 2)
			hi = math.max(hi, p.CFrame.Position.Y + p.Size.Y / 2)
		end
	end
	local g = HoldGrip.of(it.shape)
	local sc = g.scale or 1
	local size = V3.new(1, (hi - lo) * sc, 1)
	local pivot
	if g.drum then
		local d = HoldGrip.DRUM_AT
		pivot = torso * CF.new(d.x, d.y, d.z) * CF.Angles(0, math.rad(d.yaw), 0) * CF.Angles(math.rad(d.pitch), 0, 0)
	else
		local fist = (hand * CF.new(0, -0.12, 0)).Position
		local rot = torso.Rotation * CF.Angles(-math.rad(g.pitch), 0, 0)
		pivot = CF.new(fist - rot * V3.new(0, g.grip * size.Y, 0)) * rot
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			local c = p.CFrame
			p.Size = p.Size * sc
			p.CFrame = pivot * (c.Rotation + c.Position * sc)
		end
	end
	m.Parent = world
end

local list = {
	{ "HoldItem", "Hourglass" },
	{ "HoldLamp", "OilLamp" },
	{ "HoldWhip", "Whip" },
	{ "HoldTorch", "Torch" },
	{ "HoldItem", "GoldCup" },
	{ "Drum", "Darbuka" },
	{ "HoldItem", "GoldSkin" },
	{ "HoldWhip", "Shovel" },
}
for i, e in list do
	figure(CF.new(-24 + (i - 1) * 7, 0, 0) * CF.Angles(0, math.rad(-25), 0), e[1], e[2])
end
fs.writeFile(process.args[1] or "build/hold.json", serde.encode("json", { world = Scene.of(world) }))
print("parts", Scene.count(world))
