-- v40 what a player holds in the right hand stays upright and gripped in the right place, whatever the arm is doing.
-- The server welds the item to the hand roughly (Shared/HoldGrip tags the grip height, the forward lean and whether
-- it hangs); here, every frame, the weld is set so the item's grip point is at the hand and its up is the torso's
-- up, leaning forward by the pitch. A hanging item (the lantern) swings like a pendulum on the hand's movement.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local HeldController = {}

local RANGE = 120
local SPRING, DAMP, GAIN, LIMIT = 55, 5.5, 0.012, 0.6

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

local function step(model: Model, hand: BasePart, torso: BasePart, dt: number)
	local pp = model.PrimaryPart
	local weld = pp and pp:FindFirstChild("HandGrip") :: Weld?
	if not weld or not pp then
		return
	end
	local gripY = model:GetAttribute("GripY")
	if type(gripY) ~= "number" then
		return
	end
	local pitch = math.rad(model:GetAttribute("GripPitch") or 0)
	local sx, sz = 0, 0
	if model:GetAttribute("GripHang") then
		local s = swingOf(model)
		local pos = hand.Position
		local vel = if s.last then (pos - s.last) / math.max(dt, 1e-3) else Vector3.zero
		local acc = (vel - s.vel) / math.max(dt, 1e-3)
		s.last, s.vel = pos, vel
		local a = torso.CFrame:VectorToObjectSpace(acc)
		local t = os.clock()
		-- the lantern lags behind the hand: back when it speeds up forward, out the other way when it moves aside
		local fx = GAIN * a.Z + 0.02 * math.sin(t * 1.7)
		local fz = -GAIN * a.X + 0.02 * math.sin(t * 1.3 + 1)
		s.vx += (fx * SPRING - s.x * SPRING - s.vx * DAMP) * dt
		s.vz += (fz * SPRING - s.z * SPRING - s.vz * DAMP) * dt
		s.x = math.clamp(s.x + s.vx * dt, -LIMIT, LIMIT)
		s.z = math.clamp(s.z + s.vz * dt, -LIMIT, LIMIT)
		sx, sz = s.x, s.z
	end
	local rot = torso.CFrame.Rotation * CFrame.Angles(-pitch + sx, 0, sz)
	local pivot = CFrame.new(hand.Position - rot * Vector3.new(0, gripY, 0)) * rot
	weld.C0 = hand.CFrame:Inverse() * pivot
end

local function frame(dt: number)
	local cam = Workspace.CurrentCamera
	dt = math.min(dt, 1 / 20)
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not ch or not root or (root.Position - cam.CFrame.Position).Magnitude > RANGE then
			continue
		end
		local hand = ch:FindFirstChild("RightHand") :: BasePart?
		local torso = ch:FindFirstChild("UpperTorso") :: BasePart?
		if not hand or not torso then
			continue
		end
		for _, m in ch:GetChildren() do
			if m:IsA("Model") and string.sub(m.Name, 1, 5) == "Held_" then
				step(m, hand, torso, dt)
			end
		end
	end
end

function HeldController.start()
	RunService.PreSimulation:Connect(frame)
end

return HeldController
