-- Cargo on the client (journey only, v5): dresses every camel's look with what its bags hold (from the camel's
-- Cargo attribute, moving with the body), runs the hotbar (hand, pockets 1-4, BAGS, DROP) and the camel bags
-- window (B), shows the log lines as a short feed at the top and the server's warnings as hints.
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
local Hotbar = require(Shared.Ui.Hotbar)
local Scale = require(Shared.Ui.Scale)
local T = require(Shared.Ui.Theme)
local HudController = require(script.Parent.HudController)
local CamelController = require(script.Parent.CamelController)

local player = Players.LocalPlayer
local CargoController = {}

local remotes
local dressed = {} -- look -> { sig, parts }
local gui, root, uiScale, refs
local feed
local lastHandN, lastPocketN = 0, 0
local hintedBags = false
local log = {}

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
	local kind = "Camel"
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

-- hotbar and camel bags --------------------------------------------------------------------------------------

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
	local camel = myCamel()
	return {
		camel = { items = Cargo.decode(camel and camel:GetAttribute("Cargo")), reach = reaches(camel), missing = camel == nil },
		hand = Cargo.decode(player:GetAttribute("Hand")),
		pocket = Cargo.decode(player:GetAttribute("Pocket")),
		near = reaches(camel),
		icons = true,
	}
end

local function icon(holder, id)
	local vp = holder:FindFirstChild("VP")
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
	vp.ZIndex = holder.ZIndex + 1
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
	vp.Parent = holder
end

local function act(entry, st)
	local to = BagPanel.target(entry, st)
	if not to then
		return
	end
	if entry.kind ~= "Camel" and not st.camel.reach then
		HudController.showHint("Walk to your camel first", 2.5)
		return
	end
	if to == "Hand" and #st.hand > 0 then
		HudController.showHint("Your hands are full", 2.5)
		return
	end
	remotes.Cargo:FireServer("move", entry.kind, entry.index, to)
end

local function refreshBags(st)
	if not refs or not gui or not gui.Enabled then
		return
	end
	BagPanel.fill(refs, st)
	local slotOf = refs.camelSlot or {}
	local bySlot = {}
	for i, id in st.camel.items do
		if slotOf[i] then
			bySlot[slotOf[i]] = id
		end
	end
	for s, t in refs.camel do
		icon(t.icon, bySlot[s])
	end
	icon(refs.hand.icon, st.hand[1])
	for s, t in refs.pocket do
		icon(t.icon, st.pocket[s])
	end
end

local function hotbarRefs()
	return HudController.refs and HudController.refs.hotbar
end

local function drop()
	if #Cargo.decode(player:GetAttribute("Hand")) > 0 then
		remotes.Cargo:FireServer("drop", "Hand", 1)
	end
end

local function equip(i)
	if Cargo.decode(player:GetAttribute("Pocket"))[i] then
		remotes.Cargo:FireServer("equip", i)
	end
end

local function wireHotbar(h)
	if h.root:GetAttribute("Bound") then
		return
	end
	h.root:SetAttribute("Bound", true)
	for s, t in h.pocket do
		t.button.Activated:Connect(function()
			equip(s)
		end)
	end
	h.hand.button.Activated:Connect(function()
		remotes.Cargo:FireServer("stow")
	end)
	h.drop.Activated:Connect(drop)
	h.bags.Activated:Connect(function()
		CargoController.toggle()
	end)
end

local function refresh()
	local st = state()
	local h = hotbarRefs()
	if h then
		wireHotbar(h)
		st.icons = true
		Hotbar.fill(h, st)
		icon(h.hand.icon, st.hand[1])
		for s, t in h.pocket do
			icon(t.icon, st.pocket[s])
		end
	end
	refreshBags(st)
end

local function close()
	if gui then
		gui.Enabled = false
	end
end

local function wire()
	refs.close.Activated:Connect(close)
	local function hook(t)
		t.button.Activated:Connect(function()
			local entry = refs.map[t.button]
			if entry then
				act(entry, state())
				task.delay(0.15, refresh)
			end
		end)
	end
	for _, t in refs.camel do
		hook(t)
	end
	hook(refs.hand)
	for _, t in refs.pocket do
		hook(t)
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

local function onCarry()
	local hand = Cargo.decode(player:GetAttribute("Hand"))
	local pocket = Cargo.decode(player:GetAttribute("Pocket"))
	if #hand > lastHandN and not Items.BY_ID[hand[1]].small then
		local text = if Cargo.dragging(hand)
			then 'Heavy! Take it to <font color="#F6D27A">YOUR CAMEL</font> - it loads itself'
			else 'Walk it to <font color="#F6D27A">YOUR CAMEL</font> - it loads itself'
		HudController.showHint(text, 5)
	elseif #pocket > lastPocketN and not hintedBags then
		hintedBags = true
		HudController.showHint(if touch() then "In your pocket - tap it to hold it" else "In your pocket - press its number to hold it", 4)
	end
	lastHandN, lastPocketN = #hand, #pocket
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
		end
	end)
	remotes.Cargo:FireServer("log")
	player:GetAttributeChangedSignal("Hand"):Connect(onCarry)
	player:GetAttributeChangedSignal("Pocket"):Connect(onCarry)

	ContextActionService:BindAction("KervanBag", function(_, inputState)
		if inputState == Enum.UserInputState.Begin then
			CargoController.toggle()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.B, Enum.KeyCode.DPadUp)
	ContextActionService:BindAction("KervanDrop", function(_, inputState)
		if inputState == Enum.UserInputState.Begin then
			drop()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.G, Enum.KeyCode.DPadDown)
	local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four }
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		for i, k in KEYS do
			if input.KeyCode == k then
				equip(i)
			end
		end
	end)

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
			if gui and gui.Enabled and not state().camel.reach and not myCamel() then
				close()
			end
		end
	end)
end

return CargoController
