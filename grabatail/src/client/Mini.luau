--!strict
export type Pose = { [string]: CFrame }

local Mini = {}
local sin, max, abs = math.sin, math.max, math.abs
local A = CFrame.Angles
local BRICK = 0.155
local LEG, TALL = 6 * BRICK, 8 * BRICK

local joints: { { any } } = {
	{ "Head", CFrame.new(0, TALL, 0) },
	{ "ArmR", CFrame.new(5.5 * BRICK, 7 * BRICK, 0) },
	{ "ArmL", CFrame.new(-5.5 * BRICK, 7 * BRICK, 0) },
	{ "LegR", CFrame.new(2 * BRICK, 0, 0) },
	{ "LegL", CFrame.new(-2 * BRICK, 0, 0) },
}

local poses: { [string]: (number, number) -> Pose } = {}
Mini.Poses = poses

function poses.Ski(t: number, speed: number): Pose
	local k = t * 21
	local run = math.clamp(speed / 60, 0.25, 1)
	local bob = sin(k * 0.5)
	return {
		Body = CFrame.new(0, LEG + abs(sin(k)) * 0.1, 0) * A(0.24 + bob * 0.04, bob * 0.09, 0),
		Head = A(-0.2 + sin(k + 0.9) * 0.06, sin(t * 2.3) * 0.22, sin(t * 3.1) * 0.08),
		ArmR = A(1.66 + sin(k) * 0.08, 0, 0.06),
		ArmL = A(1.66 - sin(k) * 0.08, 0, -0.06),
		LegR = A(0.24 + sin(k) * 0.95 * run, 0, 0),
		LegL = A(0.24 - sin(k) * 0.95 * run, 0, 0),
	}
end

function poses.Fly(t: number, _: number): Pose
	local k = t * 17
	return {
		Body = CFrame.new(0, LEG, 0) * A(-0.35 + sin(k * 0.5) * 0.08, 0, sin(k * 0.4) * 0.08),
		Head = A(0.3, sin(k * 0.3) * 0.2, 0),
		ArmR = A(2.5 + sin(k) * 0.35, 0, 0.5),
		ArmL = A(2.5 - sin(k) * 0.35, 0, -0.5),
		LegR = A(-0.4 + sin(k) * 0.4, 0, 0.14),
		LegL = A(-0.4 - sin(k) * 0.4, 0, -0.14),
	}
end

function poses.Roll(t: number, _: number): Pose
	local k = t * 23
	return {
		Body = CFrame.new(0, LEG + 0.5, 0) * A(-t * 11, 0, sin(t * 5) * 0.4),
		Head = A(sin(k) * 0.25, 0, 0),
		ArmR = A(1.6 + sin(k), 0, 1),
		ArmL = A(1.6 - sin(k), 0, -1),
		LegR = A(0.6 + sin(k) * 0.7, 0, 0.3),
		LegL = A(0.6 - sin(k) * 0.7, 0, -0.3),
	}
end

function poses.Sit(t: number, _: number): Pose
	local dizzy = sin(t * 4)
	return {
		Body = CFrame.new(0, 2 * BRICK, 0) * A(0.12, 0, dizzy * 0.07),
		Head = A(-0.05 + sin(t * 3) * 0.07, 0, dizzy * 0.24),
		ArmR = A(-0.45, 0, 0.3),
		ArmL = A(-0.45, 0, -0.3),
		LegR = A(1.5, -0.24, 0),
		LegL = A(1.5, 0.24, 0),
	}
end

function poses.Drive(t: number, way: number): Pose
	local shake = sin(t * 19) * 0.02
	return {
		Body = CFrame.new(0, 2 * BRICK + abs(shake), 0) * A(0.1, 0, -way * 0.14),
		Head = A(-0.04, -way * 0.3, -way * 0.08),
		ArmR = A(1.3 - way * 0.3 + shake, 0, -0.16),
		ArmL = A(1.3 + way * 0.3 - shake, 0, 0.16),
		LegR = A(1.5, -0.16, 0),
		LegL = A(1.5, 0.16, 0),
	}
end

function poses.Cheer(t: number, _: number): Pose
	local k = t * 8
	return {
		Body = CFrame.new(0, 2 * BRICK + abs(sin(k)) * 0.25, 0) * A(0, 0, sin(k * 0.5) * 0.08),
		Head = A(0.14, 0, sin(k * 0.5) * 0.12),
		ArmR = A(2.9, 0, 0.25 + sin(k * 2) * 0.35),
		ArmL = A(2.9, 0, -0.25 + sin(k * 2) * 0.35),
		LegR = A(1.5, -0.24, 0),
		LegL = A(1.5, 0.24, 0),
	}
end

function poses.Wave(t: number, _: number): Pose
	local k = t * 8
	local jump = abs(sin(k * 0.5))
	local bend = max(0, 0.3 - jump) * 0.5
	return {
		Body = CFrame.new(0, LEG + jump * 1.1 - bend * 0.3, 0) * A(-bend, 0, sin(k * 0.5) * 0.08),
		Head = A(0.12, sin(t * 2) * 0.12, sin(k * 0.5) * 0.12),
		ArmR = A(2.9, 0, 0.25 + sin(k * 2) * 0.35),
		ArmL = A(2.9, 0, -0.25 + sin(k * 2) * 0.35),
		LegR = A(bend + jump * 0.3, 0, jump * 0.2),
		LegL = A(bend - jump * 0.3, 0, -jump * 0.2),
	}
end

function Mini.mix(a: Pose, b: Pose, k: number): Pose
	local ease = k * k * (3 - 2 * k)
	local out: Pose = {}
	for name, value in b do
		out[name] = a[name]:Lerp(value, ease)
	end
	return out
end

function Mini.place(feet: CFrame, pose: Pose): { [string]: CFrame }
	local body = feet * pose.Body
	local out = { Body = body }
	for _, joint in joints do
		out[joint[1]] = body * joint[2] * pose[joint[1]]
	end
	return out
end

return Mini
