local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Panel = require(Shared.Ui.SettingsPanel)
local W = require(Shared.Ui.Widgets)
local Scale = require(Shared.Ui.Scale)
local HudController = require(script.Parent.HudController)
local SoundController = require(script.Parent.SoundController)

local SettingsController = {}

local player = Players.LocalPlayer
local remotes
local values = Config.defaultSettings()
local gui, root, uiScale, refs
local TOUCH_SCALE = { Small = 0.85, Medium = 1, Large = 1.2 }

local function applyLocal()
	HudController.setLargeText(values.LargeText)
	HudController.setHints(values.Hints)
	SoundController.setVolumes(values.VolumeMusic or 0.7, values.VolumeSounds or 1)
	local ts = TOUCH_SCALE[values.TouchSize] or 1
	if HudController.touchScaleApplied ~= ts then
		HudController.touchScaleApplied = ts
		HudController.setTouchScale(ts)
	end
	player:SetAttribute("StormFx", values.StormEffects ~= false)
	player:SetAttribute("ClientSettingsReady", true)
end

local function set(key, value)
	local clean = Config.validateSetting(key, value)
	if clean == nil then
		return
	end
	values[key] = clean
	remotes.SetSetting:FireServer(key, clean)
	applyLocal()
end

local function close()
	if gui then
		gui.Enabled = false
	end
end

local function wire()
	refs.close.Activated:Connect(close)
	for _, s in Config.SETTINGS do
		local c = refs.controls[s.key]
		if not c then
			continue
		end
		if s.kind == "toggle" then
			c.Activated:Connect(function()
				set(s.key, not values[s.key])
				W.setToggle(c, values[s.key])
			end)
		elseif s.kind == "choice" then
			for _, b in c:GetChildren() do
				if b:IsA("TextButton") then
					b.Activated:Connect(function()
						set(s.key, b.Name)
						W.setChoice(c, values[s.key])
					end)
				end
			end
		elseif s.kind == "slider" then
			local dragging = false
			local function update(x)
				local f = math.clamp((x - c.AbsolutePosition.X) / math.max(c.AbsoluteSize.X, 1), 0, 1)
				W.setSlider(c, f)
				return s.min + (s.max - s.min) * f
			end
			c.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = true
					update(input.Position.X)
				end
			end)
			UserInputService.InputChanged:Connect(function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					update(input.Position.X)
				end
			end)
			UserInputService.InputEnded:Connect(function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
					dragging = false
					set(s.key, update(input.Position.X))
				end
			end)
		end
	end
end

local function open()
	if not gui then
		gui = Instance.new("ScreenGui")
		gui.Name = "KervanSettings"
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 10
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
		gui.Parent = player:WaitForChild("PlayerGui")
	end
	if root then
		root:Destroy()
	end
	root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.Parent = gui
	uiScale = Instance.new("UIScale")
	uiScale.Parent = root
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local size = gui.AbsoluteSize
	local s = Scale.panel(size.X, size.Y, touch, Panel.H)
	uiScale.Scale = s
	root.Size = UDim2.fromScale(1 / s, 1 / s)
	refs = Panel.build(root, Config, values, { touch = touch })
	wire()
	gui.Enabled = true
end

function SettingsController.start()
	remotes = Net.client()
	remotes.Settings.OnClientEvent:Connect(function(server)
		if type(server) ~= "table" then
			return
		end
		for k, v in server do
			local clean = Config.validateSetting(k, v)
			if clean ~= nil then
				values[k] = clean
			end
		end
		applyLocal()
	end)
	remotes.SetSetting:FireServer("__sync")
	local function hookGear()
		local g = HudController.refs and HudController.refs.gear
		if g and not g:GetAttribute("Bound") then
			g:SetAttribute("Bound", true)
			g.Activated:Connect(function()
				if gui and gui.Enabled then
					close()
				else
					open()
				end
			end)
		end
	end
	hookGear()
	local function onAdded(d)
		if d.Name == "SettingsButton" then
			task.defer(hookGear)
		end
	end
	if HudController.top then
		HudController.top.DescendantAdded:Connect(onAdded)
	end
	HudController.gui.DescendantAdded:Connect(function(d)
		onAdded(d)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.ButtonSelect then
			if gui and gui.Enabled then
				close()
			else
				open()
			end
		end
	end)
end

return SettingsController
