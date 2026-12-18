local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Progress = require(Shared.Progress)
local T = require(Shared.Ui.Theme)
local W = require(Shared.Ui.Widgets)
local Scale = require(Shared.Ui.Scale)
local SummaryPanel = require(Shared.Ui.SummaryPanel)
local SoundController = require(script.Parent.SoundController)
local NotifyController = require(script.Parent.NotifyController)
local HudController = require(script.Parent.HudController)
local LifeController = require(script.Parent.LifeController)

local player = Players.LocalPlayer

local ProgressController = {}

local remotes
local gui, refs

local function unlocksAt(rank)
	local out = {}
	for _, kind in { "Classes", "Camels", "Gear" } do
		for _, e in Progress[string.upper(kind)] do
			if e.rank == rank and e.price > 0 then
				table.insert(out, e.name or e.id)
			end
		end
	end
	return out
end

local function build()
	local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
	gui = Instance.new("ScreenGui")
	gui.Name = "KervanSummary"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 9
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
		local sc = math.min(Scale.of(sz.X, sz.Y, touch), (sz.Y - 12) / SummaryPanel.H)
		ui.Scale = sc
		layer.Size = UDim2.fromScale(1 / sc, 1 / sc)
	end
	fit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

	refs = SummaryPanel.build(layer, touch)

	refs.home.Activated:Connect(function()
		SoundController.play("click", 0.6)
		remotes.Katar:FireServer("home")
		refs.home.Active = false
	end)
	RunService.Heartbeat:Connect(function()
		local at = Workspace:GetAttribute("HomeAt")
		local text = SummaryPanel.homeText(if at then at - Workspace:GetServerTimeNow() else nil)
		if refs.homeLabel.Text ~= text then
			refs.homeLabel.Text = text
		end
	end)
end

local function chip(id)
	local a = Progress.ACH_BY[id]
	if not a then
		return
	end
	local c = W.chip(refs.chips, id, UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 0, 34), { z = 5, tr = 0.1 })
	c.AutomaticSize = Enum.AutomaticSize.X
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 38), UDim.new(0, 12)
	pad.Parent = c
	W.image(c, "Icon", "trophy", UDim2.new(0, -32, 0.5, 0), UDim2.new(0, 26, 0, 26), { anchor = Vector2.new(0, 0.5), z = 6 })
	local l = W.text(c, "Name", UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 1, 0), a.name, { font = T.title, size = 17, color = T.gold, z = 7 })
	l.AutomaticSize = Enum.AutomaticSize.X
end

local function summary(s)
	LifeController.hide()
	if HudController.gui then
		HudController.gui.Enabled = false
	end
	SummaryPanel.fill(refs, s)
	local before, after = s.meritBefore or 0, s.meritAfter or 0
	local r0 = Progress.rank(before)
	local r1, into, span = Progress.rank(after)
	refs.rank.Text = "RANK " .. r1
	refs.gain.Text = "+" .. (s.merit or 0) .. " merit" .. (if s.bonus and #s.bonus > 0 then "  (" .. table.concat(s.bonus, ", ") .. ")" else "")
	local from = if r1 > r0 then 0 else math.clamp((before - Progress.need(r1)) / math.max(span, 1), 0, 1)
	refs.fill.Size = UDim2.new(from, 0, 1, 0)
	TweenService:Create(refs.fill, TweenInfo.new(1.4, Enum.EasingStyle.Quad), { Size = UDim2.new(if span > 0 then math.clamp(into / span, 0, 1) else 1, 0, 1, 0) }):Play()
	if r1 > r0 then
		local u = unlocksAt(r1)
		refs.up.Text = "Rank up! " .. (if #u > 0 then "Yusuf now offers: " .. table.concat(u, ", ") else "Keep riding")
		task.delay(1.4, SoundController.play, "rankup", 0.6)
	else
		refs.up.Text = string.format("%d merit to rank %d", math.max(span - into, 0), r1 + 1)
	end
	for _, c in refs.chips:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	for _, id in s.achieved or {} do
		chip(id)
	end
	refs.home.Active = true
	gui.Enabled = true
	for _, f in { refs.panel, refs.panel.Parent and refs.panel.Parent:FindFirstChild("PanelShadow") } do
		if f then
			local to = f.Position
			f.Position = to + UDim2.new(0, 0, 0.06, 0)
			TweenService:Create(f, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Position = to }):Play()
		end
	end
	if UIS.GamepadEnabled then
		GuiService.SelectedObject = refs.home
	end
end

local function achieved(id)
	local a = Progress.ACH_BY[id]
	if not a then
		return
	end
	SoundController.play("achieve", 0.55)
	NotifyController.push("Achievement: " .. a.name, a.text or "", "good", "trophy", 5)
end

function ProgressController.start()
	remotes = Net.client()
	remotes.Progress.OnClientEvent:Connect(function(kind, a)
		if kind == "achieved" then
			achieved(a)
		elseif kind == "summary" and Config.isJourney() then
			summary(a)
		end
	end)
	if Config.isJourney() then
		build()
	end
end

return ProgressController
