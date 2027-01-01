--!strict
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local folder = script.Parent
local Avatar = require(folder.Avatar)
local Camera = require(folder.Camera)
local Hub = require(folder.Hub)
local Input = require(folder.Input)
local Net = require(folder.Net)
local Others = require(folder.Others)
local Preload = require(folder.Preload)
local Report = require(folder.Report)
local Run = require(folder.Run)
local Sky = require(folder.Sky)
local Audio = require(folder.Sound)
local Store = require(folder.Store)
local Weather = require(folder.Weather)
local Menu = require(folder.UI.Menu)
local Modal = require(folder.UI.Modal)
local Result = require(folder.UI.Result)
require(folder.UI.TextLock)
local Toast = require(folder.UI.Toast)

Report.start()
Input.start()
Store.start()
Avatar.start()
local PetEscape = require(folder.PetEscape)
require(folder.EventRunners).start(Run.road)
PetEscape.start()
local JarDonation = require(folder.UI.JarDonation)
require(folder.PawJar).start()
Others.start()
Run.start()
Toast.start()
Menu.start()
Hub.start()
Camera.guard()
require(folder.UI.Stay).start()
Preload.start()

Result.Again = function(world)
	if not Run.begin(world, true) then
		Run.home()
	end
end
Result.Home = Run.home

table.insert(Run.Changed, function(state)
	local on = state == "Hub"
	GuiService.TouchControlsEnabled = on
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, on)
	end)
end)

ContextActionService:BindAction("TailAsk", function(_, state)
	if state == Enum.UserInputState.Begin and Run.State == "Hub" and not PetEscape.near() and not JarDonation.near() and not Players.LocalPlayer:GetAttribute("JarThrow") and not Players.LocalPlayer:GetAttribute("PetThrow") then
		Menu.press()
	end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.E, Enum.KeyCode.ButtonX)

ContextActionService:BindAction("PanelShut", function(_, state)
	if Modal.Current and not Modal.Current.Hold then
		if state == Enum.UserInputState.Begin then
			Modal.shut()
		end
		return Enum.ContextActionResult.Sink
	end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.ButtonB, Enum.KeyCode.Q)

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

local again = Instance.new("BindableEvent")
again.Event:Connect(Run.reset)
task.spawn(function()
	for _ = 1, 20 do
		if pcall(StarterGui.SetCore, StarterGui, "ResetButtonCallback", again) then
			break
		end
		task.wait(0.5)
	end
end)

Sky.set(1, 0)
Weather.start()
Net.open()
Audio.song("Fair")
