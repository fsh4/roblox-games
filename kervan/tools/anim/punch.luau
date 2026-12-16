-- Builds the player's own punch clips (8d2) as R15 KeyframeSequences and saves them as .rbxm for Open Cloud:
-- punch1 a right jab (guard, drive the fist out with a torso turn, snap back), punch2 a left hook (wind out to the
-- side, swing across, recover). Upper body only, Action priority, so the legs keep walking under it.
-- lune run tools/anim/punch.luau <outDir>
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local process = require("@lune/process")

local Instance, CFrame, Enum = roblox.Instance, roblox.CFrame, roblox.Enum
local rad = math.rad

local out = process.args[1] or "build"

local CHAIN = {
	LowerTorso = "HumanoidRootPart",
	UpperTorso = "LowerTorso",
	Head = "UpperTorso",
	RightUpperArm = "UpperTorso",
	RightLowerArm = "RightUpperArm",
	RightHand = "RightLowerArm",
	LeftUpperArm = "UpperTorso",
	LeftLowerArm = "LeftUpperArm",
	LeftHand = "LeftLowerArm",
}

local function rot(x, y, z)
	return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0))
end

-- one keyframe: { t, { Part = CFrame } }
local function keyframe(t, poses, easing)
	local kf = Instance.new("Keyframe")
	kf.Time = t
	local made = {}
	local function pose(name)
		if made[name] then
			return made[name]
		end
		local p = Instance.new("Pose")
		p.Name = name
		p.Weight = if name == "HumanoidRootPart" then 0 else 1
		p.CFrame = poses[name] or CFrame.new()
		p.EasingStyle = easing or Enum.PoseEasingStyle.Cubic
		p.EasingDirection = Enum.PoseEasingDirection.Out
		local parent = CHAIN[name]
		p.Parent = if parent then pose(parent) else kf
		made[name] = p
		return p
	end
	for name in poses do
		pose(name)
	end
	return kf
end

local function sequence(name, frames)
	local ks = Instance.new("KeyframeSequence")
	ks.Name = name
	ks.Loop = false
	ks.Priority = Enum.AnimationPriority.Action
	for _, f in frames do
		keyframe(f[1], f[2], f[3]).Parent = ks
	end
	return ks
end

local GUARD = {
	UpperTorso = rot(0, 0, 0),
	RightUpperArm = rot(55, 0, 10),
	RightLowerArm = rot(95, 0, 0),
	LeftUpperArm = rot(60, 0, -12),
	LeftLowerArm = rot(100, 0, 0),
	Head = rot(-6, 0, 0),
}

local function with(base, over)
	local t = {}
	for k, v in base do
		t[k] = v
	end
	for k, v in over do
		t[k] = v
	end
	return t
end

local jab = sequence("KervanPunch1", {
	{ 0, GUARD },
	{ 0.06, with(GUARD, { UpperTorso = rot(0, -12, 0), RightUpperArm = rot(45, 0, 14), RightLowerArm = rot(110, 0, 0) }) },
	{ 0.16, with(GUARD, { LowerTorso = rot(-6, 8, 0), UpperTorso = rot(-4, 26, 0), RightUpperArm = rot(92, -12, 0), RightLowerArm = rot(4, 0, 0), RightHand = rot(0, 0, 0), Head = rot(-4, -18, 0) }), Enum.PoseEasingStyle.Linear },
	{ 0.24, with(GUARD, { LowerTorso = rot(-6, 8, 0), UpperTorso = rot(-4, 24, 0), RightUpperArm = rot(90, -10, 0), RightLowerArm = rot(8, 0, 0), Head = rot(-4, -16, 0) }) },
	{ 0.46, GUARD },
	{ 0.6, {} },
})

local hook = sequence("KervanPunch2", {
	{ 0, GUARD },
	{ 0.08, with(GUARD, { UpperTorso = rot(0, 22, 0), LeftUpperArm = rot(70, 0, -55), LeftLowerArm = rot(80, 0, 0) }) },
	{ 0.2, with(GUARD, { LowerTorso = rot(-5, -10, 0), UpperTorso = rot(-4, -32, 0), LeftUpperArm = rot(88, 0, -20), LeftLowerArm = rot(75, -20, 0), Head = rot(-4, 20, 0) }), Enum.PoseEasingStyle.Linear },
	{ 0.28, with(GUARD, { LowerTorso = rot(-5, -10, 0), UpperTorso = rot(-4, -30, 0), LeftUpperArm = rot(86, 0, -16), LeftLowerArm = rot(78, -18, 0), Head = rot(-4, 18, 0) }) },
	{ 0.5, GUARD },
	{ 0.64, {} },
})

fs.writeDir(out)
for _, ks in { jab, hook } do
	fs.writeFile(out .. "/" .. ks.Name .. ".rbxm", roblox.serializeModel({ ks }))
	print("wrote " .. out .. "/" .. ks.Name .. ".rbxm")
end
