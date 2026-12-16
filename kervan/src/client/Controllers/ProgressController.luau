local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Progress = require(Shared.Progress)
local T = require(Shared.Ui.Theme)
local W = require(Shared.Ui.Widgets)
local Scale = require(Shared.Ui.Scale)
local SoundController = require(script.Parent.SoundController)
local NotifyController = require(script.Parent.NotifyController)
local HudController = require(script.Parent.HudController)
local LifeController = require(script.Parent.LifeController)

local player = Players.LocalPlayer

local ProgressController = {}

local remotes
local gui, refs

local HEAD = {
	arrived = { "THE CARAVAN ARRIVED", T.gold },
	lost = { "THE CARAVAN IS LOST", T.health },
	fell = { "YOUR ROAD ENDS HERE", T.health },
}

local function clock(s)
	s = math.floor(s or 0)
	return string.format("%d:%02d", s // 60, s % 60)
end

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
	W.box(gui, "Dim", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), T.ink, { tr = 0.35, z = 0 })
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

	local panel = W.wood(layer, "Panel", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, 620, 0, 520), { anchor = Vector2.new(0.5, 0.5), z = 2, corner = 16 })
	refs = { panel = panel }
	refs.title = W.text(panel, "Title", UDim2.new(0, 0, 0, 14), UDim2.new(1, 0, 0, 50), "", { font = T.title, size = 40, alignX = Enum.TextXAlignment.Center, z = 5, strokeThick = 3 })
	refs.sub = W.text(panel, "Sub", UDim2.new(0, 0, 0, 62), UDim2.new(1, 0, 0, 26), "", { font = T.body, size = 20, color = T.sub, alignX = Enum.TextXAlignment.Center, z = 5 })

	local grid = W.box(panel, "Stats", UDim2.new(0, 24, 0, 100), UDim2.new(1, -48, 0, 170), T.track, { corner = 10, tr = 0.3, z = 3 })
	refs.cells = {}
	for i = 1, 8 do
		local col, row = (i - 1) % 2, (i - 1) // 2
		local cell = W.box(grid, "Cell" .. i, UDim2.new(col * 0.5, 14, 0, 8 + row * 40), UDim2.new(0.5, -28, 0, 36), T.ink, { tr = 1, z = 4 })
		local key = W.text(cell, "Key", UDim2.new(0, 0, 0, 0), UDim2.new(0.62, 0, 1, 0), "", { font = T.body, size = 19, color = T.sub, z = 5 })
		local val = W.text(cell, "Value", UDim2.new(0.62, 0, 0, 0), UDim2.new(0.38, 0, 1, 0), "", { font = T.num, size = 22, alignX = Enum.TextXAlignment.Right, z = 5 })
		refs.cells[i] = { key = key, val = val }
	end

	W.image(panel, "MeritIcon", "merit", UDim2.new(0, 22, 0, 284), UDim2.new(0, 40, 0, 40), { z = 5 })
	refs.rank = W.text(panel, "Rank", UDim2.new(0, 70, 0, 282), UDim2.new(0, 260, 0, 24), "", { font = T.title, size = 22, color = T.gold, z = 5 })
	refs.gain = W.text(panel, "Gain", UDim2.new(1, -24, 0, 282), UDim2.new(0, 220, 0, 24), "", { font = T.num, size = 22, color = T.gold, alignX = Enum.TextXAlignment.Right, anchor = Vector2.new(1, 0), z = 5 })
	local track = W.box(panel, "Track", UDim2.new(0, 70, 0, 310), UDim2.new(1, -94, 0, 16), T.track, { corner = 8, z = 4, clip = true })
	W.stroke(track, T.ink, 2)
	refs.fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 1, 0), T.gold, { corner = 8, z = 5 })
	refs.up = W.text(panel, "Up", UDim2.new(0, 24, 0, 334), UDim2.new(1, -48, 0, 26), "", { font = T.body, size = 19, color = T.green, alignX = Enum.TextXAlignment.Center, z = 5, wrap = true })

	refs.chips = W.box(panel, "Achieved", UDim2.new(0, 24, 0, 366), UDim2.new(1, -48, 0, 60), T.ink, { tr = 1, z = 4 })
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Wraps = true
	list.Padding = UDim.new(0, 8)
	list.Parent = refs.chips

	local bh = if touch then 60 else 52
	refs.home = W.button(panel, "Home", UDim2.new(0.5, -8, 1, -20), UDim2.new(0, 270, 0, bh), T.green, { anchor = Vector2.new(1, 1), corner = 14, z = 6 })
	W.text(refs.home, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "RETURN TO THE HAN", { font = T.title, size = 22, alignX = Enum.TextXAlignment.Center, z = 9 })
	refs.stay = W.button(panel, "Stay", UDim2.new(0.5, 8, 1, -20), UDim2.new(0, 200, 0, bh), T.tabOff, { anchor = Vector2.new(0, 1), corner = 14, z = 6 })
	W.text(refs.stay, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "STAY HERE", { font = T.title, size = 22, alignX = Enum.TextXAlignment.Center, z = 9 })

	refs.home.Activated:Connect(function()
		SoundController.play("click", 0.6)
		remotes.Katar:FireServer("home")
		refs.home.Active = false
	end)
	refs.stay.Activated:Connect(function()
		SoundController.play("click", 0.6)
		gui.Enabled = false
		if HudController.gui then
			HudController.gui.Enabled = true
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
	local head = HEAD[s.how] or HEAD.lost
	refs.title.Text, refs.title.TextColor3 = head[1], head[2]
	refs.sub.Text = if s.party and s.party > 1 then string.format("%d travellers set out, %d were lost", s.party, s.lost or 0) else "You travelled alone"
	local rows = {
		{ "Distance", string.format("%d km", math.floor(s.km or 0)) },
		{ "Time on the road", clock(s.time) },
		{ "Nights survived", tostring(s.nights or 0) },
		{ "Oases reached", tostring(s.oases or 0) },
		{ "Goods found", tostring(s.found or 0) },
		{ "Goods sold", tostring(s.sold or 0) },
		{ "Silver earned", tostring(s.silver or 0) },
		{ "Friends revived", tostring(s.revives or 0) },
	}
	for i, r in rows do
		refs.cells[i].key.Text, refs.cells[i].val.Text = r[1], r[2]
	end
	local before, after = s.meritBefore or 0, s.meritAfter or 0
	local r0 = Progress.rank(before)
	local r1, into, span = Progress.rank(after)
	refs.rank.Text = "RANK " .. r1
	refs.gain.Text = "+" .. (s.merit or 0) .. " merit"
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
	refs.stay.Visible = s.how == "arrived"
	refs.home.Position = if s.how == "arrived" then UDim2.new(0.5, -8, 1, -20) else UDim2.new(0.5, 135, 1, -20)
	refs.home.Active = true
	gui.Enabled = true
	refs.panel.Position = UDim2.new(0.5, 0, 0.56, 0)
	TweenService:Create(refs.panel, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 0.5, 0) }):Play()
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
