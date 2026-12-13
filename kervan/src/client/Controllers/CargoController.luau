-- Cargo on the client (journey only): dresses every camel's look with what it carries (from the camel's Cargo
-- attribute, hung on its flanks and moving with the body), runs the bag panel (Tab / Pack tile), shows the log
-- lines as a short feed at the top and the server's warnings as hints.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Items = require(Shared.Items)
local Cargo = require(Shared.Cargo)
local BagPanel = require(Shared.Ui.BagPanel)
local Scale = require(Shared.Ui.Scale)
local T = require(Shared.Ui.Theme)
local HudController = require(script.Parent.HudController)
local CamelController = require(script.Parent.CamelController)

local player = Players.LocalPlayer
local CargoController = {}

local remotes
local dressed = {} -- look -> { sig, parts }
local gui, root, uiScale, refs
local sel = nil
local log = {}
local feed
local lastHandN = 0

local function touch()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function camelsFolder()
	return Workspace:FindFirstChild("Camels")
end

local function myCamel()
	local f = camelsFolder()
	local name = player:GetAttribute("CamelName")
	return f and name and f:FindFirstChild(name) or nil
end

local function packCamel()
	local f = camelsFolder()
	if not f then
		return nil
	end
	for _, m in f:GetChildren() do
		if m:GetAttribute("Tether") then
			return m
		end
	end
	return nil
end

-- cargo on the camels' backs --------------------------------------------------------------------------------

local function undress(look, rec)
	for _, p in rec.parts do
		look:Detach(p)
		p:Destroy()
	end
	if rec.folder then
		rec.folder:Destroy()
	end
end

local function dress(model, look)
	local sig = model:GetAttribute("Cargo") or ""
	local rec = dressed[look]
	if rec and rec.sig == sig then
		return
	end
	if rec then
		undress(look, rec)
	end
	rec = { sig = sig, parts = {} }
	dressed[look] = rec
	local kind = model:GetAttribute("Kind") or "Ride"
	if not Cargo.SLOTS[kind] then
		return
	end
	local items = Cargo.decode(sig)
	if #items == 0 then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Cargo"
	folder.Parent = look.Model
	rec.folder = folder
	local slots = Cargo.layout(kind, items)
	for i, id in items do
		local s = slots[i]
		if s then
			local x, y, z = Cargo.slotPlace(kind, s, Cargo.size(kind, id))
			local m = Items.build(id, { anchored = true })
			m:ScaleTo(Cargo.SCALE)
			local at = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(90), 0)
			for _, p in m:GetChildren() do
				if p:IsA("BasePart") then
					local cf = at * p.CFrame
					p.Parent = folder
					look:Attach("body", p, cf)
					table.insert(rec.parts, p)
				end
			end
			m:Destroy()
		end
	end
end

local function dressAll()
	local f = camelsFolder()
	if not f then
		return
	end
	local seen = {}
	for _, model in f:GetChildren() do
		local look = CamelController.lookOf(model)
		if look then
			seen[look] = true
			dress(model, look)
		end
	end
	for look in dressed do
		if not seen[look] then
			dressed[look] = nil
		end
	end
end

-- bag panel -------------------------------------------------------------------------------------------------

local function reaches(model)
	if not model then
		return false
	end
	local cr = model:FindFirstChild("Root")
	local ch = player.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not cr or not hrp then
		return false
	end
	local seat = model:FindFirstChild("Saddle")
	if hum and seat and hum.SeatPart == seat then
		return true
	end
	local d = Vector3.new(cr.Position.X - hrp.Position.X, 0, cr.Position.Z - hrp.Position.Z).Magnitude
	return d <= Cargo.REACH - 1
end

local function state()
	local ride, pack = myCamel(), packCamel()
	return {
		holders = {
			Ride = { items = Cargo.decode(ride and ride:GetAttribute("Cargo")), reach = reaches(ride), missing = ride == nil },
			Pack = { items = Cargo.decode(pack and pack:GetAttribute("Cargo")), reach = reaches(pack), missing = pack == nil },
			Hand = { items = Cargo.decode(player:GetAttribute("Hand")), reach = true },
			Back = { items = Cargo.decode(player:GetAttribute("Back")), reach = true },
		},
		sel = sel,
		log = log,
		icons = true,
	}
end

local function icon(t, id)
	local vp = t.icon:FindFirstChild("VP")
	if not id then
		if vp then
			vp:Destroy()
		end
		return
	end
	if vp and vp:GetAttribute("Item") == id then
		return
	end
	if vp then
		vp:Destroy()
	end
	vp = Instance.new("ViewportFrame")
	vp.Name = "VP"
	vp:SetAttribute("Item", id)
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromScale(1, 1)
	vp.ZIndex = 26
	vp.Ambient = Color3.fromRGB(170, 160, 150)
	vp.LightColor = Color3.fromRGB(255, 240, 220)
	vp.LightDirection = Vector3.new(-1, -1.5, -1)
	local m = Items.build(id, { anchored = true })
	m.Parent = vp
	local cf, size = m:GetBoundingBox()
	local r = math.max(size.X, size.Y, size.Z)
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(1.4, 1.0, -1.8).Unit * r * 2.3, cf.Position)
	cam.Parent = vp
	vp.CurrentCamera = cam
	vp.Parent = t.icon
end

local function refresh()
	if not refs or not gui or not gui.Enabled then
		return
	end
	local st = state()
	if sel then
		local h = st.holders[sel.kind]
		if not h or not h.items[sel.index] then
			sel = nil
			st.sel = nil
		end
	end
	BagPanel.fill(refs, st)
	for _, kind in Cargo.ORDER do
		local row = refs.rows[kind]
		local items = st.holders[kind].items
		for s, t in row.tiles do
			local i = row.slotItem[s]
			icon(t, i and items[i] or nil)
		end
	end
end

local function close()
	if gui then
		gui.Enabled = false
	end
	sel = nil
end

local function wire()
	refs.close.Activated:Connect(close)
	for _, kind in Cargo.ORDER do
		local row = refs.rows[kind]
		for s, t in row.tiles do
			t.button.Activated:Connect(function()
				local i = row.slotItem[s]
				if i then
					if sel and sel.kind == kind and sel.index == i then
						sel = nil
					else
						sel = { kind = kind, index = i }
					end
				else
					sel = nil
				end
				refresh()
			end)
		end
	end
	for a, b in refs.actions do
		b.Activated:Connect(function()
			if not sel then
				return
			end
			if a == "Drop" then
				remotes.Cargo:FireServer("drop", sel.kind, sel.index)
			else
				remotes.Cargo:FireServer("move", sel.kind, sel.index, a)
			end
			sel = nil
			task.delay(0.15, refresh)
		end)
	end
end

local function open()
	if not gui then
		gui = Instance.new("ScreenGui")
		gui.Name = "KervanBag"
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 9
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
	uiScale = Instance.new("UIScale")
	uiScale.Parent = root
	local size = gui.AbsoluteSize
	local s = Scale.panel(size.X, size.Y, touch(), BagPanel.H)
	s = math.min(s, (size.X - 16) / BagPanel.W)
	uiScale.Scale = s
	root.Size = UDim2.fromScale(1 / s, 1 / s)
	refs = BagPanel.build(root, touch())
	wire()
	gui.Enabled = true
	refresh()
end

function CargoController.toggle()
	if gui and gui.Enabled then
		close()
	else
		open()
	end
end

-- the feed: the last few log lines, top centre, fading out --------------------------------------------------

local function buildFeed()
	local g = Instance.new("ScreenGui")
	g.Name = "KervanCargoFeed"
	g.ResetOnSpawn = false
	g.DisplayOrder = 3
	g.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	g.Parent = player:WaitForChild("PlayerGui")
	local box = Instance.new("Frame")
	box.Name = "Feed"
	box.BackgroundTransparency = 1
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Position = UDim2.new(0.5, 0, 0, 8)
	box.Size = UDim2.new(0, 460, 0, 72)
	box.Parent = g
	local list = Instance.new("UIListLayout")
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 2)
	list.Parent = box
	return box
end

local order = 0
local function pushFeed(line)
	if not feed then
		return
	end
	order += 1
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, 0, 0, 22)
	t.LayoutOrder = order
	t.FontFace = T.body
	t.TextSize = 17
	t.TextColor3 = T.cream
	t.TextStrokeColor3 = T.ink
	t.TextStrokeTransparency = 0.3
	t.TextXAlignment = Enum.TextXAlignment.Center
	t.Text = line
	t.Parent = feed
	local labels = {}
	for _, c in feed:GetChildren() do
		if c:IsA("TextLabel") then
			table.insert(labels, c)
		end
	end
	table.sort(labels, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	while #labels > 3 do
		table.remove(labels, 1):Destroy()
	end
	task.delay(7, function()
		if t.Parent then
			for k = 1, 10 do
				t.TextTransparency = k / 10
				t.TextStrokeTransparency = 0.3 + 0.7 * k / 10
				task.wait(0.05)
			end
			t:Destroy()
		end
	end)
end

local function onHand()
	local n = #Cargo.decode(player:GetAttribute("Hand"))
	if n > lastHandN then
		local where = if touch() then "tap PACK" else "Tab opens the Pack"
		local h = Cargo.decode(player:GetAttribute("Hand"))
		local text = if Cargo.dragging(h)
			then 'Heavy! Drag it to <font color="#F6D27A">YOUR CAMEL</font>  ·  ' .. where
			else 'Bring it to <font color="#F6D27A">YOUR CAMEL</font> to load it  ·  ' .. where
		HudController.showHint(text, 5)
	end
	lastHandN = n
	refresh()
end

function CargoController.start()
	if not Config.isJourney() then
		return
	end
	remotes = Net.client()
	feed = buildFeed()
	remotes.Cargo.OnClientEvent:Connect(function(kind, data)
		if kind == "log" and type(data) == "string" then
			table.insert(log, data)
			while #log > 30 do
				table.remove(log, 1)
			end
			pushFeed(data)
			refresh()
		elseif kind == "msg" and type(data) == "string" then
			HudController.showHint(data, 3.5)
			refresh()
		elseif kind == "history" and type(data) == "table" then
			log = data
			refresh()
		end
	end)
	remotes.Cargo:FireServer("log")
	player:GetAttributeChangedSignal("Hand"):Connect(onHand)
	player:GetAttributeChangedSignal("Back"):Connect(refresh)

	ContextActionService:BindAction("KervanBag", function(_, inputState)
		if inputState == Enum.UserInputState.Begin then
			CargoController.toggle()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.Tab, Enum.KeyCode.B, Enum.KeyCode.DPadUp)

	local function hookPack()
		local b = HudController.refs and HudController.refs.pack
		if b and not b:GetAttribute("Bound") then
			b:SetAttribute("Bound", true)
			b.Activated:Connect(CargoController.toggle)
		end
	end
	hookPack()
	if HudController.gui then
		HudController.gui.DescendantAdded:Connect(function(d)
			if d.Name == "PackButton" then
				task.defer(hookPack)
			end
		end)
	end

	local acc, slow = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		slow += dt
		if acc >= 0.2 then
			acc = 0
			dressAll()
		end
		if slow >= 0.4 then
			slow = 0
			refresh()
		end
	end)
end

return CargoController
