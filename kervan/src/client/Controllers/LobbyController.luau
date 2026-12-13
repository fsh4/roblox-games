-- Lobby on the client: a count / timer plaque over every caravan carpet, the READY / LEAVE plate while you stand
-- on one, the loading screen for the teleport, and the Shop (prompt and tile).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local ProximityPromptService = game:GetService("ProximityPromptService")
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
local loadingSet = false

local function plaque(anchor, folder)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Caravan" .. tostring(anchor:GetAttribute("CaravanIndex"))
	bb.Adornee = anchor
	bb.Size = UDim2.fromOffset(150, 64)
	bb.StudsOffset = Vector3.new(0, 10.5, 0)
	bb.MaxDistance = 140
	bb.LightInfluence = 0
	bb.Parent = folder
	local count = Instance.new("TextLabel")
	count.BackgroundTransparency = 1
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
	timer.Position = UDim2.fromOffset(0, 36)
	timer.Size = UDim2.new(1, 0, 0, 26)
	timer.FontFace = T.title
	timer.TextSize = 22
	timer.TextColor3 = T.gold
	timer.Parent = bb
	local s2 = Instance.new("UIStroke")
	s2.Thickness = 2.5
	s2.Color = T.ink
	s2.Parent = timer
	plaques[anchor] = { count = count, timer = timer }
end

local function refreshPlaque(anchor, p)
	local n = anchor:GetAttribute("Count") or 0
	local t = anchor:GetAttribute("Timer") or -1
	p.count.Text = string.format("%d/%d", n, K.SIZE)
	p.count.TextColor3 = if n >= K.SIZE then T.gold else T.cream
	p.timer.Text = if anchor:GetAttribute("Leaving") then "Setting out" elseif t >= 0 then string.format("0:%02d", t) else "Step on to join"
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
			remotes.Caravan:FireServer("ready")
		end)
		panel.leave.Activated:Connect(function()
			remotes.Caravan:FireServer("leave")
		end)
	end
	local leaving = anchor:GetAttribute("Leaving") == true
	panel.title.Text = "CARAVAN " .. tostring(i)
	panel.status.Text = CaravanPanel.statusText(anchor:GetAttribute("Count") or 0, K.SIZE, anchor:GetAttribute("Ready") or 0, anchor:GetAttribute("Timer"), leaving)
	panel.ready.Visible = not leaving
	panel.leave.Visible = not leaving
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
	local function shopSoon()
		HudController.showHint("The shop opens in a coming update", 2.5)
	end
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "ShopPrompt" then
			shopSoon()
		end
	end)
	local function bindShop()
		local b = HudController.refs and HudController.refs.shop
		if b and not b:GetAttribute("Bound") then
			b:SetAttribute("Bound", true)
			b.Activated:Connect(shopSoon)
		end
	end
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
		bindShop()
	end)
end

return LobbyController
