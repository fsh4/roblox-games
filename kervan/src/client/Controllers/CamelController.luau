-- Camels on the client: animates every camel (Motor6D transforms are local), drives the camel you ride
-- (the server hands you its physics), hides other players' Ride prompts, and whistles (Q / CALL button).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Camel = require(Shared.Creatures.Camel)
local RigAnimator = require(Shared.Creatures.RigAnimator)
local HudController = require(script.Parent.HudController)
local InputController = require(script.Parent.InputController)

local C = Config.CAMEL
local player = Players.LocalPlayer
local CamelController = {}

local anims = {} -- model -> { anim, clip }
local remotes
local controls
local trot = false
local drive = { speed = 0, yaw = nil }
local riding = nil
local toldTired = false

local ANIM_RANGE = 260

local function track(model)
	if anims[model] or not model:GetAttribute("Camel") then
		return
	end
	task.spawn(function()
		if not model:WaitForChild("Joints", 10) or not model:WaitForChild("Root", 10) then
			return
		end
		task.wait() -- let every Motor6D replicate
		anims[model] = { anim = RigAnimator.new(model, Camel.CLIPS), clip = nil }
	end)
end

local function moveVector()
	if not controls then
		local ok, pm = pcall(function()
			return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
		end)
		controls = ok and pm:GetControls() or false
	end
	return controls and controls:GetMoveVector() or Vector3.zero
end

local function mountedCamel()
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if seat and seat:GetAttribute("CamelSeat") then
		return seat.Parent, hum
	end
	return nil
end

local function stepDrive(model, dt)
	local root = model:FindFirstChild("Root")
	if not root then
		return
	end
	local gaitAttr = model:GetAttribute("Gait")
	local tired = model:GetAttribute("Tired") == true
	local mv = moveVector()
	local cam = Workspace.CurrentCamera
	local want = 0
	local dir
	if gaitAttr ~= "Kneel" and gaitAttr ~= "Rise" and mv.Magnitude > 0.08 then
		local look = cam.CFrame.LookVector
		local yaw = math.atan2(-look.X, -look.Z)
		local rel = CFrame.Angles(0, yaw, 0):VectorToWorldSpace(Vector3.new(mv.X, 0, mv.Z))
		dir = Vector3.new(rel.X, 0, rel.Z)
		local mag = math.min(dir.Magnitude, 1)
		dir = dir.Unit
		local full = if InputController.wantRun() then C.GALLOP elseif trot then C.TROT else C.WALK
		if tired then
			full = C.WALK
		end
		want = full * mag
	end
	if tired and not toldTired then
		toldTired = true
		HudController.showHint("Your camel is tired - it can only walk", 3)
	elseif not tired then
		toldTired = false
	end
	drive.yaw = drive.yaw or select(2, root.CFrame:ToEulerAnglesYXZ())
	if dir then
		drive.yaw = Camel.turn(drive.yaw, math.atan2(-dir.X, -dir.Z), math.rad(C.TURN_RATE) * dt)
	end
	local step = C.ACCEL * dt
	drive.speed += math.clamp(want - drive.speed, -step * 1.6, step)
	local fwd = Vector3.new(-math.sin(drive.yaw), 0, -math.cos(drive.yaw))
	root.Move.PlaneVelocity = Vector2.new(fwd.X, fwd.Z) * drive.speed
	root.Face.CFrame = CFrame.Angles(0, drive.yaw, 0)
end

local function animate(model, rec, dt, mine)
	local root = model:FindFirstChild("Root")
	if not root then
		return
	end
	local cam = Workspace.CurrentCamera
	if not mine and (root.Position - cam.CFrame.Position).Magnitude > ANIM_RANGE then
		return
	end
	local v = root.AssemblyLinearVelocity
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	local gait = model:GetAttribute("Gait") or "Idle"
	if mine and gait ~= "Kneel" and gait ~= "Rise" and gait ~= "Rest" then
		gait = Camel.gaitFor(drive.speed) -- no network delay for your own mount
		speed = drive.speed
	end
	local a = rec.anim
	if rec.clip ~= gait then
		rec.clip = gait
		a:Play(gait, Camel.LOOP[gait] ~= false, (gait == "Kneel" or gait == "Rise") and 0.3 or 0.25)
	end
	local stride = Camel.STRIDE[gait]
	a.Rate = if stride then math.clamp(speed / stride, 0.7, 2.4) else 1
	a:Step(dt)
end

function CamelController.start()
	remotes = Net.client()
	local folder = Workspace:WaitForChild("Camels", 30)
	if folder then
		folder.ChildAdded:Connect(track)
		for _, m in folder:GetChildren() do
			track(m)
		end
		folder.ChildRemoved:Connect(function(m)
			anims[m] = nil
		end)
	end

	ContextActionService:BindAction("KervanWhistle", function(_, state)
		if state == Enum.UserInputState.Begin then
			remotes.Whistle:FireServer()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.Q, Enum.KeyCode.ButtonY)
	ContextActionService:BindAction("KervanTrot", function(_, state)
		if state == Enum.UserInputState.Begin and riding then
			trot = not trot
			HudController.showHint(trot and "Trot on" or "Trot off", 1.2)
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.T, Enum.KeyCode.ButtonX)

	local function bindCall()
		local b = HudController.refs and HudController.refs.call
		if b and not b:GetAttribute("Bound") then
			b:SetAttribute("Bound", true)
			b.Activated:Connect(function()
				remotes.Whistle:FireServer()
			end)
		end
	end
	bindCall()
	HudController.gui.DescendantAdded:Connect(function(d)
		if d.Name == "CallButton" then
			task.defer(bindCall)
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		local mount = mountedCamel()
		if mount ~= riding then
			riding = mount
			drive.speed, drive.yaw, trot = 0, nil, false
			HudController.setRiding(mount ~= nil)
		end
		if riding then
			stepDrive(riding, dt)
		end
		for model, rec in anims do
			if model.Parent then
				animate(model, rec, dt, model == riding)
				-- Ride is for the owner only: hide it for everyone else
				local root = model:FindFirstChild("Root")
				local p = root and root:FindFirstChild("RidePrompt")
				if p and p.Enabled and p:GetAttribute("OwnerOnly") ~= player.UserId then
					p.Enabled = false
				end
			end
		end
	end)
end

return CamelController
