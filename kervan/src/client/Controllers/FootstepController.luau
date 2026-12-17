--!strict
-- Feet on sand: the stock footstep sounds like a hard floor, so on the open sand (and the camp's sand floors) it is
-- muted and a soft crunch is played per step instead, quicker and louder when running, with a small kick of dust.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local SoundController = require(script.Parent.SoundController)
local Dust = require(script.Parent.Dust)

local FootstepController = {}

local player = Players.LocalPlayer

FootstepController.RUN = 19 -- ground speed above which a step counts as running

-- seconds between steps at a ground speed
function FootstepController.interval(speed: number): number
	if speed >= FootstepController.RUN then
		return 0.27
	end
	return math.clamp(5.8 / math.max(speed, 1), 0.33, 0.6)
end

local function onSand(part: BasePart): boolean
	return part.Name == "Sand" or part.Material == Enum.Material.Sand
end

function FootstepController.start()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local nextStep = 0
	local muted: Sound? = nil
	local keep = 0.5
	local function unmute()
		if muted then
			muted.Volume = keep
			muted = nil
		end
	end
	RunService.Heartbeat:Connect(function()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not char or not hum or not root or hum.Health <= 0 or hum.SeatPart or hum.FloorMaterial == Enum.Material.Air then
			unmute()
			return
		end
		params.FilterDescendantsInstances = { char }
		local hit = Workspace:Raycast(root.Position, Vector3.new(0, -5, 0), params)
		local sand = hit ~= nil and hit.Instance:IsA("BasePart") and onSand(hit.Instance :: BasePart)
		local running = root:FindFirstChild("Running")
		if sand and running and running:IsA("Sound") and muted ~= running then
			unmute()
			keep = running.Volume
			running.Volume = 0
			muted = running
		elseif not sand then
			unmute()
		end
		local v = root.AssemblyLinearVelocity
		local speed = Vector2.new(v.X, v.Z).Magnitude
		if not sand or speed < 3 or hum.MoveDirection.Magnitude < 0.1 or player:GetAttribute("InWater") then
			return
		end
		local now = os.clock()
		if now < nextStep then
			return
		end
		nextStep = now + FootstepController.interval(speed)
		local run = speed >= FootstepController.RUN
		SoundController.play("sandstep", if run then 0.26 else 0.16, (if run then 1.15 else 1.25) + math.random() * 0.15)
		if run and hit then
			Dust.step(hit.Position)
		end
	end)
end

return FootstepController
