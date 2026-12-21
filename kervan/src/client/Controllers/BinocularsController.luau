-- v49 the binoculars: hold them and tap LOOK (PlayController.opens.Binoculars) to look far: the camera narrows to a
-- close view with a dark round edge. Tap again, or let them leave your hand, and the view comes back.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cargo = require(Shared.Cargo)
local Config = require(Shared.Config)
local PlayController = require(script.Parent.PlayController)
local SoundController = require(script.Parent.SoundController)

local BinocularsController = {}

BinocularsController.FOV = 18
BinocularsController.TIME = 0.35

local player = Players.LocalPlayer
local looking = false
local baseFov = 70
local gui: ScreenGui? = nil
local stroke: UIStroke? = nil

local function holding(): boolean
	local carry = Cargo.decode(player:GetAttribute("Carry"))
	if carry[1] then
		return carry[1] == "Binoculars"
	end
	local bag = Cargo.decode(player:GetAttribute("Bag"))
	local held = player:GetAttribute("Held")
	return type(held) == "number" and bag[held] == "Binoculars"
end

-- the lens: a round frame whose thick black stroke covers the screen outside the circle
local function overlay(): UIStroke
	if stroke and stroke.Parent then
		return stroke
	end
	local g = Instance.new("ScreenGui")
	g.Name = "Binoculars"
	g.IgnoreGuiInset = true
	g.ResetOnSpawn = false
	g.DisplayOrder = 2
	g.Enabled = false
	g.Parent = player:WaitForChild("PlayerGui")
	local lens = Instance.new("Frame")
	lens.Name = "Lens"
	lens.BackgroundTransparency = 1
	lens.AnchorPoint = Vector2.new(0.5, 0.5)
	lens.Position = UDim2.fromScale(0.5, 0.5)
	lens.Parent = g
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = lens
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(8, 6, 4)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Transparency = 1
	s.Parent = lens
	gui, stroke = g, s
	return s
end

local function shape(s: UIStroke)
	local cam = Workspace.CurrentCamera
	local size = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	local d = math.min(size.X, size.Y) * 0.94
	local lens = s.Parent :: Frame
	lens.Size = UDim2.fromOffset(d, d)
	s.Thickness = math.max(size.X, size.Y)
end

function BinocularsController.set(on: boolean)
	if on == looking then
		return
	end
	looking = on
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local img = overlay()
	shape(img)
	local blur = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
	if blur then
		blur.Enabled = not on
	end
	local info = TweenInfo.new(BinocularsController.TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	if on then
		baseFov = cam.FieldOfView
		if gui then
			gui.Enabled = true
		end
		TweenService:Create(cam, info, { FieldOfView = BinocularsController.FOV }):Play()
		TweenService:Create(img, info, { Transparency = 0 }):Play()
		SoundController.play("cloth", 0.4, 1.3)
	else
		TweenService:Create(cam, info, { FieldOfView = baseFov }):Play()
		local t = TweenService:Create(img, info, { Transparency = 1 })
		t.Completed:Connect(function()
			if not looking and gui then
				gui.Enabled = false
			end
		end)
		t:Play()
	end
end

function BinocularsController.looking(): boolean
	return looking
end

function BinocularsController.start()
	if not Config.isJourney() then
		return
	end
	PlayController.opens.Binoculars = function()
		BinocularsController.set(not looking)
	end
	RunService.Heartbeat:Connect(function()
		if looking then
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if not holding() or not hum or hum.Health <= 0 then
				BinocularsController.set(false)
			end
		end
	end)
end

return BinocularsController
