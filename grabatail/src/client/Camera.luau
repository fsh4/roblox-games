--!strict
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Fx = require(script.Parent.Fx)

local Camera = {}
local eye = Vector3.zero
local aim = Vector3.zero
local fov = 70
local fresh = true
local clock = 0
local roll = 0

export type Shot = { Eye: Vector3, Aim: Vector3, Fov: number, Rate: number, Roll: number? }

local LOW = 0.8
local HEAD, BACK = 0.5, 6
local me = Players.LocalPlayer
local close = false

function Camera.over()
	local camera = Workspace.CurrentCamera :: Camera
	local at, focus = camera.CFrame, camera.Focus.Position
	if camera.CameraType == Enum.CameraType.Custom and at.Position.Y < LOW and focus.Y > LOW + 0.4 then
		local k = (focus.Y - LOW) / (focus.Y - at.Position.Y)
		camera.CFrame = at.Rotation + focus:Lerp(at.Position, k)
	end
end

function Camera.guard()
	RunService:BindToRenderStep("Over", Enum.RenderPriority.Camera.Value + 1, Camera.over)
end

function Camera.cut()
	fresh = true
end

function Camera.shift(travel: Vector3)
	eye += travel
	aim += travel
end

local function bare()
	local character = me.Character
	for _, item in if character and not close then character:GetDescendants() else {} do
		if item:IsA("BasePart") or item:IsA("Decal") then
			(item :: any).LocalTransparencyModifier = 0
		end
	end
end

function Camera.near(on: boolean)
	if on == close then
		return
	end
	close = on
	me.CameraMinZoomDistance = if on then HEAD else BACK
	if on then
		return
	end
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	bare()
	task.delay(0.1, bare)
end

function Camera.hold()
	local camera = Workspace.CurrentCamera :: Camera
	camera.CameraType = Enum.CameraType.Scriptable
	Camera.near(false)
end

function Camera.release(subject: Humanoid?)
	local camera = Workspace.CurrentCamera :: Camera
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
	if subject then
		camera.CameraSubject = subject
	end
	fresh = true
end

local function sound(at: Vector3): boolean
	local far = at.Magnitude
	return far == far and far < 1e6
end

function Camera.step(shot: Shot, dt: number, travel: Vector3)
	if not sound(shot.Eye) or not sound(shot.Aim) or (shot.Eye - shot.Aim).Magnitude < 0.01 then
		return
	end
	local camera = Workspace.CurrentCamera :: Camera
	clock += dt
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	if fresh then
		eye, aim, fov, fresh = shot.Eye, shot.Aim, shot.Fov, false
	else
		eye += travel
		aim += travel
		local k = 1 - math.exp(-shot.Rate * dt)
		eye += (shot.Eye - eye) * k
		aim += (shot.Aim - aim) * math.min(1, k * 1.35)
		fov = Util.approach(fov, shot.Fov, 5, dt)
	end
	roll = Util.approach(roll, shot.Roll or 0, 6, dt)
	if not sound(eye) or not sound(aim) or (eye - aim).Magnitude < 0.01 or roll ~= roll or fov ~= fov then
		eye, aim, fov, roll = shot.Eye, shot.Aim, shot.Fov, 0
	end
	local calm = GuiService.ReducedMotionEnabled
	local s = if calm then 0 else Fx.Shake * Fx.Shake
	local jolt = Vector3.new(math.noise(clock * 24, 1), math.noise(clock * 24, 7), 0) * s * 3.2
	camera.CFrame = CFrame.lookAt(eye + jolt, aim + jolt * 0.4) * CFrame.Angles(0, 0, (if calm then 0 else roll) + math.noise(clock * 20, 3) * s * 0.09)
	camera.FieldOfView = fov
	camera.Focus = CFrame.new(aim)
end

function Camera.start(from: CFrame)
	eye = from.Position
	aim = from.Position + from.LookVector * 30
	fov = (Workspace.CurrentCamera :: Camera).FieldOfView
	fresh = false
end

return Camera
