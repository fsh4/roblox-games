-- Dead on the road (step 8d): black bars close in, a skull, YOU DIED and how; the camera follows the travellers still
-- standing (arrows / A-D / L1-R1 / the side buttons switch). A friend can bring you back with a bandage; you can
-- also leave the caravan (tap twice) and go back to the Han. Your own body's Revive prompt is hidden from you.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local T = require(Shared.Ui.Theme)
local W = require(Shared.Ui.Widgets)
local Scale = require(Shared.Ui.Scale)
local HudController = require(script.Parent.HudController)
local SoundController = require(script.Parent.SoundController)

local player = Players.LocalPlayer

local LifeController = {}

local gui, refs
local remotes
local watching = 1
local leaveArmed = 0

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
	refs.who.Text = "WATCHING  " .. string.upper(t.p.DisplayName)
	refs.left.Visible, refs.right.Visible = #list > 1, #list > 1
	refs.hint.Text = "A friend can revive you: they hold Revive at your body with a bandage"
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
	gui.DisplayOrder = 8
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")
	local top = W.box(gui, "BarTop", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0.12, 0), T.ink, { z = 1 })
	local bottom = W.box(gui, "BarBottom", UDim2.new(0, 0, 1, 0), UDim2.new(1, 0, 0.16, 0), T.ink, { anchor = Vector2.new(0, 1), z = 1 })
	local tint = W.box(gui, "Tint", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), Color3.fromRGB(70, 8, 4), { tr = 0.78, z = 0 })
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
	refs = { top = top, bottom = bottom, tint = tint }
	refs.skull = W.image(layer, "Skull", "skull", UDim2.new(0.5, 0, 0.2, 0), UDim2.new(0, 72, 0, 72), { anchor = Vector2.new(0.5, 0.5), z = 5 })
	refs.title = W.text(layer, "Title", UDim2.new(0.5, 0, 0.2, 44), UDim2.new(0, 600, 0, 70), "YOU DIED", { font = T.title, size = 64, color = T.health, alignX = Enum.TextXAlignment.Center, anchor = Vector2.new(0.5, 0), z = 5, strokeThick = 4 })
	refs.cause = W.text(layer, "Cause", UDim2.new(0.5, 0, 0.2, 116), UDim2.new(0, 600, 0, 30), "", { font = T.body, size = 24, color = T.sub, alignX = Enum.TextXAlignment.Center, anchor = Vector2.new(0.5, 0), z = 5 })
	refs.hint = W.text(layer, "Hint", UDim2.new(0.5, 0, 1, -128), UDim2.new(0, 700, 0, 26), "", { font = T.body, size = 20, color = T.gold, alignX = Enum.TextXAlignment.Center, anchor = Vector2.new(0.5, 0), z = 5 })
	refs.who = W.text(layer, "Who", UDim2.new(0.5, 0, 1, -92), UDim2.new(0, 420, 0, 40), "", { font = T.title, size = 28, alignX = Enum.TextXAlignment.Center, anchor = Vector2.new(0.5, 0), z = 5, strokeThick = 3 })
	local d = if touch then 60 else 48
	refs.left = W.button(layer, "Prev", UDim2.new(0.5, -250, 1, -72), UDim2.new(0, d, 0, d), T.tabOff, { anchor = Vector2.new(0.5, 0.5), corner = d / 2, z = 6 })
	W.text(refs.left, "L", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "<", { font = T.title, size = 30, alignX = Enum.TextXAlignment.Center, z = 9 })
	refs.right = W.button(layer, "Next", UDim2.new(0.5, 250, 1, -72), UDim2.new(0, d, 0, d), T.tabOff, { anchor = Vector2.new(0.5, 0.5), corner = d / 2, z = 6 })
	W.text(refs.right, "R", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), ">", { font = T.title, size = 30, alignX = Enum.TextXAlignment.Center, z = 9 })
	refs.leave = W.button(layer, "Leave", UDim2.new(1, -24, 1, -24), UDim2.new(0, if touch then 250 else 230, 0, if touch then 60 else 52), T.madder, { anchor = Vector2.new(1, 1), corner = 14, z = 6 })
	refs.leaveLabel = W.text(refs.leave, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "LEAVE CARAVAN", { font = T.title, size = 22, alignX = Enum.TextXAlignment.Center, z = 9 })
	refs.left.Activated:Connect(function()
		watch(-1)
	end)
	refs.right.Activated:Connect(function()
		watch(1)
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

local function show(dead)
	if dead then
		refs.cause.Text = player:GetAttribute("DeathCause") or ""
		refs.leaveLabel.Text = "LEAVE CARAVAN"
		gui.Enabled = true
		if HudController.gui then
			HudController.gui.Enabled = false
		end
		refs.top.Size = UDim2.new(1, 0, 0, 0)
		refs.bottom.Size = UDim2.new(1, 0, 0, 0)
		TweenService:Create(refs.top, TweenInfo.new(0.8, Enum.EasingStyle.Quad), { Size = UDim2.new(1, 0, 0.12, 0) }):Play()
		TweenService:Create(refs.bottom, TweenInfo.new(0.8, Enum.EasingStyle.Quad), { Size = UDim2.new(1, 0, 0.16, 0) }):Play()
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
