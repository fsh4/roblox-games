-- Dead on the road (step 8d): black bars close in, a skull, YOU DIED and how; the camera follows the travellers still
-- standing (arrows / A-D / L1-R1 / the side buttons switch). A friend can bring you back with a bandage; you can
-- also leave the caravan (tap twice) and go back to the Han. Your own body's Revive prompt is hidden from you.
-- 8d2: once a caravan GET UP brings you back alone (a saved revive, or 19 Robux); while everyone is down a countdown
-- shows how long the caravan waits for it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local T = require(Shared.Ui.Theme)
local W = require(Shared.Ui.Widgets)
local Scale = require(Shared.Ui.Scale)
local DeathPanel = require(Shared.Ui.DeathPanel)
local HudController = require(script.Parent.HudController)
local SoundController = require(script.Parent.SoundController)

local player = Players.LocalPlayer

local LifeController = {}

local gui, refs
local grey: ColorCorrectionEffect?, blur: BlurEffect?
local remotes
local watching = 1
local leaveArmed = 0
local mood: (boolean) -> ()

local function living()
	local out = {}
	for _, p in Players:GetPlayers() do
		if p ~= player and p:GetAttribute("Dead") ~= true then
			local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				table.insert(out, { p = p, hum = hum })
			end
		end
	end
	table.sort(out, function(a, b)
		return a.p.UserId < b.p.UserId
	end)
	return out
end

local function watch(dir)
	local list = living()
	local cam = Workspace.CurrentCamera
	if #list == 0 then
		refs.who.Text = "Nobody is left standing"
		refs.left.Visible, refs.right.Visible = false, false
		refs.hint.Text = "The caravan is lost"
		return
	end
	watching = (watching - 1 + (dir or 0)) % #list + 1
	local t = list[watching]
	cam.CameraType = Enum.CameraType.Custom
	cam.CameraSubject = t.hum
	refs.who.Text = string.upper(t.p.DisplayName)
	refs.left.Visible, refs.right.Visible = #list > 1, #list > 1
	refs.hint.Text = "A friend can revive you with a bandage"
end

local function hideOwnPrompt()
	for _, d in Workspace:GetDescendants() do
		if d:IsA("ProximityPrompt") and d:GetAttribute("NotFor") == player.UserId then
			d.Enabled = false
		end
	end
end

local function build()
	local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
	gui = Instance.new("ScreenGui")
	gui.Name = "KervanDeath"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.DisplayOrder = 8
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")
	local layer = Instance.new("Frame")
	layer.Name = "Root"
	layer.BackgroundTransparency = 1
	layer.Parent = gui
	local ui = Instance.new("UIScale")
	ui.Parent = layer
	local function fit()
		local sz = gui.AbsoluteSize
		local sc = Scale.of(sz.X, sz.Y, touch)
		ui.Scale = sc
		layer.Size = UDim2.fromScale(1 / sc, 1 / sc)
	end
	fit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	refs = DeathPanel.build(layer, touch)
	grey = Instance.new("ColorCorrectionEffect")
	grey.Name = "KervanDeath"
	grey.Enabled = false
	grey.Parent = Lighting
	blur = Instance.new("BlurEffect")
	blur.Name = "KervanDeath"
	blur.Size = 0
	blur.Enabled = false
	blur.Parent = Lighting
	refs.left.Activated:Connect(function()
		watch(-1)
	end)
	refs.right.Activated:Connect(function()
		watch(1)
	end)
	refs.getUp = W.button(layer, "GetUp", UDim2.new(1, -24, 1, if touch then -96 else -88), UDim2.new(0, if touch then 250 else 230, 0, if touch then 60 else 52), T.green, { anchor = Vector2.new(1, 1), corner = 14, z = 6 })
	refs.getUpLabel = W.text(refs.getUp, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "GET UP", { font = T.title, size = 22, alignX = Enum.TextXAlignment.Center, z = 9 })
	refs.getUp.Activated:Connect(function()
		if player:GetAttribute("SelfRevived") ~= true then
			remotes.Life:FireServer("selfrevive")
			SoundController.play("click", 0.5)
		end
	end)
	refs.leave.Activated:Connect(function()
		if os.clock() < leaveArmed then
			remotes.Life:FireServer("leave")
			refs.leaveLabel.Text = "LEAVING..."
		else
			leaveArmed = os.clock() + 3
			refs.leaveLabel.Text = "TAP AGAIN TO LEAVE"
			task.delay(3, function()
				if os.clock() >= leaveArmed and refs.leaveLabel.Text ~= "LEAVING..." then
					refs.leaveLabel.Text = "LEAVE CARAVAN"
				end
			end)
		end
	end)
end

local function bind(on)
	if on then
		ContextActionService:BindActionAtPriority("KervanSpectate", function(_, st, input)
			if st ~= Enum.UserInputState.Begin then
				return Enum.ContextActionResult.Pass
			end
			local k = input.KeyCode
			if k == Enum.KeyCode.Left or k == Enum.KeyCode.A or k == Enum.KeyCode.ButtonL1 then
				watch(-1)
			else
				watch(1)
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.A, Enum.KeyCode.D, Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1)
	else
		ContextActionService:UnbindAction("KervanSpectate")
	end
end

-- GET UP: the saved revive is free, otherwise the price; gone once used this caravan
function LifeController.getUpText(credits: number, used: boolean): string?
	if used then
		return nil
	end
	return if credits > 0 then "GET UP  (SAVED)" else "GET UP  R$ 19"
end

local function refreshGetUp()
	local text = LifeController.getUpText((player:GetAttribute("ReviveCredits") :: number?) or 0, player:GetAttribute("SelfRevived") == true)
	refs.getUp.Visible = text ~= nil
	if text then
		refs.getUpLabel.Text = text
	end
end

local function countdown()
	if not gui.Enabled then
		return
	end
	local at = Workspace:GetAttribute("WipeAt") :: number?
	if at then
		local left = math.max(0, math.ceil(at - Workspace:GetServerTimeNow()))
		refs.hint.Text = string.format("Everyone is down  ·  the caravan is lost in <font color=\"#FF6A5A\">%d</font>", left)
	end
end

-- the world loses its colour and softens while you are down; the title drops in
mood = function(on: boolean)
	if not grey or not blur then
		return
	end
	local info = TweenInfo.new(if on then 1.2 else 0.4, Enum.EasingStyle.Quad)
	grey.Enabled, blur.Enabled = true, true
	TweenService:Create(grey, info, { Saturation = if on then -0.85 else 0, Contrast = if on then 0.08 else 0, Brightness = if on then -0.04 else 0 }):Play()
	TweenService:Create(blur, info, { Size = if on then 6 else 0 }):Play()
	if on and refs then
		local sc = refs.title:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		sc.Scale = 1.25
		sc.Parent = refs.title
		refs.title.TextTransparency = 1
		TweenService:Create(sc, TweenInfo.new(0.7, Enum.EasingStyle.Quint), { Scale = 1 }):Play()
		TweenService:Create(refs.title, TweenInfo.new(0.5), { TextTransparency = 0 }):Play()
	elseif not on then
		task.delay(0.45, function()
			if player:GetAttribute("Dead") ~= true and grey and blur then
				grey.Enabled, blur.Enabled = false, false
			end
		end)
	end
end

local function show(dead)
	if dead then
		refreshGetUp()
		refs.cause.Text = DeathPanel.causeText(player:GetAttribute("DeathCause"))
		refs.leaveLabel.Text = "LEAVE CARAVAN"
		refs.hint.Text = "A friend can revive you with a bandage"
		gui.Enabled = true
		if HudController.gui then
			HudController.gui.Enabled = false
		end
		mood(true)
		SoundController.play("death", 0.7)
		hideOwnPrompt()
		bind(true)
		task.delay(2.5, function()
			if player:GetAttribute("Dead") == true then
				watch(0)
			end
		end)
	else
		bind(false)
		mood(false)
		gui.Enabled = false
		if HudController.gui then
			HudController.gui.Enabled = true
		end
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			Workspace.CurrentCamera.CameraSubject = hum
		end
	end
end

-- the summary screen takes over
function LifeController.hide()
	if gui then
		gui.Enabled = false
		bind(false)
		mood(false)
	end
end

function LifeController.start()
	if not Config.isJourney() then
		return
	end
	remotes = Net.client()
	build()
	player:GetAttributeChangedSignal("Dead"):Connect(function()
		show(player:GetAttribute("Dead") == true)
	end)
	player:GetAttributeChangedSignal("ReviveCredits"):Connect(refreshGetUp)
	player:GetAttributeChangedSignal("SelfRevived"):Connect(refreshGetUp)
	local tick = 0
	RunService.Heartbeat:Connect(function(dt)
		tick += dt
		if tick >= 0.25 then
			tick = 0
			countdown()
		end
	end)
	Workspace.DescendantAdded:Connect(function(d)
		if d:IsA("ProximityPrompt") and d:GetAttribute("NotFor") == player.UserId then
			d.Enabled = false
		end
	end)
	Players.PlayerRemoving:Connect(function()
		if gui.Enabled then
			task.defer(watch, 0)
		end
	end)
	for _, p in Players:GetPlayers() do
		p:GetAttributeChangedSignal("Dead"):Connect(function()
			if gui.Enabled then
				watch(0)
			end
		end)
	end
	Players.PlayerAdded:Connect(function(p)
		p:GetAttributeChangedSignal("Dead"):Connect(function()
			if gui.Enabled then
				watch(0)
			end
		end)
	end)
end

return LifeController
