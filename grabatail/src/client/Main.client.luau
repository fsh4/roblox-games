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
local Hub = require(folder.Hub)
local Input = require(folder.Input)
local Net = require(folder.Net)
local Others = require(folder.Others)
local Preload = require(folder.Preload)
local Run = require(folder.Run)
local Sky = require(folder.Sky)
local Audio = require(folder.Sound)
local Store = require(folder.Store)
local Menu = require(folder.UI.Menu)
local Panels = require(folder.UI.Panels)

Input.start()
Store.start()
Avatar.start()
Others.start()
Run.start()
Panels.start()
Menu.start()
Hub.start()
Preload.start()

Panels.Again = function(world)
	Run.begin(world, true)
end
Panels.Home = Run.home

table.insert(Run.Changed, function(state)
	local on = state == "Hub"
	GuiService.TouchControlsEnabled = on
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, on)
	end)
end)

ContextActionService:BindAction("TailAsk", function(_, state)
	if state == Enum.UserInputState.Begin and Run.State == "Hub" then
		Menu.press()
	end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.E, Enum.KeyCode.ButtonX)

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

Sky.set(1, 0)
Net.open()
Audio.song("Fair")

local function greet()
	local profile = Store.Profile
	if profile and profile.Runs > 0 and profile.Gift.Open then
		while Players.LocalPlayer:GetAttribute("Loaded") ~= 1 do
			task.wait(0.1)
		end
		task.wait(1.6)
		if Run.State == "Hub" and Menu.free() then
			Panels.openGift()
		end
	end
end
local greeted = false
Store.watch(function(_, keys)
	if keys.All and not greeted then
		greeted = true
		task.spawn(greet)
	end
end)
