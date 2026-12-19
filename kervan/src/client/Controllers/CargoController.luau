-- Cargo on the client (journey only, v8): dresses every camel's look with what it carries (from the camel's
-- Cargo attribute, moving with the body), runs the hotbar (bag 1-4, hold F to use, G drop, CAMEL) and the camel
-- window (B) with its open/close motion, the flying icon of every move, notices and sounds; keeps the server log
-- for the bag panel and shows the server warnings as notices.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Items = require(Shared.Items)
local Cargo = require(Shared.Cargo)
local Camp = require(Shared.Camp)
local BagPanel = require(Shared.Ui.BagPanel)
local Hotbar = require(Shared.Ui.Hotbar)
local Scale = require(Shared.Ui.Scale)
local T = require(Shared.Ui.Theme)
local HudController = require(script.Parent.HudController)
local CamelController = require(script.Parent.CamelController)
local SoundController = require(script.Parent.SoundController)
local Dust = require(script.Parent.Dust)
local NotifyController = require(script.Parent.NotifyController)
local EnemyController = require(script.Parent.EnemyController)
local PlayController = require(script.Parent.PlayController)

local player = Players.LocalPlayer
local CargoController = {}

local remotes
local dressed = {} -- look -> { sig, parts }
local gui, root, uiScale, refs
local hintedBag, hintedCarry, hintedUse = false, false, false
local fx -- top ScreenGui for toasts and flying icons
local pendingFrom -- the tile (absolute position, size) of the last tapped thing
local using = 0 -- seconds the use button has been held (0 = not held)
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
	local slots = Cargo.layout(kind, items, model)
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

-- hotbar and camel window ----------------------------------------------------------------------------------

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
	local near = reaches(camel)
	return {
		camel = { items = Cargo.decode(camel and camel:GetAttribute("Cargo")), reach = near, missing = camel == nil, model = camel },
		bag = Cargo.decode(player:GetAttribute("Bag")),
		carry = Cargo.decode(player:GetAttribute("Carry")),
		held = player:GetAttribute("Held") or 0,
		near = near,
		icons = true,
	}
end

local function viewport(id, z)
	local vp = Instance.new("ViewportFrame")
	vp.Name = "VP"
	vp:SetAttribute("Item", id)
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromScale(1, 1)
	vp.ZIndex = z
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
	return vp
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
	vp = viewport(id, holder.ZIndex + 1)
	vp.Parent = holder
end

-- toasts and the flying icon --------------------------------------------------------------------------------

local function fxGui()
	if fx and fx.Parent then
		return fx
	end
	fx = Instance.new("ScreenGui")
	fx.Name = "KervanCargoFx"
	fx.ResetOnSpawn = false
	fx.DisplayOrder = 12
	fx.IgnoreGuiInset = false
	fx.Parent = player:WaitForChild("PlayerGui")
	return fx
end

-- v9: every message is a notice card at the top (NotifyController)
local function toast(title, text, kind, icon)
	NotifyController.push(title, text, kind or "item", icon)
end

-- an item's picture flies from one place on screen to another (absolute pixels), then pops
local function fly(id, fromPos, fromSize, toPos, toSize)
	local g = fxGui()
	local f = Instance.new("Frame")
	f.Name = "Fly"
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(fromPos.X + fromSize.X / 2, fromPos.Y + fromSize.Y / 2)
	f.Size = UDim2.fromOffset(fromSize.X, fromSize.Y)
	f.ZIndex = 50
	f.Parent = g
	viewport(id, 51).Parent = f
	local tw = TweenService:Create(f, TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
		Position = UDim2.fromOffset(toPos.X + toSize.X / 2, toPos.Y + toSize.Y / 2),
		Size = UDim2.fromOffset(toSize.X * 0.9, toSize.Y * 0.9),
	})
	tw:Play()
	tw.Completed:Once(function()
		f:Destroy()
	end)
end

local function bounce(button)
	local sc = button:FindFirstChild("Bounce") or Instance.new("UIScale")
	sc.Name = "Bounce"
	sc.Parent = button
	sc.Scale = 1.25
	TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

local function abs(gui_)
	return gui_.AbsolutePosition, gui_.AbsoluteSize
end

local function act(entry, st, button)
	local to = BagPanel.target(entry, st)
	if not to then
		return
	end
	if not st.camel.reach then
		toast("Walk to your camel first", nil, "warn")
		player:SetAttribute("CamelRingUntil", os.clock() + 6)
		SoundController.play("no", 0.4)
		return
	end
	local list = if to == "Camel" then st.camel.items elseif to == "Bag" then st.bag else st.carry
	local ok, why = Cargo.canAdd(to, list, entry.id, if to == "Camel" then myCamel() else nil)
	if not ok then
		local where = if to == "Camel" then "your camel" elseif to == "Bag" then "your bag" else "your arms"
		toast(if why == "room" then "No room in " .. where else (Cargo.REASON[why] or "Can't"), if to == "Carry" then "put the heavy thing down" else "make room first", "warn")
		SoundController.play("no", 0.4)
		return
	end
	local p, sz = abs(button)
	pendingFrom = { pos = p, size = sz }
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
	icon(refs.carry.icon, st.carry[1])
	for s, t in refs.bag do
		icon(t.icon, st.bag[s])
	end
end

local function hotbarRefs()
	return HudController.refs and HudController.refs.hotbar
end

local function drop()
	local st = state()
	if st.carry[1] then
		remotes.Cargo:FireServer("drop", "Carry", 1)
	elseif st.held > 0 and st.bag[st.held] then
		remotes.Cargo:FireServer("drop", "Bag", st.held)
	else
		return
	end
	SoundController.play("cloth", 0.4, 0.9)
	SoundController.play("pop", 0.25, 0.6)
end

local function equip(i)
	local st = state()
	if st.bag[i] then
		remotes.Cargo:FireServer("equip", i)
		SoundController.play("click", 0.3, if st.held == i then 0.85 else 1.15)
		SoundController.play("rustle", 0.3, 1.2)
	end
end

local function canUse()
	local st = state()
	local id = st.carry[1] or (st.held > 0 and st.bag[st.held]) or nil
	return id ~= nil and Cargo.USE[id] ~= nil
end

local function heldNow()
	local st = state()
	return st.carry[1] or (st.held > 0 and st.bag[st.held]) or nil
end

local toldUsing = false
local function useBegin()
	local id = heldNow()
	if id and Cargo.PLAY[id] then
		PlayController.play(id)
		return
	end
	if id and EnemyController.weapon(id) then
		EnemyController.attack(id)
		return
	end
	if canUse() then
		using = 0.001
		toldUsing = true
		player:SetAttribute("UsingLocal", id and Cargo.USE[id] and Cargo.USE[id].verb or "")
		remotes.Cargo:FireServer("using", true)
	end
end

local function useEnd()
	using = 0
	HudController.useProgress(0)
	player:SetAttribute("UsingLocal", "")
	if toldUsing then
		toldUsing = false
		task.delay(0.15, function()
			if using == 0 then
				remotes.Cargo:FireServer("using", false)
			end
		end)
	end
end

-- LOAD / FEED / WATER by your camel: what you hold feeds it if it is hungry for it, else goes on its back; holding
-- nothing, a hungry or thirsty camel eats from its own bags
local function needs(camel, stat)
	return Cargo.camelWants(camel:GetAttribute("Feed") :: number?, camel:GetAttribute("Wound") :: number?, stat, camel)
end

-- a friend's camel close by that wants what you hold (you may feed any traveller's camel)
local function friendCamel(stat)
	local f = camelsFolder()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not f or not root then
		return nil
	end
	local best, bd = nil, Cargo.REACH * 0.6
	for _, m in f:GetChildren() do
		local owner = m:GetAttribute("OwnerId") or 0
		local cr = m:FindFirstChild("Root")
		if owner ~= 0 and owner ~= player.UserId and cr and not m:GetAttribute("Ambient") and needs(m, stat) then
			local d = (Vector3.new(cr.Position.X, 0, cr.Position.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude
			if d < bd then
				best, bd = m, d
			end
		end
	end
	return best
end

local function loadable()
	local st = state()
	local camel = myCamel()
	if not st.near or not camel then
		local from, i
		if st.carry[1] then
			from, i = "Carry", 1
		elseif st.held > 0 and st.bag[st.held] then
			from, i = "Bag", st.held
		end
		local id = from and st[string.lower(from)][i]
		local f = id and Cargo.CAMEL_FOOD[id]
		local friend = f and friendCamel(f.stat)
		if friend then
			return "feed", from, i, f.word, friend
		end
		return nil
	end
	local from, i
	if st.carry[1] then
		from, i = "Carry", 1
	elseif st.held > 0 and st.bag[st.held] then
		from, i = "Bag", st.held
	end
	if from then
		local id = st[string.lower(from)][i]
		local f = Cargo.CAMEL_FOOD[id]
		if f and needs(camel, f.stat) then
			return "feed", from, i, f.word
		end
		return "move", from, i, "LOAD"
	end
	for _, stat in { "Lock", "Bell" } do
		if needs(camel, stat) then
			for k, id in st.camel.items do
				local f = Cargo.CAMEL_FOOD[id]
				if f and f.stat == stat then
					return "feed", "Camel", k, f.word
				end
			end
		end
	end
	if needs(camel, "Wound") and (camel:GetAttribute("Wound") or 0) >= 30 then
		for k, id in st.camel.items do
			local f = Cargo.CAMEL_FOOD[id]
			if f and f.stat == "Wound" then
				return "feed", "Camel", k, f.word
			end
		end
	end
	if (camel:GetAttribute("Feed") or 100) < 60 then
		for _, want in { "FEED", "WATER" } do
			for k, id in st.camel.items do
				local f = Cargo.CAMEL_FOOD[id]
				if f and f.word == want then
					return "feed", "Camel", k, want
				end
			end
		end
	end
	return nil
end

-- v22: when the main button feeds the camel with what you hold, a second LOAD button puts it on its back instead
local function altLoadable()
	local action, from, i, _, friend = loadable()
	if action == "feed" and from ~= "Camel" and not friend then
		return from, i
	end
	return nil
end

local function loadAlt()
	local from, i = altLoadable()
	if from then
		remotes.Cargo:FireServer("move", from, i, "Camel")
		SoundController.play("click", 0.4, 1.1)
	end
end

local function loadHeld()
	local action, from, i, _, friend = loadable()
	if action == "feed" then
		remotes.Cargo:FireServer("feed", from, i, friend)
	elseif action == "move" then
		remotes.Cargo:FireServer("move", from, i, "Camel")
		SoundController.play("click", 0.4, 1.1)
	end
end

local function wireLoad()
	local l = HudController.refs and HudController.refs.load
	if not l then
		return
	end
	if not l.button:GetAttribute("Bound") then
		l.button:SetAttribute("Bound", true)
		l.button.Activated:Connect(loadHeld)
	end
	local action, _, _, label = loadable()
	l.button.Visible = action ~= nil
	if label and l.word.Text ~= label then
		l.word.Text = label
	end
	local alt = HudController.refs.loadAlt
	if alt then
		if not alt.button:GetAttribute("Bound") then
			alt.button:SetAttribute("Bound", true)
			alt.button.Activated:Connect(loadAlt)
			alt.icon.Image = T.IMG.bag
		end
		alt.button.Visible = altLoadable() ~= nil
	end
end

local function wireHotbar(h)
	if h.root:GetAttribute("Bound") then
		return
	end
	h.root:SetAttribute("Bound", true)
	for s, t in h.slot do
		t.button.Activated:Connect(function()
			equip(s)
		end)
	end
	h.drop.Activated:Connect(drop)
	h.camel.Activated:Connect(function()
		CargoController.toggle()
	end)
end

local function wireUse()
	local u = HudController.refs and HudController.refs.use
	if not u or u.button:GetAttribute("Bound") then
		return
	end
	u.button:SetAttribute("Bound", true)
	u.button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			useBegin()
		end
	end)
	u.button.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			useEnd()
		end
	end)
end

-- 8c: by a fire, wood goes on it (the button says ADD WOOD), else it lights a new one
local function byFire(): boolean
	local camp = Workspace:FindFirstChild("Camp")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not camp or not root then
		return false
	end
	for _, m in camp:GetChildren() do
		local ash = m:IsA("Model") and m.Name == "Campfire" and m.PrimaryPart
		if ash and Vector3.new(ash.Position.X - root.Position.X, 0, ash.Position.Z - root.Position.Z).Magnitude <= Camp.FIRE_REACH then
			return true
		end
	end
	return false
end

local function refresh()
	local st = state()
	local h = hotbarRefs()
	if h then
		wireHotbar(h)
		Hotbar.fill(h, st)
		for s, t in h.slot do
			icon(t.icon, st.bag[s])
		end
	end
	wireUse()
	wireLoad()
	local holding = st.carry[1] or (st.held > 0 and st.bag[st.held]) or nil
	local u = holding and Cargo.USE[holding]
	HudController.setUse(holding, if u and u.stat == "Fire" and byFire() then "ADD WOOD" else nil)
	refreshBags(st)
end

local closing = false
local function close()
	if not gui or not gui.Enabled or closing then
		return
	end
	closing = true
	SoundController.play("zip", 0.35, 1.25)
	local sc = refs and refs.panel:FindFirstChild("Pop")
	if sc then
		TweenService:Create(sc, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.85 }):Play()
	end
	task.delay(0.14, function()
		closing = false
		if gui then
			gui.Enabled = false
		end
	end)
end

local function wire()
	refs.close.Activated:Connect(close)
	local function hook(t)
		t.button.Activated:Connect(function()
			local entry = refs.map[t.button]
			if entry then
				act(entry, state(), t.button)
			end
		end)
	end
	for _, t in refs.camel do
		hook(t)
	end
	hook(refs.carry)
	for _, t in refs.bag do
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
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Scale = 0.8
	pop.Parent = refs.panel
	gui.Enabled = true
	closing = false
	player:SetAttribute("BagOpened", (player:GetAttribute("BagOpened") or 0) + 1)
	TweenService:Create(pop, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	SoundController.play("buckle", 0.4, 1.1)
	SoundController.play("rustle", 0.3, 0.9)
	refresh()
	if not state().camel.reach then
		player:SetAttribute("CamelRingUntil", os.clock() + 8)
		toast("Camel too far", nil, "warn")
	end
end

CargoController.icon = function(holder, id)
	icon(holder, id)
end
CargoController.toast = function(title, text, kind)
	toast(title, text, kind)
end

function CargoController.toggle()
	if gui and gui.Enabled then
		close()
	else
		open()
	end
end

-- the server confirmed a move: fly the picture to its new place, toast, sound
local function onMoved(id, from, to)
	refresh()
	local it = Items.BY_ID[id]
	if not it then
		return
	end
	if to == "Camel" then
		SoundController.play("buckle", 0.4, 0.9)
		SoundController.play("thud", 0.25, 1.2)
		local camel = myCamel()
		local body = camel and camel:FindFirstChild("Root")
		if body and body:IsA("BasePart") then
			Dust.glint(body.Position + Vector3.new(0, 2, 0))
		end
	else
		SoundController.play("zip", 0.3, 1.3)
	end
	if gui and gui.Enabled and refs then
		local t = BagPanel.tileOf(refs, to, id)
		local fromPos, fromSize
		if pendingFrom then
			fromPos, fromSize = pendingFrom.pos, pendingFrom.size
		elseif from == "Carry" then
			fromPos, fromSize = abs(refs.carry.button)
		end
		pendingFrom = nil
		if t and fromPos then
			local tp, ts = abs(t.button)
			fly(id, fromPos, fromSize, tp, ts)
			task.delay(0.36, function()
				if t.button.Parent then
					bounce(t.button)
				end
			end)
		end
	elseif to == "Camel" then
		local h = hotbarRefs()
		if h then
			bounce(h.camel)
		end
	end
end

-- you picked something up: it lands in its slot with a bounce
local function onGot(id, where)
	refresh()
	local it = Items.BY_ID[id]
	if not it then
		return
	end
	SoundController.play("grab", 0.45, 1.1)
	SoundController.play("click", 0.3, 1.35)
	local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if me and me:IsA("BasePart") then
		Dust.glint(me.Position + Vector3.new(0, 0.5, 0))
	end
	local h = hotbarRefs()
	if where == "Bag" then
		local bag = Cargo.decode(player:GetAttribute("Bag"))
		if h and h.slot[#bag] then
			bounce(h.slot[#bag].button)
		end
		if HudController.tutorialActive then
			hintedUse, hintedBag = true, true
		elseif Cargo.USE[id] and not hintedUse then
			hintedUse = true
			toast(if touch() then "Tap " .. it.name .. " to hold it" else "Press " .. #bag .. " to hold " .. it.name, nil, "info")
		elseif not hintedBag then
			hintedBag = true
			toast(if touch() then "Tap it to hold it" else "Press its number to hold it", nil, "info")
		end
	else
		if not hintedCarry then
			toast("Too heavy for the bag", "walk it to your camel", "camel")
		end
		hintedCarry = true
	end
end

local function onUsed(id, text)
	refresh()
	local it = Items.BY_ID[id]
	local u = Cargo.USE[id]
	if not it or not u then
		return
	end
	if u.stat == "Fire" or u.stat == "Tent" then
		return -- CampController shows the fire and the tent
	end
	SoundController.play("sparkle", 0.35, 1.2)
	local _ = text
end

function CargoController.start()
	if not Config.isJourney() then
		return
	end
	remotes = Net.client()
	remotes.Cargo.OnClientEvent:Connect(function(kind: string, data: any, a: any, b: any)
		if kind == "log" and type(data) == "string" then
			table.insert(log, data)
			while #log > 30 do
				table.remove(log, 1)
			end
			refresh()
		elseif kind == "msg" and type(data) == "string" then
			toast(data, nil, "warn")
			if string.find(data, "camel") then
				player:SetAttribute("CamelRingUntil", os.clock() + 6)
			end
			refresh()
		elseif kind == "history" and type(data) == "table" then
			log = data
		elseif kind == "moved" and type(data) == "string" then
			onMoved(data, a, b)
		elseif kind == "dropped" and typeof(data) == "Instance" and data:IsA("Model") and typeof(a) == "Vector3" then
			local model = data
			Dust.fall(model, 3.2, function()
				Dust.burst(a, 1.3)
				if model.PrimaryPart then
					SoundController.playAt(model.PrimaryPart, "thud", 0.8, 60)
					SoundController.playAt(model.PrimaryPart, "rustle", 0.35, 40)
				end
			end)
		elseif kind == "taken" and typeof(data) == "Vector3" then
			Dust.burst(data, 0.5)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and ((root :: BasePart).Position - data).Magnitude < 16 then
				SoundController.play("grab", 0.5)
			end
		elseif kind == "dug" and typeof(data) == "Vector3" then
			Dust.burst(data, if a == 0 then 3 else 1.5)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if a == 0 and root and ((root :: BasePart).Position - data).Magnitude < 40 then
				SoundController.play("sparkle", 0.7)
			end
		elseif kind == "got" and type(data) == "string" then
			onGot(data, a)
		elseif kind == "fed" and type(data) == "string" then
			SoundController.play(if a == "Feed" then "chew" elseif a == "Wound" then "rustle" elseif a == "Lock" then "buckle" elseif a == "Bell" then "chime" else "gulp", 0.6, 0.8)
			if a == "Lock" then
				NotifyController.push("Camel padlocked", "raiders cannot rob its bags for a while", "good", "camel")
			elseif a == "Bell" then
				NotifyController.push("Bell on your camel", "it hears your call from much farther", "good", "camel")
			end
			local camel = myCamel()
			local root = camel and camel:FindFirstChild("Root") :: BasePart?
			if root then
				SoundController.playAt(root, "grunt", 0.45)
				if a == "Wound" then
					Dust.glint(root.Position + Vector3.new(0, 2, 0), Color3.fromRGB(120, 230, 190))
				end
			end
			refresh()
		elseif kind == "used" and type(data) == "string" then
			onUsed(data, a)
		end
	end)
	remotes.Cargo:FireServer("log")
	for _, name in { "Bag", "Carry", "Held" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end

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
	ContextActionService:BindAction("KervanUse", function(_, inputState)
		if inputState == Enum.UserInputState.Begin then
			useBegin()
		elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
			useEnd()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.F, Enum.KeyCode.ButtonR2)
	ContextActionService:BindAction("KervanLoad", function(_, inputState)
		if inputState == Enum.UserInputState.Begin and loadable() then
			loadHeld()
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.R, Enum.KeyCode.ButtonL1)
	ContextActionService:BindAction("KervanLoadAlt", function(_, inputState)
		if inputState == Enum.UserInputState.Begin and altLoadable() then
			loadAlt()
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.E, Enum.KeyCode.DPadLeft)
	ContextActionService:BindAction("KervanPunch", function(_, inputState)
		if inputState == Enum.UserInputState.Begin and EnemyController.canPunch(heldNow()) then
			EnemyController.punch()
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.V, Enum.KeyCode.ButtonL2)
	local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three }
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 and not (gui and gui.Enabled) then
			local id = heldNow()
			if id and Cargo.PLAY[id] then
				PlayController.play(id)
			elseif id and EnemyController.weapon(id) then
				EnemyController.attack(id)
			elseif EnemyController.canPunch(id) then
				EnemyController.punch()
			end
		end
		for i, k in KEYS do
			if input.KeyCode == k then
				equip(i)
			end
		end
	end)

	local acc, slow = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		local armed = heldNow()
		EnemyController.arm(armed)
		if armed and EnemyController.weapon(armed) then
			HudController.useProgress(EnemyController.reload(armed))
		end
		local refsNow = HudController.refs
		local punch = refsNow and refsNow.punch
		if punch then
			if not punch.button:GetAttribute("Bound") then
				punch.button:SetAttribute("Bound", true)
				punch.button.Activated:Connect(function()
					EnemyController.punch()
				end)
			end
			EnemyController.punchButton(punch, armed)
		end
		if using > 0 then
			if not canUse() then
				useEnd()
			else
				using += dt
				HudController.useProgress(using / Cargo.USE_TIME)
				if using >= Cargo.USE_TIME then
					remotes.Cargo:FireServer("use")
					useEnd()
				end
			end
		end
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
