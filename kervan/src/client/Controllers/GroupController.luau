-- The group gift in the lobby (v50): a round button with the group's picture sits next to the settings button; it
-- opens a popup, "Join our group for +250 Silver", with a CLAIM button. Not in the group yet: Roblox's own join
-- popup opens, and the claim goes again once joined. After the gift Roblox offers to send notifications from the
-- game. The popup only opens when the player taps the button. Also shows the welcome gift card. The server
-- decides everything; this only asks and draws.
local ExperienceNotificationService = game:GetService("ExperienceNotificationService")
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Group = require(Shared.Group)
local Net = require(Shared.Net)
local Panel = require(Shared.Ui.GroupPanel)
local Scale = require(Shared.Ui.Scale)
local HudController = require(script.Parent.HudController)
local NotifyController = require(script.Parent.NotifyController)
local SoundController = require(script.Parent.SoundController)
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Welcome = require(Shared.Ui.WelcomeCard)

local GroupController = {}

local player = Players.LocalPlayer
local remotes
local gui, root, refs
local pending = false

local function claimed(): boolean
	return player:GetAttribute("GroupClaimed") == true
end

local function paintBadge()
	local b = HudController.refs and HudController.refs.groupBadge
	if b then
		b.Visible = not claimed()
	end
end

local function say(text: string)
	if refs and refs.status then
		refs.status.Text = text
	end
end

local function close()
	if gui then
		gui.Enabled = false
	end
end

local function optIn()
	task.spawn(function()
		local ok, can = pcall(ExperienceNotificationService.CanPromptOptInAsync, ExperienceNotificationService)
		if ok and can then
			pcall(ExperienceNotificationService.PromptOptIn, ExperienceNotificationService)
		end
	end)
end

local function ask(hint: boolean)
	if pending or claimed() then
		return
	end
	pending = true
	if refs then
		Panel.setState(refs, "busy")
	end
	remotes.Group:FireServer("claim", hint)
end

local function join()
	task.spawn(function()
		local ok, status = pcall(GroupService.PromptJoinAsync, GroupService, Group.ID)
		if ok and (status == Enum.GroupMembershipStatus.Joined or status == Enum.GroupMembershipStatus.AlreadyMember) then
			ask(true)
		elseif refs then
			say(if ok and status == Enum.GroupMembershipStatus.JoinRequestPending then "Your request is waiting for approval" else Group.NEED)
		end
	end)
end

local function onResult(status: string)
	pending = false
	if status == "ok" or status == "done" then
		paintBadge()
		if refs then
			Panel.setState(refs, "done")
			say(Group.CLAIMED)
		end
		if status == "ok" then
			SoundController.play("coins", 0.6)
			NotifyController.push("+" .. Group.REWARD .. " " .. Group.CURRENCY, "Thanks for joining the group", "silver", "silver")
			optIn()
		end
		return
	end
	if refs then
		Panel.setState(refs, "ready")
	end
	if status == "need" then
		say(Group.NEED)
		join()
	else
		say(Group.WAIT)
	end
end

local function open()
	if not gui then
		gui = Instance.new("ScreenGui")
		gui.Name = "KervanGroup"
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
	local scale = Instance.new("UIScale")
	scale.Parent = root
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local size = gui.AbsoluteSize
	local s = Scale.panel(size.X, size.Y, touch, Panel.H, Panel.W)
	scale.Scale = s
	root.Size = UDim2.fromScale(1 / s, 1 / s)
	refs = Panel.build(root)
	Panel.setState(refs, if claimed() then "done" else "ready")
	say(if claimed() then Group.CLAIMED else "")
	refs.close.Activated:Connect(close)
	refs.claim.Activated:Connect(function()
		if claimed() then
			close()
		elseif not pending then
			ask(false)
		end
	end)
	gui.Enabled = true
end

-- the welcome gift card: a small glass card under the top bar, the silver coin and "+250 Silver", a few seconds
function GroupController.welcome(amount: number)
	local sg = Instance.new("ScreenGui")
	sg.Name = "KervanWelcome"
	sg.ResetOnSpawn = false
	sg.DisplayOrder = 12
	sg.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	sg.Parent = player:WaitForChild("PlayerGui")
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local card = Welcome.build(sg, amount, touch)
	SoundController.play("coins", 0.6)
	local shown = UDim2.new(0.5, 0, 0, if touch then 64 else 84)
	card.Position = shown - UDim2.new(0, 0, 0, 30)
	TweenService:Create(card, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = shown }):Play()
	task.delay(Welcome.TIME, function()
		local t = TweenService:Create(card, TweenInfo.new(0.35), { Position = shown - UDim2.new(0, 0, 0, 30), GroupTransparency = 1 })
		t:Play()
		t.Completed:Wait()
		sg:Destroy()
	end)
end

local function hookButton()
	local r = HudController.refs
	local b = r and r.group
	if b and not b:GetAttribute("Bound") then
		b:SetAttribute("Bound", true)
		b.Activated:Connect(function()
			if gui and gui.Enabled then
				close()
			else
				open()
			end
		end)
		paintBadge()
	end
end

function GroupController.start()
	if Workspace:GetAttribute("Mode") == "Journey" then
		return
	end
	remotes = Net.client()
	remotes.Group.OnClientEvent:Connect(function(kind, status)
		if kind == "result" and type(status) == "string" then
			onResult(status)
		elseif kind == "welcome" and type(status) == "number" then
			GroupController.welcome(status)
		end
	end)
	player:GetAttributeChangedSignal("GroupClaimed"):Connect(paintBadge)
	hookButton()
	local function onAdded(d)
		if d.Name == "GroupButton" then
			task.defer(hookButton)
		end
	end
	if HudController.top then
		HudController.top.DescendantAdded:Connect(onAdded)
	end
	HudController.gui.DescendantAdded:Connect(onAdded)
end

return GroupController
