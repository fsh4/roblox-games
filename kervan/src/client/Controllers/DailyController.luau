-- The daily gift in the lobby: a round gift button beside the group button, a gold dot while today's gift waits. The
-- panel opens only when tapped; returning players get one quiet notice line per visit and nothing else.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Daily = require(Shared.Daily)
local Net = require(Shared.Net)
local Panel = require(Shared.Ui.DailyPanel)
local Scale = require(Shared.Ui.Scale)
local HudController = require(script.Parent.HudController)
local NotifyController = require(script.Parent.NotifyController)
local SoundController = require(script.Parent.SoundController)

local DailyController = {}

local player = Players.LocalPlayer
local remotes
local gui, refs
local pending = false

local function ready(): boolean
	return player:GetAttribute("DailyReady") == true
end

local function paint()
	local dot = HudController.refs and HudController.refs.dailyBadge
	if dot then
		dot.Visible = ready()
	end
	if refs and gui.Enabled then
		Panel.fill(refs, player:GetAttribute("DailyCount") or 0, ready(), Daily.leftText(Workspace:GetServerTimeNow()))
	end
end

local function close()
	if gui then
		gui.Enabled = false
	end
end

local function claim()
	if not ready() then
		close()
	elseif not pending then
		pending = true
		remotes.Daily:FireServer()
		task.delay(4, function()
			pending = false
		end)
	end
end

local function open()
	if not gui then
		gui = Instance.new("ScreenGui")
		gui.Name = "KervanDaily"
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 10
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
		gui.Parent = player:WaitForChild("PlayerGui")
	end
	gui:ClearAllChildren()
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.Parent = gui
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local size = gui.AbsoluteSize
	local s = Scale.panel(size.X, size.Y, touch, Panel.H, Panel.W)
	local scale = Instance.new("UIScale")
	scale.Scale = s
	scale.Parent = root
	root.Size = UDim2.fromScale(1 / s, 1 / s)
	refs = Panel.build(root)
	refs.close.Activated:Connect(close)
	refs.claim.Activated:Connect(claim)
	gui.Enabled = true
	paint()
end

local function hookButton()
	local b = HudController.refs and HudController.refs.daily
	if b and not b:GetAttribute("Bound") then
		b:SetAttribute("Bound", true)
		b.Activated:Connect(function()
			if gui and gui.Enabled then
				close()
			else
				open()
			end
		end)
		paint()
	end
end

function DailyController.start()
	if Workspace:GetAttribute("Mode") == "Journey" then
		return
	end
	remotes = Net.client()
	remotes.Daily.OnClientEvent:Connect(function(slot)
		pending = false
		local g = Daily.GIFTS[slot]
		if g then
			SoundController.play(if g.silver then "coins" else "pop", 0.6)
			NotifyController.push(Panel.giftName(g), if g.silver then "daily gift" else "rides on your camel next journey", if g.silver then "silver" else "item")
		end
		paint()
	end)
	for _, name in { "DailyReady", "DailyCount" } do
		player:GetAttributeChangedSignal(name):Connect(paint)
	end
	table.insert(HudController.topListeners, function()
		task.defer(hookButton)
	end)
	hookButton()
	task.delay(Daily.NUDGE_AFTER, function()
		if ready() and player:GetAttribute("DailyNudge") and not (gui and gui.Enabled) then
			NotifyController.push("Daily gift ready", "tap the gift at the top", "silver")
		end
	end)
end

return DailyController
