--!strict
export type Pose = { [string]: CFrame }
type Joint = { Name: string, Part: string, From: string, C0: CFrame, C1: CFrame }

local Pose = {}
local sin, cos, max = math.sin, math.cos, math.max
local A = CFrame.Angles
local one = CFrame.new()

local rows: { { any } } = {
	{ "Root", "LowerTorso", "HumanoidRootPart", 0, -1, 0, 0, -0.2, 0 },
	{ "Waist", "UpperTorso", "LowerTorso", 0, 0.2, 0, 0, -0.8, 0 },
	{ "Neck", "Head", "UpperTorso", 0, 0.8, 0, 0, -0.586, 0 },
	{ "RightShoulder", "RightUpperArm", "UpperTorso", 1, 0.563, 0, -0.5, 0.394, 0 },
	{ "RightElbow", "RightLowerArm", "RightUpperArm", 0, -0.334, 0, 0, 0.259, 0 },
	{ "RightWrist", "RightHand", "RightLowerArm", 0, -0.501, 0, 0, 0.125, 0 },
	{ "LeftShoulder", "LeftUpperArm", "UpperTorso", -1, 0.563, 0, 0.5, 0.394, 0 },
	{ "LeftElbow", "LeftLowerArm", "LeftUpperArm", 0, -0.334, 0, 0, 0.259, 0 },
	{ "LeftWrist", "LeftHand", "LeftLowerArm", 0, -0.501, 0, 0, 0.125, 0 },
	{ "RightHip", "RightUpperLeg", "LowerTorso", 0.5, -0.2, 0, 0, 0.421, 0 },
	{ "RightKnee", "RightLowerLeg", "RightUpperLeg", 0, -0.401, 0, 0, 0.379, 0 },
	{ "RightAnkle", "RightFoot", "RightLowerLeg", 0, -0.547, 0, 0, 0.102, 0 },
	{ "LeftHip", "LeftUpperLeg", "LowerTorso", -0.5, -0.2, 0, 0, 0.421, 0 },
	{ "LeftKnee", "LeftLowerLeg", "LeftUpperLeg", 0, -0.401, 0, 0, 0.379, 0 },
	{ "LeftAnkle", "LeftFoot", "LeftLowerLeg", 0, -0.547, 0, 0, 0.102, 0 },
}
local rig: { Joint } = {}
local names: { [string]: boolean } = {}
for _, r in rows do
	table.insert(rig, { Name = r[1], Part = r[2], From = r[3], C0 = CFrame.new(r[4], r[5], r[6]), C1 = CFrame.new(-r[7], -r[8], -r[9]) })
	names[r[1]] = true
end
Pose.Rig = rig

type Arm = { Swing: number, Out: number, Yaw: number?, Bend: number?, Tilt: number?, Wrist: number? }
type Leg = { Swing: number, Out: number, Knee: number?, Toe: number? }

local function arm(pose: Pose, side: string, m: number, o: Arm)
	pose[side .. "Shoulder"] = A(0, (o.Yaw or 0) * m, 0) * A(0, 0, o.Out * m) * A(o.Swing, 0, 0)
	pose[side .. "Elbow"] = A(o.Bend or 0, 0, -(o.Tilt or 0) * m)
	pose[side .. "Wrist"] = A(o.Wrist or 0, 0, 0)
end

local function leg(pose: Pose, side: string, m: number, o: Leg)
	pose[side .. "Hip"] = A(0, 0, o.Out * m) * A(o.Swing, 0, 0)
	pose[side .. "Knee"] = A(-(o.Knee or 0), 0, 0)
	pose[side .. "Ankle"] = A(o.Toe or 0, 0, 0)
end

local function make(waist: CFrame, neck: CFrame, ra: Arm, la: Arm, rl: Leg, ll: Leg): Pose
	local pose: Pose = { Root = one, Waist = waist, Neck = neck }
	arm(pose, "Right", 1, ra)
	arm(pose, "Left", -1, la)
	leg(pose, "Right", 1, rl)
	leg(pose, "Left", -1, ll)
	return pose
end

function Pose.hang(t: number, force: number): Pose
	local k = t * 17
	local a = 0.16 + 0.26 * force
	local jolt = max(0, sin(k * 0.5)) * 0.12 * force
	local pull = 0.1 + jolt
	local r, l = sin(k), sin(k + math.pi)
	return make(
		A(-0.1 + sin(k * 0.5) * 0.07 * force, sin(k * 0.5) * 0.08, sin(k * 0.5) * 0.05),
		A(0.62 + sin(t * 9) * 0.07, sin(t * 5.3) * 0.12, 0),
		{ Swing = 2.78, Out = 0.5, Bend = pull, Tilt = 0.22 },
		{ Swing = 2.78, Out = 0.5, Bend = pull + 0.06, Tilt = 0.22 },
		{ Swing = -0.12 + r * a, Out = 0.1 + 0.05 * sin(k * 0.7), Knee = 0.2 + max(0, sin(k - 1.2)) * (0.4 + 0.5 * force), Toe = -0.75 },
		{ Swing = -0.12 + l * a, Out = 0.1 - 0.05 * sin(k * 0.7), Knee = 0.2 + max(0, sin(k - 1.2 + math.pi)) * (0.4 + 0.5 * force), Toe = -0.75 }
	)
end

function Pose.brace(t: number): Pose
	local s = sin(t * 38) * 0.02
	return make(
		A(0.1, 0, 0),
		A(-0.02, 0, 0),
		{ Swing = 1.42 + s, Out = 0, Yaw = 0.5, Bend = 0.22 },
		{ Swing = 1.42 - s, Out = 0, Yaw = 0.5, Bend = 0.22 },
		{ Swing = 0.75, Out = 0.12, Knee = 0.8, Toe = 0.05 },
		{ Swing = 0.05, Out = 0.16, Knee = 0.55, Toe = 0.5 }
	)
end

function Pose.ready(t: number, x: number): Pose
	local b = sin(t * 5) * 0.03
	return make(
		A(0.02 + b, -x * 0.24, -x * 0.08),
		A(-0.16 - b, -x * 0.6, 0),
		{ Swing = 1.3 + b, Out = -0.12, Yaw = 0.35, Bend = 0.34, Wrist = 0.4 },
		{ Swing = 1.3 - b, Out = -0.12, Yaw = 0.35, Bend = 0.34, Wrist = 0.4 },
		{ Swing = 0.8, Out = -0.06, Knee = 0.95, Toe = 0.12 },
		{ Swing = 0.1, Out = -0.06, Knee = 0.7, Toe = 0.55 }
	)
end

function Pose.leap(t: number): Pose
	local k = math.clamp(t, 0, 1)
	local tuck = sin(k * math.pi) ^ 0.8
	local reach = max(0, k * 2.4 - 1.4)
	return make(
		A(-0.55 * tuck, 0, 0),
		A(0.3 - 0.8 * tuck + 0.3 * reach, 0, 0),
		{ Swing = 2.7 - 1.75 * tuck, Out = 0.35 * (1 - tuck), Bend = 0.1 + 0.95 * tuck, Tilt = 0.1 },
		{ Swing = 2.7 - 1.75 * tuck, Out = 0.35 * (1 - tuck), Bend = 0.1 + 0.95 * tuck, Tilt = 0.1 },
		{ Swing = 1.95 * tuck - 0.15, Out = 0.05, Knee = 2.15 * tuck + 0.15, Toe = -0.4 },
		{ Swing = 1.8 * tuck - 0.1, Out = 0.05, Knee = 2.05 * tuck + 0.1, Toe = -0.4 }
	)
end

function Pose.flail(t: number): Pose
	return make(
		A(sin(t * 11) * 0.25, sin(t * 9) * 0.3, sin(t * 13) * 0.15),
		A(sin(t * 17) * 0.3, cos(t * 13) * 0.4, 0),
		{ Swing = 1.4 + sin(t * 19) * 1.3, Out = -0.7 + sin(t * 23) * 0.5, Bend = 0.5 + sin(t * 27) * 0.5 },
		{ Swing = 1.4 + cos(t * 21) * 1.3, Out = -0.7 + cos(t * 25) * 0.5, Bend = 0.5 + cos(t * 24) * 0.5 },
		{ Swing = 0.4 + sin(t * 20) * 0.9, Out = -0.25, Knee = 0.7 + sin(t * 26) * 0.6, Toe = -0.3 },
		{ Swing = 0.4 + cos(t * 18) * 0.9, Out = -0.25, Knee = 0.7 + cos(t * 22) * 0.6, Toe = -0.3 }
	)
end

function Pose.splat(): Pose
	return make(
		A(0.05, 0, 0),
		A(0.5, 0.5, 0),
		{ Swing = 0.1, Out = -2.1, Bend = 0.15, Tilt = 0.5 },
		{ Swing = 0.1, Out = -1.7, Bend = 0.15, Tilt = 0.6 },
		{ Swing = 0, Out = -0.32, Knee = 0.7, Toe = -0.6 },
		{ Swing = 0, Out = -0.5, Knee = 0.12, Toe = -0.8 }
	)
end

function Pose.heave(k: number, t: number): Pose
	local s = sin(t * 5) * 0.03
	return make(
		A(-0.3 + k * 0.55 + s, 0, 0),
		A(0.2 - k * 0.1, 0, 0),
		{ Swing = 1.15 + k * 0.1, Out = -0.05, Yaw = 0.42, Bend = 0.75 - k * 0.6 },
		{ Swing = 1.15 + k * 0.1, Out = -0.05, Yaw = 0.42, Bend = 0.75 - k * 0.6 },
		{ Swing = 0.55 + k * 0.45, Out = -0.12, Knee = 0.7 - k * 0.4, Toe = 0.15 - k * 0.05 },
		{ Swing = -0.1 + k * 0.4, Out = -0.12, Knee = 0.6 + k * 0.25, Toe = 0.45 }
	)
end

function Pose.sit(t: number): Pose
	local dizzy = sin(t * 3)
	return make(
		A(-0.12, 0, dizzy * 0.08),
		A(-0.12 + sin(t * 2.2) * 0.08, 0, dizzy * 0.22),
		{ Swing = -0.62, Out = -0.35, Bend = 0.12, Wrist = 0.5 },
		{ Swing = -0.62, Out = -0.35, Bend = 0.12, Wrist = 0.5 },
		{ Swing = 1.62, Out = -0.24, Knee = 0.35, Toe = 0.2 },
		{ Swing = 1.5, Out = -0.3, Knee = 0.08, Toe = 0.15 }
	)
end

function Pose.drive(t: number, way: number): Pose
	local shake = sin(t * 23) * 0.02
	return make(
		A(-0.06, 0, -way * 0.12),
		A(0.04 + shake, -way * 0.3, 0),
		{ Swing = 0.92 - way * 0.16, Out = -0.12, Bend = 0.62 + shake },
		{ Swing = 0.92 + way * 0.16, Out = -0.12, Bend = 0.62 - shake },
		{ Swing = 1.5, Out = -0.06, Knee = 0.3, Toe = 0.1 },
		{ Swing = 1.5, Out = -0.06, Knee = 0.3, Toe = 0.1 }
	)
end

function Pose.eager(t: number): Pose
	local b = sin(t * 9)
	return make(
		A(-0.32, 0, b * 0.05),
		A(0.12, 0, -b * 0.07),
		{ Swing = 0.95 + b * 0.12, Out = -0.05, Yaw = 0.5, Bend = 1.25, Wrist = 0.2 },
		{ Swing = 0.95 - b * 0.12, Out = -0.05, Yaw = 0.5, Bend = 1.25, Wrist = 0.2 },
		{ Swing = 0.34, Out = -0.12, Knee = 0.62, Toe = 0.28 },
		{ Swing = 0.34, Out = -0.12, Knee = 0.62, Toe = 0.28 }
	)
end

function Pose.cheer(t: number): Pose
	local b = math.abs(sin(t * 8))
	return make(
		A(0.1, 0, sin(t * 4) * 0.06),
		A(0.22, 0, sin(t * 4) * 0.1),
		{ Swing = 2.95, Out = -0.3 + b * 0.18, Bend = 0.35 * (1 - b), Tilt = 0.2 },
		{ Swing = 2.95, Out = -0.3 + b * 0.18, Bend = 0.35 * (1 - b), Tilt = 0.2 },
		{ Swing = 0.22 * (1 - b), Out = -0.1, Knee = 0.44 * (1 - b), Toe = 0.22 * (1 - b) },
		{ Swing = 0.22 * (1 - b), Out = -0.1, Knee = 0.44 * (1 - b), Toe = 0.22 * (1 - b) }
	)
end

function Pose.toss(k: number): Pose
	local wind = sin(math.clamp(k / 0.4, 0, 1) * math.pi / 2)
	local fling = sin(math.clamp((k - 0.4) / 0.3, 0, 1) * math.pi / 2)
	return make(
		A(0.2 * wind - 0.4 * fling, 0.5 * wind - 0.9 * fling, 0),
		A(0.5, -0.3 * wind + 0.4 * fling, 0),
		{ Swing = 2.6 + 1.1 * wind - 2 * fling, Out = -0.2, Bend = 1.4 * wind - 1.3 * fling, Tilt = 0.1 },
		{ Swing = 2.78, Out = 0.5, Bend = 0.12, Tilt = 0.22 },
		{ Swing = -0.1 + 0.4 * wind, Out = 0.12, Knee = 0.7, Toe = -0.7 },
		{ Swing = -0.1 - 0.3 * wind, Out = 0.12, Knee = 0.35, Toe = -0.7 }
	)
end

function Pose.pull(u: number, t: number): Pose
	local sway = sin(t * 2.6) * 0.05
	local kick = sin(math.clamp(u, 0, 1) * math.pi)
	return make(
		A(-0.12 + u * 0.2, 0, sway),
		A(0.2 + u * 0.34, 0, -sway),
		{ Swing = 2.92 - u * 1.62, Out = 0.42 + u * 0.12, Bend = 0.08 + u * 1.78, Tilt = 0.12 },
		{ Swing = 2.92 - u * 1.62, Out = 0.42 + u * 0.12, Bend = 0.08 + u * 1.78, Tilt = 0.12 },
		{ Swing = -0.1 + kick * 0.75 + u * 0.2, Out = 0.04, Knee = 0.75 + kick * 0.5, Toe = -0.5 },
		{ Swing = -0.02 + kick * 0.6 + u * 0.2, Out = 0.04, Knee = 0.95 + kick * 0.4, Toe = -0.5 }
	)
end

local HIGH: Arm = { Swing = 1.68, Out = 0.46, Bend = 0.88, Yaw = 0.75 }
local LOW: Arm = { Swing = 1.01, Out = -1.04, Bend = 1.62, Yaw = 1.23 }
local FAR: Arm = { Swing = 1.93, Out = 0.11, Bend = 1.24, Yaw = 0.37 }
local NEAR: Arm = { Swing = 1.26, Out = -0.78, Bend = 2.49, Yaw = 1.22 }
Pose.Reach = 1.2

local function between(a: Arm, b: Arm, k: number, lift: number): Arm
	local function at(x: number?, y: number?): number
		return (x or 0) + ((y or 0) - (x or 0)) * k
	end
	return { Swing = at(a.Swing, b.Swing) - lift * 0.3, Out = at(a.Out, b.Out), Bend = at(a.Bend, b.Bend) + lift * 0.5, Yaw = at(a.Yaw, b.Yaw) }
end

function Pose.climb(k: number, right: boolean, wide: boolean, t: number): (Pose, number)
	local u = k * k * (3 - 2 * k)
	local up, down = if wide then FAR else HIGH, if wide then NEAR else LOW
	local pulls, reaches = between(up, down, u, 0), between(down, up, u, sin(k * math.pi))
	local bend, straight = 1.5 - u * 0.9, 0.6 + u * 0.9
	local spread = if wide then -0.42 else -0.1
	local one: Leg = { Swing = bend * 0.95, Out = spread, Knee = bend * 1.25, Toe = -0.2 }
	local two: Leg = { Swing = straight * 0.95, Out = spread, Knee = straight * 1.25, Toe = -0.2 }
	local lean = (if right then 1 else -1) * (0.5 - u) * 0.24
	return make(A(-0.05, lean, lean * 0.5), A(0.28 + sin(t * 3) * 0.05, -lean, 0), if right then pulls else reaches, if right then reaches else pulls, if right then two else one, if right then one else two), u
end

function Pose.slide(t: number, wide: boolean): Pose
	local shake = sin(t * 34) * 0.03
	return make(
		A(-0.1, 0, shake),
		A(0.35, 0, -shake),
		if wide then FAR else HIGH,
		if wide then FAR else LOW,
		{ Swing = 1.1 + shake, Out = -0.08, Knee = 1.5, Toe = -0.4 },
		{ Swing = 0.95 - shake, Out = -0.08, Knee = 1.3, Toe = -0.4 }
	)
end

function Pose.mix(a: Pose, b: Pose, k: number): Pose
	local out: Pose = {}
	for key, value in b do
		out[key] = (a[key] or one):Lerp(value, k)
	end
	return out
end

function Pose.place(root: CFrame, pose: Pose, own: { Joint }?): { [string]: CFrame }
	local at = { HumanoidRootPart = root }
	for _, joint in own or rig do
		at[joint.Part] = at[joint.From] * joint.C0 * (pose[joint.Name] or one) * joint.C1
	end
	return at
end

function Pose.grip(pose: Pose, own: { Joint }?): Vector3
	local at = Pose.place(one, pose, own)
	return ((at.RightHand * Vector3.new(0, -0.05, 0)) + (at.LeftHand * Vector3.new(0, -0.05, 0))) / 2
end

function Pose.sole(pose: Pose, own: { Joint }?): number
	local at = Pose.place(one, pose, own)
	local low = math.huge
	for _, side in { "RightFoot", "LeftFoot" } do
		for z = -0.5, 0.5 do
			low = math.min(low, (at[side] * Vector3.new(0, -0.15, z)).Y)
		end
	end
	return low
end

function Pose.joints(character: Model): { [string]: any }
	local found = {}
	for _, item in character:GetDescendants() do
		if names[item.Name] and (item:IsA("AnimationConstraint") or item:IsA("Motor6D")) then
			found[item.Name] = item
		end
	end
	return found
end

function Pose.own(joints: { [string]: any }): { Joint }?
	local list = {}
	for index, joint in rig do
		local real = joints[joint.Name]
		if not real then
			return nil
		end
		local c0, c1
		if real:IsA("Motor6D") then
			c0, c1 = real.C0, real.C1
		else
			local a, b = real.Attachment0, real.Attachment1
			if not a or not b then
				return nil
			end
			c0, c1 = a.CFrame, b.CFrame
		end
		list[index] = { Name = joint.Name, Part = joint.Part, From = joint.From, C0 = c0, C1 = c1:Inverse() }
	end
	return list
end

function Pose.shift(pose: Pose, own: { Joint }, hold: boolean): Vector3
	if hold then
		return Pose.grip(pose) - Pose.grip(pose, own)
	end
	return Vector3.new(0, Pose.sole(pose) - Pose.sole(pose, own), 0)
end

function Pose.apply(joints: { [string]: any }, pose: Pose)
	for key, joint in joints do
		joint.Transform = pose[key] or one
	end
end

return Pose
