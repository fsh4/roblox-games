-- Riders move with the camel under them. The Humanoid stays welded to the server seat, so each frame the
-- body's sway, pitch and kneel drop (from the client-side camel look) is layered onto the rider's root joint
-- after the Animator has posed it (PreSimulation, Transform = offset * Transform). Runs for every rider.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local RiderSync = {}

local deltas = {} -- seat -> CFrame (seat point's move from rest, in the seat's frame)
local joints = setmetatable({}, { __mode = "k" }) -- humanoid -> root joint
local player = Players.LocalPlayer
local camY = 0

local function rootJoint(hum: Humanoid)
	local cached = joints[hum]
	if cached and cached.Parent then
		return cached
	end
	local hrp = hum.RootPart
	if not hrp then
		return nil
	end
	local found
	for _, d in hum.Parent:GetDescendants() do
		if d:IsA("AnimationConstraint") and d.Attachment0 and d.Attachment0.Parent == hrp then
			found = d
			break
		elseif d:IsA("Motor6D") and d.Part0 == hrp then
			found = d
		end
	end
	joints[hum] = found
	return found
end

function RiderSync.set(seat: BasePart, delta: CFrame)
	deltas[seat] = delta
end

function RiderSync.clear(seat: BasePart)
	deltas[seat] = nil
end

local function step(dt: number)
	local myDrop
	for seat, delta in deltas do
		local hum = seat.Parent and seat:IsA("Seat") and seat.Occupant
		local hrp = hum and hum.RootPart
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if hrp and not (animator and animator.EvaluationThrottled) then
			local j = rootJoint(hum)
			if j then
				local at = seat.CFrame
				local world = at * delta * at:Inverse()
				local l = hrp.CFrame:ToObjectSpace(world * hrp.CFrame)
				local c0 = if j:IsA("Motor6D") then j.C0 else j.Attachment0.CFrame
				j.Transform = c0:Inverse() * l * c0 * j.Transform
				if hum.Parent == player.Character then
					myDrop = l.Position.Y
				end
			end
		end
	end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		local want = myDrop or 0
		camY += (want - camY) * math.min(1, dt * 6)
		if math.abs(camY) < 1e-3 and not myDrop then
			camY = 0
		end
		local off = Vector3.new(0, camY, 0)
		if hum.CameraOffset ~= off then
			hum.CameraOffset = off
		end
	end
end

function RiderSync.start()
	RunService.PreSimulation:Connect(step)
end

return RiderSync
