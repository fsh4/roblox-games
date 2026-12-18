local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local HudController = require(script.Parent.HudController)

local InputController = {}

local remotes
local want = false
local toggled = false

local function show()
	local refs = HudController.refs
	local b = refs and refs.run
	if b then
		b.BackgroundTransparency = if want then 0.1 else 0.45
		if refs.runLabel then
			refs.runLabel.TextColor3 = if want then Color3.fromRGB(255, 214, 120) else Color3.new(1, 1, 1)
		end
	end
end

local function send(v)
	toggled = v
	if v ~= want then
		want = v
		remotes.RunIntent:FireServer(v)
	end
	show()
end

local function flip()
	send(not toggled)
end

local function bindTouch()
	local refs = HudController.refs
	local b = refs and refs.run
	if not b or b:GetAttribute("Bound") then
		return
	end
	b:SetAttribute("Bound", true)
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			flip()
		end
	end)
	show()
end

function InputController.wantRun()
	return want and Config.isJourney()
end

function InputController.start()
	remotes = Net.client()
	ContextActionService:BindAction("KervanRun", function(_, state)
		if state == Enum.UserInputState.Begin then
			flip()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift, Enum.KeyCode.ButtonL3)
	local player = game:GetService("Players").LocalPlayer
	player.CharacterAdded:Connect(function()
		send(false)
	end)
	bindTouch()
	HudController.gui.DescendantAdded:Connect(function(d)
		if d.Name == "RunButton" then
			task.defer(bindTouch)
		end
	end)
end

return InputController
