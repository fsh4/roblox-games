--!strict
-- v28: fear you can feel. With an enemy close at night the heart pounds louder and faster, the breath comes short,
-- the view trembles a little and the head keeps turning to check on whatever is behind.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sounds = require(Shared.Sounds)

local Panic = {}

local player = Players.LocalPlayer
Panic.NEAR = 48 -- fear starts with an enemy this close
Panic.FULL = 14 -- and is at its worst this close
Panic.TURN = math.rad(70) -- the furthest the head turns

-- 0..1 fear from the nearest enemy's distance (none by day)
function Panic.level(night: boolean, dist: number): number
	if not night then
		return 0
	end
	return math.clamp((Panic.NEAR - dist) / (Panic.NEAR - Panic.FULL), 0, 1)
end

-- the head's turn (radians, + is left) toward an enemy at angle `yaw` from where the body faces, clamped
function Panic.headTurn(yaw: number): number
	return math.clamp(yaw, -Panic.TURN, Panic.TURN)
end

local function loop(id: number | string): Sound
	local s = Instance.new("Sound")
	s.SoundId = Sounds.asset(id)
	s.Looped = true
	s.Volume = 0
	s.SoundGroup = SoundService:FindFirstChild("KervanSfx") :: SoundGroup?
	s.Parent = SoundService
	s:Play()
	return s
end

local level = 0
local target: Vector3? = nil
local turn = 0
local glanceT = 0
local glancing = false

function Panic.update(night: boolean, dist: number, at: Vector3?)
	level = Panic.level(night, dist)
	target = at
end

function Panic.start()
	local heart = loop(Sounds.PANIC.heart)
	local breath = loop(Sounds.PANIC.breath)
	local shown = 0
	local rng = Random.new()
	local lastShake = Vector3.zero
	local written: CFrame? = nil
	local wroteTurn = 0
	RunService.PreSimulation:Connect(function(dt)
		shown += (level - shown) * math.clamp(dt * (if level > shown then 2.5 else 0.6), 0, 1)
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local alive = hum ~= nil and hum.Health > 0
		local k = if alive then shown else 0
		heart.Volume = 0.75 * k
		heart.PlaybackSpeed = 1 + 0.25 * k
		local moving = hum ~= nil and hum.MoveDirection.Magnitude > 0.1
		breath.Volume = (if moving then 0.5 else 0.3) * k
		if hum then
			local t = os.clock()
			local amp = 0.07 * k
			local shake = if amp > 0.002 then Vector3.new(math.noise(t * 6, 1.3) * amp, math.noise(t * 6, 7.9) * amp, 0) else Vector3.zero
			if shake ~= lastShake then
				hum.CameraOffset += shake - lastShake
				lastShake = shake
			end
		end
		local head = char and char:FindFirstChild("Head")
		local neck = head and head:FindFirstChild("Neck") :: Motor6D?
		local want = 0
		if neck and root and target and k > 0.05 then
			local v = (target :: Vector3) - root.Position
			local loc = root.CFrame:VectorToObjectSpace(Vector3.new(v.X, 0, v.Z))
			local yaw = math.atan2(-loc.X, -loc.Z)
			local behind = math.abs(yaw) > math.rad(100)
			glanceT -= dt
			if glanceT <= 0 then
				glancing = not glancing
				glanceT = if glancing then rng:NextNumber(0.6, 1.1) else rng:NextNumber(1.2, 3) * (1.4 - k)
			end
			if not behind or glancing then
				want = Panic.headTurn(yaw)
			end
		end
		turn += (want - turn) * math.clamp(dt * 7, 0, 1)
		if neck then
			-- the animator may not touch the neck every frame: take our last turn off before adding this one
			local base = neck.Transform
			if written and base == written then
				base = CFrame.Angles(0, -wroteTurn, 0) * base
			end
			if math.abs(turn) > 0.01 then
				neck.Transform = CFrame.Angles(0, turn, 0) * base
				written, wroteTurn = neck.Transform, turn
			else
				if written and base ~= neck.Transform then
					neck.Transform = base
				end
				written, wroteTurn = nil, 0
			end
		end
	end)
end

return Panic
