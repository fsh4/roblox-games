-- v40 what a player holds sits in the right fist, upright, whatever the arm is doing. The server puts the held model
-- on the character anchored and unwelded (CargoService); here, after physics every frame, it is placed at the real
-- RightHand: the grip point at the fist, its up the torso's up leaning forward by the pitch (Shared/HoldGrip). A
-- hanging item (the lantern) swings like a pendulum on the hand's movement; the darbuka sits on the left hip.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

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

-- each part's place relative to the model's "Pivot" part, read once (the server never moves them after)
type Layout = { parts: { BasePart }, offsets: { CFrame }, count: number }
local layouts = setmetatable({}, { __mode = "k" }) :: { [Model]: Layout }

local function layoutOf(model: Model, pivot: BasePart): Layout
	local count = #model:GetDescendants()
	local l = layouts[model]
	if l and l.count == count then
		return l
	end
	local inv = pivot.CFrame:Inverse()
	l = { parts = {}, offsets = {}, count = count }
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(l.parts, d)
			table.insert(l.offsets, inv * d.CFrame)
		end
	end
	layouts[model] = l
	return l
end

local function moveTo(model: Model, target: CFrame)
	local pivot = model:FindFirstChild("Pivot") :: BasePart?
	if not pivot then
		return
	end
	local l = layoutOf(model, pivot)
	local cfs = table.create(#l.parts)
	for i, off in l.offsets do
		cfs[i] = target * off
	end
	Workspace:BulkMoveTo(l.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

local function place(model: Model, hand: BasePart, torso: BasePart, dt: number)
	if model:GetAttribute("GripDrum") then
		moveTo(model, torso.CFrame * DRUM)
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
	moveTo(model, CFrame.new(fist - rot * Vector3.new(0, gripY, 0)) * rot)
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
			if m:IsA("Model") and string.sub(m.Name, 1, 5) == "Held_" and m:GetAttribute("GripY") ~= nil then
				place(m, hand, torso, dt)
			end
		end
	end
end

function HeldController.start()
	RunService.PreRender:Connect(frame)
end

return HeldController
