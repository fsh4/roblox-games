-- v40 what a player holds sits in the right fist, upright, whatever the arm is doing. The server puts the held model
-- on the character anchored and unwelded (CargoService); here, after physics every frame, it is placed at the real
-- RightHand: the grip point at the fist, its up the torso's up leaning forward by the pitch (Shared/HoldGrip). A
-- hanging item (the lantern) swings like a pendulum on the hand's movement; the darbuka sits on the left hip.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HoldGrip = require(ReplicatedStorage.Shared.HoldGrip)

local HeldController = {}

local SPRING, DAMP, GAIN, LIMIT = 55, 5.5, 0.012, 0.6
local FIST = Vector3.new(0, -0.12, 0)
local DRUM = HoldGrip.drum()

type Swing = { x: number, z: number, vx: number, vz: number, last: Vector3?, vel: Vector3 }
local swings = setmetatable({}, { __mode = "k" }) :: { [Instance]: Swing }

local function swingOf(model: Instance): Swing
	local s = swings[model]
	if not s then
		s = { x = 0, z = 0, vx = 0, vz = 0, last = nil, vel = Vector3.zero }
		swings[model] = s
	end
	return s
end

local function swing(model: Model, pos: Vector3, torso: CFrame, dt: number): (number, number)
	local s = swingOf(model)
	local vel = if s.last then (pos - s.last) / dt else Vector3.zero
	local acc = (vel - s.vel) / dt
	s.last, s.vel = pos, vel
	local a = torso:VectorToObjectSpace(acc)
	local t = os.clock()
	-- the lantern lags behind the hand: back when it speeds up forward, out the other way when it moves aside
	local fx = GAIN * a.Z + 0.02 * math.sin(t * 1.7)
	local fz = -GAIN * a.X + 0.02 * math.sin(t * 1.3 + 1)
	s.vx += (fx * SPRING - s.x * SPRING - s.vx * DAMP) * dt
	s.vz += (fz * SPRING - s.z * SPRING - s.vz * DAMP) * dt
	s.x = math.clamp(s.x + s.vx * dt, -LIMIT, LIMIT)
	s.z = math.clamp(s.z + s.vz * dt, -LIMIT, LIMIT)
	return s.x, s.z
end

local function place(model: Model, hand: BasePart, torso: BasePart, dt: number)
	if model:GetAttribute("GripDrum") then
		model:PivotTo(torso.CFrame * DRUM)
		return
	end
	local gripY = model:GetAttribute("GripY")
	if type(gripY) ~= "number" then
		return
	end
	local pitch = math.rad(model:GetAttribute("GripPitch") or 0)
	local fist = hand.CFrame:PointToWorldSpace(FIST)
	local sx, sz = 0, 0
	if model:GetAttribute("GripHang") then
		sx, sz = swing(model, fist, torso.CFrame, dt)
	end
	local rot = torso.CFrame.Rotation * CFrame.Angles(-pitch + sx, 0, sz)
	model:PivotTo(CFrame.new(fist - rot * Vector3.new(0, gripY, 0)) * rot)
end

local function frame(dt: number)
	dt = math.clamp(dt, 1 / 240, 1 / 20)
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		local hand = ch and ch:FindFirstChild("RightHand") :: BasePart?
		local torso = ch and ch:FindFirstChild("UpperTorso") :: BasePart?
		if not ch or not hand or not torso then
			continue
		end
		for _, m in ch:GetChildren() do
			if m:IsA("Model") and string.sub(m.Name, 1, 5) == "Held_" and m.PrimaryPart and m.PrimaryPart.Anchored then
				place(m, hand, torso, dt)
			end
		end
	end
end

function HeldController.start()
	RunService.PreRender:Connect(frame)
end

return HeldController
