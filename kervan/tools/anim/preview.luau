-- Stick-figure preview of the combat clips: forward kinematics on a standard R15 block rig at a few times per clip,
-- written as JSON (each frame a list of 3D segments) for preview.js to draw from the side, the front and above.
-- lune run tools/anim/preview.luau <out.json> [clipKey...]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Clip = require("./Clip")
local Clips = require("./CombatClips")
local clipKey: string? = nil

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local V = Vector3.new

local PIVOT = {
	LowerTorso = V(0, -1, 0),
	UpperTorso = V(0, -0.6, 0),
	Head = V(0, 1.0, 0),
	RightUpperArm = V(1.25, 0.8, 0),
	RightLowerArm = V(1.25, -0.15, 0),
	RightHand = V(1.25, -1.0, 0),
	LeftUpperArm = V(-1.25, 0.8, 0),
	LeftLowerArm = V(-1.25, -0.15, 0),
	LeftHand = V(-1.25, -1.0, 0),
	RightUpperLeg = V(0.5, -1.0, 0),
	RightLowerLeg = V(0.5, -2.1, 0),
	RightFoot = V(0.5, -3.0, 0),
	LeftUpperLeg = V(-0.5, -1.0, 0),
	LeftLowerLeg = V(-0.5, -2.1, 0),
	LeftFoot = V(-0.5, -3.0, 0),
}
local ORDER = { "LowerTorso", "UpperTorso", "Head", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot" }
local TIP = { Head = V(0, 1.2, 0), RightHand = V(0, -0.35, 0), LeftHand = V(0, -0.35, 0), RightFoot = V(0, -0.2, -0.6), LeftFoot = V(0, -0.2, -0.6) }
local CHILD = { LowerTorso = "UpperTorso", UpperTorso = "Head", RightUpperArm = "RightLowerArm", RightLowerArm = "RightHand", LeftUpperArm = "LeftLowerArm", LeftLowerArm = "LeftHand", RightUpperLeg = "RightLowerLeg", RightLowerLeg = "RightFoot", LeftUpperLeg = "LeftLowerLeg", LeftLowerLeg = "LeftFoot" }

local function pose(sample)
	local world = { HumanoidRootPart = CFrame.new() }
	local segs = {}
	for _, name in ORDER do
		local parent = Clip.CHAIN[name]
		local pp = if parent == "HumanoidRootPart" then V(0, 0, 0) else PIVOT[parent]
		local v = sample[name] or { 0, 0, 0 }
		world[name] = world[parent] * CFrame.new(PIVOT[name] - pp) * Clip.cframe(CFrame, v)
		local a = world[name].Position
		local endRel = if CHILD[name] then PIVOT[CHILD[name]] - PIVOT[name] else TIP[name]
		if endRel then
			local b = world[name] * endRel
			table.insert(segs, { a.X, a.Y, a.Z, b.X, b.Y, b.Z, if string.find(name, "^Right") then "r" elseif string.find(name, "^Left") then "l" else "c" })
		end
	end
	local hand = world.RightHand * CFrame.new(0, -0.35, 0)
	local axis = if (string.find(clipKey or "", "Gun")) then V(0, -1, 0) else V(0, 0, -1)
	local tip = hand * (axis * 3.2)
	local h = hand.Position
	table.insert(segs, { h.X, h.Y, h.Z, tip.X, tip.Y, tip.Z, "w" })
	-- hips line and shoulders line
	local function line(a, b, c)
		local p, q = world[a].Position, world[b].Position
		table.insert(segs, { p.X, p.Y, p.Z, q.X, q.Y, q.Z, c })
	end
	line("RightUpperArm", "LeftUpperArm", "c")
	line("RightUpperLeg", "LeftUpperLeg", "c")
	return segs
end

local keys = { table.unpack(process.args, 2) }
if #keys == 0 then
	keys = Clips.ORDER
end
local out = {}
for _, key in keys do
	clipKey = key
	local clip = Clips[key]
	local last = clip.frames[#clip.frames][1]
	local frames = {}
	local times = {}
	for _, f in clip.frames do
		table.insert(times, f[1])
	end
	for _, t in times do
		table.insert(frames, { t = t, segs = pose(Clip.sample(clip, t)) })
	end
	table.insert(out, { name = key, length = last, frames = frames })
end
fs.writeFile(process.args[1], serde.encode("json", out))
