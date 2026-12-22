--!strict
export type Pose = { RS: CFrame, LS: CFrame, RH: CFrame, LH: CFrame, Neck: CFrame, Root: CFrame }

local Pose = {}
local sin, cos = math.sin, math.cos
local A = CFrame.Angles
local one = CFrame.new()

local function make(rsX: number, rsZ: number, lsX: number, lsZ: number, rh: number, lh: number, spread: number, neck: number?): Pose
	return { RS = A(rsX, 0, rsZ), LS = A(lsX, 0, -lsZ), RH = A(spread, 0, rh), LH = A(-spread, 0, -lh), Neck = A(neck or 0, 0, 0), Root = one }
end

function Pose.hang(t: number, force: number): Pose
	local k = t * 21
	local a = 0.2 + 0.3 * force
	return make(-0.3, 3.05 + sin(k * 0.5) * 0.05, 0.3, 3.05 - sin(k * 0.5) * 0.05, sin(k) * a, -sin(k) * a, 0.1 + 0.08 * sin(k * 0.7), -0.35 + sin(t * 9) * 0.1)
end

function Pose.brace(t: number): Pose
	local pose = make(0, 1.5 + sin(t * 40) * 0.03, 0, 1.5 - sin(t * 40) * 0.03, 0.45, -0.35, 0.12, 0.1)
	pose.RS, pose.LS = A(0, 0.42, 0) * pose.RS, A(0, -0.42, 0) * pose.LS
	return pose
end

function Pose.leap(t: number): Pose
	local k = math.clamp(t, 0, 1)
	local tuck = sin(k * math.pi)
	return make(0.2, 2.6 - tuck * 1.2, -0.2, 2.6 - tuck * 1.2, 1.5 * tuck, 1.2 * tuck, 0.12, 0.2)
end

function Pose.flail(t: number): Pose
	return make(0.9 + sin(t * 23) * 0.7, 1.4 + sin(t * 27) * 1.2, -0.9 + sin(t * 21) * 0.7, 1.4 + cos(t * 25) * 1.2, sin(t * 26) * 0.9, cos(t * 22) * 0.9, 0.3, sin(t * 19) * 0.3)
end

function Pose.splat(): Pose
	return make(1.5, 0.25, -1.5, 0.25, 0.05, -0.05, 0.5, 0.1)
end

function Pose.sit(t: number): Pose
	return make(0.35, -0.5, -0.35, -0.5, 1.45, 1.5, 0.22, 0.15 + sin(t * 3) * 0.1)
end

function Pose.cheer(t: number): Pose
	return make(0.3 + sin(t * 9) * 0.15, 2.9, -0.3 - sin(t * 9) * 0.15, 2.9, 0.1, -0.1, 0.1, 0.15)
end

local flip = CFrame.fromMatrix(Vector3.zero, Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 1, 0))
local right, left = A(0, math.pi / 2, 0), A(0, -math.pi / 2, 0)

local rig = {
	{ "Right Arm", "RS", CFrame.new(1, 0.5, 0) * right, (CFrame.new(-0.5, 0.5, 0) * right):Inverse() },
	{ "Left Arm", "LS", CFrame.new(-1, 0.5, 0) * left, (CFrame.new(0.5, 0.5, 0) * left):Inverse() },
	{ "Right Leg", "RH", CFrame.new(1, -1, 0) * right, (CFrame.new(0.5, 1, 0) * right):Inverse() },
	{ "Left Leg", "LH", CFrame.new(-1, -1, 0) * left, (CFrame.new(-0.5, 1, 0) * left):Inverse() },
	{ "Head", "Neck", CFrame.new(0, 1, 0) * flip, (CFrame.new(0, -0.5, 0) * flip):Inverse() },
}
Pose.Rig = rig

local motors = {
	["Right Shoulder"] = "RS",
	["Left Shoulder"] = "LS",
	["Right Hip"] = "RH",
	["Left Hip"] = "LH",
	["Neck"] = "Neck",
	["RootJoint"] = "Root",
}

function Pose.joints(character: Model): { [string]: Motor6D }
	local found = {}
	for _, item in character:GetDescendants() do
		if item:IsA("Motor6D") and motors[item.Name] then
			found[motors[item.Name]] = item
		end
	end
	return found
end

function Pose.apply(joints: { [string]: Motor6D }, pose: Pose)
	for key, joint in joints do
		joint.Transform = (pose :: any)[key]
	end
end

return Pose
