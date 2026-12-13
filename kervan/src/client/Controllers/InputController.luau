local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local HudController = require(script.Parent.HudController)

local InputController = {}

local remotes
local want = false
local toggled = false

local function send(v)
	if v ~= want then
		want = v
		remotes.RunIntent:FireServer(v)
	end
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
			send(true)
		end
	end)
	b.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			send(false)
		end
	end)
end

function InputController.wantRun()
	return want and Config.isJourney()
end

function InputController.start()
	remotes = Net.client()
	ContextActionService:BindAction("KervanRun", function(_, state, input)
		if input.KeyCode == Enum.KeyCode.ButtonL3 then
			if state == Enum.UserInputState.Begin then
				toggled = not toggled
				send(toggled)
			end
		else
			send(state == Enum.UserInputState.Begin)
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift, Enum.KeyCode.ButtonL3)
	bindTouch()
	HudController.gui.DescendantAdded:Connect(function(d)
		if d.Name == "RunButton" then
			task.defer(bindTouch)
		end
	end)
end

return InputController
