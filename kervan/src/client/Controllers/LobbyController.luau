-- Lobby on the client: a plaque over every caravan carpet (who leads it, count, friends only, timer), the party
-- plate while you are in one (the leader sets size, privacy and START), the loading screen for the teleport.
-- (The shop is the merchant at the SUPPLIES stall: ShopController.)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local T = require(Shared.Ui.Theme)
local CaravanPanel = require(Shared.Ui.CaravanPanel)
local HudController = require(script.Parent.HudController)

local K = Config.CARAVAN
local player = Players.LocalPlayer
local LobbyController = {}

local remotes
local plaques = {} -- anchor -> { count, timer }
local panel
local current
local meReady = false
local loadingSet = false

local function plaque(anchor, folder)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Caravan" .. tostring(anchor:GetAttribute("CaravanIndex"))
	bb.Adornee = anchor
	bb.Size = UDim2.fromOffset(220, 90)
	bb.StudsOffset = Vector3.new(0, 10.5, 0)
	bb.MaxDistance = 140
	bb.LightInfluence = 0
	bb.Parent = folder
	local lead = Instance.new("TextLabel")
	lead.BackgroundTransparency = 1
	lead.Size = UDim2.new(1, 0, 0, 24)
	lead.FontFace = T.title
	lead.TextSize = 20
	lead.TextColor3 = T.sub
	lead.Parent = bb
	local s0 = Instance.new("UIStroke")
	s0.Thickness = 2.5
	s0.Color = T.ink
	s0.Parent = lead
	local count = Instance.new("TextLabel")
	count.BackgroundTransparency = 1
	count.Position = UDim2.fromOffset(0, 24)
	count.Size = UDim2.new(1, 0, 0, 38)
	count.FontFace = T.num
	count.TextSize = 32
	count.TextColor3 = T.cream
	count.Parent = bb
	local s1 = Instance.new("UIStroke")
	s1.Thickness = 3
	s1.Color = T.ink
	s1.Parent = count
	local timer = Instance.new("TextLabel")
	timer.BackgroundTransparency = 1
	timer.Position = UDim2.fromOffset(0, 62)
	timer.Size = UDim2.new(1, 0, 0, 26)
	timer.FontFace = T.title
	timer.TextSize = 22
	timer.TextColor3 = T.gold
	timer.Parent = bb
	local s2 = Instance.new("UIStroke")
	s2.Thickness = 2.5
	s2.Color = T.ink
	s2.Parent = timer
	plaques[anchor] = { lead = lead, count = count, timer = timer }
end

local function refreshPlaque(anchor, p)
	local n = anchor:GetAttribute("Count") or 0
	local size = anchor:GetAttribute("Size") or K.SIZE
	local t = anchor:GetAttribute("Timer") or -1
	local leader = anchor:GetAttribute("Leader") or ""
	local friends = anchor:GetAttribute("Friends") == true
	p.lead.Text = if n == 0 then "" elseif friends then leader .. "  ·  friends only" else leader
	p.lead.TextColor3 = if friends then T.frost else T.sub
	p.count.Text = string.format("%d/%d", n, size)
	p.count.TextColor3 = if n >= size then T.gold else T.cream
	p.timer.Text = if anchor:GetAttribute("Leaving") then "Setting out" elseif n == 0 then "Step on to lead" elseif n >= size then "Full" elseif t >= 0 then string.format("0:%02d", t) else ""
end

local function loadingScreen()
	local g = Instance.new("ScreenGui")
	g.Name = "KervanTeleport"
	g.IgnoreGuiInset = true
	g.DisplayOrder = 100
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = T.woodBottom
	bg.Parent = g
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(T.panelTop, T.woodBottom)
	grad.Parent = bg
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, 0.45)
	title.Size = UDim2.new(0.8, 0, 0, 80)
	title.FontFace = T.title
	title.TextScaled = true
	title.TextColor3 = T.gold
	title.Text = "The caravan sets out"
	title.Parent = bg
	local sub = title:Clone()
	sub.Position = UDim2.fromScale(0.5, 0.56)
	sub.Size = UDim2.new(0.8, 0, 0, 34)
	sub.TextColor3 = T.sub
	sub.Text = "Keep your water close"
	sub.Parent = bg
	return g
end

local function updatePanel()
	local i = player:GetAttribute("CaravanZone") or 0
	local anchor
	for a in plaques do
		if a:GetAttribute("CaravanIndex") == i then
			anchor = a
		end
	end
	local layer = HudController.root
	if not anchor or not layer then
		current = nil
		meReady = false
		if panel then
			local shadow = panel.plate.Parent and panel.plate.Parent:FindFirstChild("CaravanPanelShadow")
			if shadow then
				shadow:Destroy()
			end
			panel.plate:Destroy()
			panel = nil
		end
		return
	end
	if not panel or not panel.plate:IsDescendantOf(layer) then
		local UIS = game:GetService("UserInputService")
		panel = CaravanPanel.build(layer, UIS.TouchEnabled and not UIS.KeyboardEnabled)
		panel.ready.Activated:Connect(function()
			if player:GetAttribute("CaravanLeader") then
				remotes.Caravan:FireServer("start")
			else
				meReady = not meReady
				remotes.Caravan:FireServer("ready")
			end
		end)
		panel.minus.Activated:Connect(function()
			remotes.Caravan:FireServer("size", (current and current:GetAttribute("Size") or K.SIZE) - 1)
		end)
		panel.plus.Activated:Connect(function()
			remotes.Caravan:FireServer("size", (current and current:GetAttribute("Size") or K.SIZE) + 1)
		end)
		panel.privacy.Activated:Connect(function()
			remotes.Caravan:FireServer("friends", not (current and current:GetAttribute("Friends") == true))
		end)
		panel.leave.Activated:Connect(function()
			remotes.Caravan:FireServer("leave")
		end)
		panel.invite.Activated:Connect(function()
			task.spawn(function()
				local Social = game:GetService("SocialService")
				local ok, can = pcall(Social.CanSendGameInviteAsync, Social, player)
				if ok and can then
					pcall(Social.PromptGameInvite, Social, player)
				else
					HudController.showHint("Invites are not available on this account", 3)
				end
			end)
		end)
	end
	current = anchor
	local leaving = anchor:GetAttribute("Leaving") == true
	if (anchor:GetAttribute("Ready") or 0) == 0 then
		meReady = false
	end
	CaravanPanel.apply(panel, {
		count = anchor:GetAttribute("Count") or 0,
		size = anchor:GetAttribute("Size") or K.SIZE,
		ready = anchor:GetAttribute("Ready") or 0,
		timer = anchor:GetAttribute("Timer"),
		leaving = leaving,
		leader = anchor:GetAttribute("Leader") or "",
		isLeader = player:GetAttribute("CaravanLeader") == true,
		friends = anchor:GetAttribute("Friends") == true,
		meReady = meReady,
		max = K.SIZE,
	})
	if leaving and not loadingSet then
		loadingSet = true
		pcall(TeleportService.SetTeleportGui, TeleportService, loadingScreen())
	elseif not leaving then
		loadingSet = false
	end
end

function LobbyController.start()
	if Config.isJourney() then
		return
	end
	remotes = Net.client()
	local folder = Instance.new("Folder")
	folder.Name = "KervanCaravans"
	folder.Parent = player:WaitForChild("PlayerGui")
	local lobby = Workspace:WaitForChild("Lobby", 30)
	if lobby then
		for _, d in lobby:GetDescendants() do
			if d:IsA("BasePart") and d.Name == "CaravanZone" then
				plaque(d, folder)
			end
		end
	end
	task.spawn(function()
		local t0 = os.clock()
		while player:GetAttribute("DailyBonus") == nil and os.clock() - t0 < 20 do
			task.wait(0.5)
		end
		if player:GetAttribute("DailyBonus") == true then
			task.wait(4)
			HudController.showHint("Daily bonus: your first caravan today pays double merit", 7)
		end
	end)
	player:GetAttributeChangedSignal("CaravanNotice"):Connect(function()
		local msg = player:GetAttribute("CaravanNotice")
		if msg then
			HudController.showHint(msg, 3)
		end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then
			return
		end
		acc = 0
		for a, p in plaques do
			refreshPlaque(a, p)
		end
		updatePanel()
	end)
end

return LobbyController
