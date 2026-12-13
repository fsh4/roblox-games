-- The lobby shop scene. Walking up to the SUPPLIES stall makes Yusuf the merchant pop up from behind his
-- counter (wave, smile, a shout over his head); stepping in front of the counter starts the scene: camera
-- close-up on him, his line types out while he talks, SHOP / LEAVE. SHOP swings the camera along the shelves
-- (sparkles on the goods), < BUY > / BACK; a purchase cuts back to him for a cheer or a shrug.
-- Everything here is local: each player raises their own merchant; the server only sells (ShopService).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Shop = require(Shared.Shop)
local ShopPanel = require(Shared.Ui.ShopPanel)
local Scale = require(Shared.Ui.Scale)
local HudController = require(script.Parent.HudController)
local MerchantFace = require(script.Parent.MerchantFace)
local SoundController = require(script.Parent.SoundController)

local player = Players.LocalPlayer

local ShopController = {}

-- Roblox-owned R15 emotes (usable in any experience)
ShopController.ANIMS = {
	idle = "rbxassetid://507766388",
	wave = "rbxassetid://507770239",
	cheer = "rbxassetid://507770677",
	point = "rbxassetid://507770453",
	laugh = "rbxassetid://507770818",
}

local merchant, root, hum, spot, station, items
local shownCF, hiddenCF
local face
local tracks = {}
local state = "hidden" -- hidden | rising | up | scene | lowering
local mode = "talk" -- talk | browse
local index = 1
local refs
local remotes
local typing = 0
local react = 0
local cooldownAway = false
local gui
local sparkles = {}

local function hrp()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local controlsCache
local function controls()
	if controlsCache ~= nil then
		return controlsCache or nil
	end
	local ps = player:FindFirstChild("PlayerScripts")
	local pmod = ps and ps:FindFirstChild("PlayerModule")
	local ok, pm = pcall(function()
		return pmod and require(pmod)
	end)
	controlsCache = (ok and pm and pm:GetControls()) or false
	return controlsCache or nil
end

local function play(name, fade)
	local t = tracks[name]
	if t then
		t:Play(fade or 0.2)
	end
end

local function loadTracks()
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	for name, id in ShopController.ANIMS do
		local a = Instance.new("Animation")
		a.AnimationId = id
		local ok, t = pcall(animator.LoadAnimation, animator, a)
		if ok then
			t.Priority = if name == "idle" then Enum.AnimationPriority.Idle else Enum.AnimationPriority.Action
			t.Looped = name == "idle"
			tracks[name] = t
		end
	end
end

-- a line typed out letter by letter while his jaw moves
local function say(text, target)
	typing += 1
	local my = typing
	target = target or (refs and refs.line)
	if not target then
		return
	end
	face:Talk(true)
	task.spawn(function()
		for i = 1, #text do
			if typing ~= my then
				return
			end
			target.Text = string.sub(text, 1, i)
			task.wait(0.026)
		end
		if typing == my then
			task.wait(0.15)
			face:Talk(false)
		end
	end)
end

-- outside the scene he calls out through a small subtitle at the bottom of the screen
local sub
local subTicket = 0
local function shout(text)
	if not sub then
		return
	end
	face:Talk(true)
	task.delay(math.min(2.5, #text * 0.03), function()
		face:Talk(false)
	end)
	subTicket += 1
	local my = subTicket
	sub.text.Text = ShopPanel.subtitleText("Yusuf", text)
	sub.pill.Visible = true
	sub.pill.BackgroundTransparency = 1
	sub.text.TextTransparency = 1
	TweenService:Create(sub.pill, TweenInfo.new(0.2), { BackgroundTransparency = 0.25 }):Play()
	TweenService:Create(sub.text, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()
	task.delay(3.6, function()
		if subTicket ~= my then
			return
		end
		TweenService:Create(sub.pill, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
		local tw = TweenService:Create(sub.text, TweenInfo.new(0.35), { TextTransparency = 1 })
		tw:Play()
		tw.Completed:Wait()
		if subTicket == my then
			sub.pill.Visible = false
		end
	end)
end

local function puff()
	local a = Instance.new("Attachment")
	a.WorldPosition = spot.Position + Vector3.new(0, 0.6, 0)
	a.Parent = Workspace.Terrain
	local p = Instance.new("ParticleEmitter")
	p.Texture = "rbxasset://textures/particles/smoke_main.dds"
	p.Color = ColorSequence.new(Color3.fromRGB(226, 190, 134))
	p.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 2.2) })
	p.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	p.Lifetime = NumberRange.new(0.5, 0.9)
	p.Speed = NumberRange.new(3, 6)
	p.SpreadAngle = Vector2.new(80, 80)
	p.Rate = 0
	p.Parent = a
	p:Emit(14)
	task.delay(1.5, function()
		a:Destroy()
	end)
end

local function rise()
	state = "rising"
	puff()
	SoundController.play("pop", 0.5)
	root.CFrame = hiddenCF
	local tw = TweenService:Create(root, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = shownCF })
	tw:Play()
	face:Set("surprise")
	task.delay(0.35, function()
		face:Set("happy")
		play("wave")
	end)
	tw.Completed:Wait()
	if state == "rising" then
		state = "up"
		shout(Shop.line("hello"))
		task.delay(1.2, function()
			face:Set("smile")
		end)
	end
end

local function lower()
	state = "lowering"
	face:Set("smile")
	local tw = TweenService:Create(root, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = hiddenCF })
	tw:Play()
	tw.Completed:Wait()
	if state == "lowering" then
		state = "hidden"
	end
end

-- camera spots
local function headCF()
	local head = merchant:FindFirstChild("Head")
	local h = if head then head.Position else shownCF.Position + Vector3.new(0, 2, 0)
	local look = spot.CFrame.LookVector
	local right = spot.CFrame.RightVector
	local eye = h + look * 4.6 + right * 0.9 + Vector3.new(0, 0.25, 0)
	return CFrame.lookAt(eye, h - Vector3.new(0, 0.35, 0))
end

local function itemCF(i)
	local a = items[i]
	local p = a.Position + Vector3.new(0, 0.8, 0)
	local eye = p + a.CFrame.LookVector * 2.7 + Vector3.new(0, 0.55, 0)
	return CFrame.lookAt(eye, p)
end

local function camTo(cf, t)
	local cam = Workspace.CurrentCamera
	TweenService:Create(cam, TweenInfo.new(t or 0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { CFrame = cf }):Play()
end

local function setHud(sceneOn)
	if HudController.gui then
		HudController.gui.Enabled = not sceneOn
	end
	gui.Enabled = sceneOn
end

local function buildGui()
	local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
	gui = Instance.new("ScreenGui")
	gui.Name = "KervanShop"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.DisplayOrder = 5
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
	refs = ShopPanel.build(layer, touch)

	local sg = Instance.new("ScreenGui")
	sg.Name = "KervanSubtitle"
	sg.ResetOnSpawn = false
	sg.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	sg.DisplayOrder = 4
	sg.Parent = gui.Parent
	local sl = Instance.new("Frame")
	sl.BackgroundTransparency = 1
	sl.Parent = sg
	local su = Instance.new("UIScale")
	su.Parent = sl
	local function fit2()
		local sz = sg.AbsoluteSize
		local sc = Scale.of(sz.X, sz.Y, touch)
		su.Scale = sc
		sl.Size = UDim2.fromScale(1 / sc, 1 / sc)
	end
	fit2()
	sg:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit2)
	sub = ShopPanel.subtitle(sl, touch)
end

local function focusSparkle(i)
	for j, p in sparkles do
		p.Rate = if j == i then 14 else 2.5
		p.Size = NumberSequence.new(if j == i then 0.35 else 0.22, 0)
	end
end

local function refresh()
	local it = Shop.ITEMS[index]
	ShopPanel.fill(refs, it, player:GetAttribute("Has_" .. it.id) or 0, Shop.MAX_EACH, player:GetAttribute("Silver") or 0, index, #Shop.ITEMS)
end

local function showItem(i)
	index = (i - 1) % #Shop.ITEMS + 1
	react = 0
	refresh()
	focusSparkle(index)
	SoundController.play("sparkle", 0.3)
	camTo(itemCF(index), 0.4)
end

local function setMode(m)
	SoundController.play("click", 0.5)
	mode = m
	refs.talk.Visible = m == "talk"
	refs.browse.Visible = m == "browse"
	if m == "browse" then
		say(Shop.line("browse"))
		play("point")
		showItem(index)
	else
		focusSparkle(0)
		camTo(headCF(), 0.5)
	end
end

local function hideCharacter(on)
	local c = player.Character
	if not c then
		return
	end
	for _, d in c:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = if on then 1 else 0
		end
	end
end

local exitScene

local function bindKeys()
	ContextActionService:BindActionAtPriority("ShopNav", function(_, st, input)
		if st ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Pass
		end
		local k = input.KeyCode
		if mode == "browse" then
			if k == Enum.KeyCode.Left or k == Enum.KeyCode.A or k == Enum.KeyCode.DPadLeft then
				showItem(index - 1)
			elseif k == Enum.KeyCode.Right or k == Enum.KeyCode.D or k == Enum.KeyCode.DPadRight then
				showItem(index + 1)
			elseif k == Enum.KeyCode.Return or k == Enum.KeyCode.E or k == Enum.KeyCode.ButtonA then
				ShopController.buy()
			elseif k == Enum.KeyCode.Backspace or k == Enum.KeyCode.Q or k == Enum.KeyCode.ButtonB then
				setMode("talk")
			end
		else
			if k == Enum.KeyCode.Return or k == Enum.KeyCode.E or k == Enum.KeyCode.ButtonA then
				setMode("browse")
			elseif k == Enum.KeyCode.Backspace or k == Enum.KeyCode.Q or k == Enum.KeyCode.ButtonB then
				exitScene()
			end
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.A, Enum.KeyCode.D, Enum.KeyCode.Return, Enum.KeyCode.E, Enum.KeyCode.Backspace, Enum.KeyCode.Q, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB)
end

local function enterScene()
	state = "scene"
	subTicket += 1
	sub.pill.Visible = false
	setHud(true)
	setMode("talk")
	root.CFrame = shownCF
	local cam = Workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	camTo(headCF(), 0.6)
	bindKeys()
	local ok, err = pcall(function()
		local c = controls()
		if c then
			c:Disable()
		end
		local r = hrp()
		if r then
			r.AssemblyLinearVelocity = Vector3.zero
			local at = station.Position + Vector3.new(0, r.Position.Y - station.Position.Y, 0)
			r.CFrame = CFrame.lookAt(at, Vector3.new(shownCF.Position.X, at.Y, shownCF.Position.Z))
		end
		hideCharacter(true)
	end)
	if not ok then
		warn("[Shop] enterScene", err)
	end
	face:Set("happy")
	play("wave")
	say(Shop.line("greet"))
	task.delay(1.4, function()
		face:Set("smile")
	end)
end

function exitScene()
	ContextActionService:UnbindAction("ShopNav")
	focusSparkle(0)
	setHud(false)
	hideCharacter(false)
	local cam = Workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Custom
	local c = controls()
	if c then
		c:Enable()
	end
	state = "up"
	cooldownAway = true
	face:Set("happy")
	play("wave")
	shout(Shop.line("bye"))
end

function ShopController.buy()
	local it = Shop.ITEMS[index]
	remotes.Shop:FireServer("buy", it.id)
end

local function onResult(id, ok, reason)
	if state ~= "scene" then
		return
	end
	react += 1
	local my = react
	camTo(headCF(), 0.3)
	if ok then
		SoundController.play("buy", 0.6)
		SoundController.play("coins", 0.5)
		face:Set("happy")
		play(if math.random() < 0.5 then "cheer" else "laugh")
		say(Shop.line("bought"))
	else
		SoundController.play("no", 0.7)
		face:Set(if reason == "poor" then "sad" else "surprise")
		say(Shop.line(if reason == "full" then "full" else "poor"))
	end
	task.delay(0.1, refresh)
	task.delay(1.7, function()
		if react == my and state == "scene" and mode == "browse" then
			face:Set("smile")
			camTo(itemCF(index), 0.35)
		end
	end)
end

local function addSparkles()
	for i, a in items do
		local att = Instance.new("Attachment")
		att.Name = "ShopSparkle"
		att.Position = Vector3.new(0, 0.9, 0)
		att.Parent = a
		local p = Instance.new("ParticleEmitter")
		p.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		p.Color = ColorSequence.new(Color3.fromRGB(255, 226, 140))
		p.LightEmission = 1
		p.Size = NumberSequence.new(0.22, 0)
		p.Lifetime = NumberRange.new(0.6, 1.1)
		p.Speed = NumberRange.new(0.3, 0.8)
		p.SpreadAngle = Vector2.new(180, 180)
		p.Rate = 2.5
		p.Parent = att
		sparkles[i] = p
	end
end

local function step(dt)
	face:Step(dt)
	local r = hrp()
	if not r then
		return
	end
	local d = (r.Position - station.Position) * Vector3.new(1, 0, 1)
	local dist = d.Magnitude
	local dm = ((r.Position - shownCF.Position) * Vector3.new(1, 0, 1)).Magnitude
	if state == "hidden" and dm < Shop.POP_RANGE then
		task.spawn(rise)
	elseif state == "up" then
		if dm > Shop.POP_RANGE + 3 then
			task.spawn(lower)
		elseif cooldownAway then
			if dist > Shop.LEAVE_RANGE then
				cooldownAway = false
			end
		elseif dist < Shop.TALK_RANGE * 0.75 or (dm < 7.5 and (r.Position - shownCF.Position):Dot(station.Position - shownCF.Position) > 0) then
			enterScene()
		end
		-- turn his head a little toward you while he waits
		if state == "up" then
			local flat = Vector3.new(r.Position.X, shownCF.Position.Y, r.Position.Z)
			local want = CFrame.lookAt(shownCF.Position, flat)
			local yaw = math.clamp(select(2, shownCF:ToObjectSpace(want):ToEulerAnglesYXZ()), -0.6, 0.6)
			root.CFrame = root.CFrame:Lerp(shownCF * CFrame.Angles(0, yaw, 0), math.min(1, dt * 4))
		end
	end
end

local function find()
	local lobby = Workspace:WaitForChild("Lobby", 30)
	if not lobby then
		return false
	end
	items = {}
	local deadline = os.clock() + 30
	while os.clock() < deadline do
		for _, d in lobby:GetDescendants() do
			if d.Name == "Merchant" and d:IsA("Model") then
				merchant = d
			elseif d:IsA("BasePart") then
				if d.Name == "ShopkeeperSpot" then
					spot = d
				elseif d.Name == "Station" and d:GetAttribute("Station") == "Shop" then
					station = d
				elseif d.Name == "ShopItem" then
					items[d:GetAttribute("Slot")] = d
				end
			end
		end
		if merchant and spot and station and #items == #Shop.ITEMS then
			return true
		end
		task.wait(1)
	end
	return false
end

function ShopController.start()
	if Config.isJourney() then
		return
	end
	remotes = Net.client()
	task.spawn(function()
		if not find() then
			warn("[Shop] stall pieces not found (merchant/spot/station/items)")
			return
		end
		root = merchant:WaitForChild("HumanoidRootPart")
		hum = merchant:WaitForChild("Humanoid")
		local depth = merchant:GetAttribute("HideDepth") or 7
		hiddenCF = root.CFrame
		shownCF = hiddenCF * CFrame.new(0, depth, 0)
		face = MerchantFace.new(merchant:FindFirstChild("Head"))
		loadTracks()
		play("idle")
		addSparkles()
		buildGui()
		refs.shop.Activated:Connect(function()
			setMode("browse")
		end)
		refs.leave.Activated:Connect(function()
			exitScene()
		end)
		refs.prev.Activated:Connect(function()
			showItem(index - 1)
		end)
		refs.nextB.Activated:Connect(function()
			showItem(index + 1)
		end)
		refs.buy.Activated:Connect(ShopController.buy)
		refs.back.Activated:Connect(function()
			setMode("talk")
		end)
		remotes.Shop.OnClientEvent:Connect(function(kind, id, ok, reason)
			if kind == "result" then
				onResult(id, ok, reason)
			end
		end)
		player:GetAttributeChangedSignal("Silver"):Connect(function()
			if state == "scene" and mode == "browse" then
				refresh()
			end
		end)
		RunService.PreRender:Connect(step)
	end)
end

return ShopController
