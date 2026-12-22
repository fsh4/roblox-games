local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Ui = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Ui")
local Needs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Needs"))
local Hud = require(Ui.Hud)
local Progress = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Progress"))
local TopBar = require(Ui.TopBar)
local Group = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Group"))
local ActionButton = require(Ui.ActionButton)
local Scale = require(Ui.Scale)
local T = require(Ui.Theme)

local HudController = {}
HudController.topListeners = {}
HudController.hudListeners = {}

local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local gui, root, uiScale, refs
local top, barRoot -- Roblox top bar row (TopbarSafeInsets): route bar + settings button
local notice, topRoot -- under the row (CoreUISafeInsets, not scaled): notices, tutorial pill, place banner
local extraScale = 1
local touchScale = 1
local hintTimer = 0
local ridingNow = false
local sprintedOnce = false

local refreshJourneyNow

local function isTouch()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function journey()
	return Workspace:GetAttribute("Mode") == "Journey"
end

local rodeOnce = false
local function idleHint()
	if not journey() then
		return ""
	end
	if not rodeOnce then
		return if isTouch() then Hud.TOUCH_MOUNT_HINT else Hud.MOUNT_HINT
	end
	return if isTouch() then Hud.TOUCH_HINT else Hud.DEFAULT_HINT
end

local function tweenBar(name, frac)
	local b = refs and refs.bars[name]
	if not b then
		return
	end
	frac = math.clamp(frac, 0, 1)
	TweenService:Create(b.fill, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { Size = UDim2.new(frac, 0, 1, 0) }):Play()
	if b.num then
		b.num.Text = tostring(math.floor(frac * 100 + 0.5))
	end
end

-- phone buttons: an arc around Roblox's jump button (read from TouchGui, else Roblox's own size rule)
local function placeTouch()
	if not refs or not refs.run or not root then
		return
	end
	local s = uiScale.Scale
	local tg = player.PlayerGui:FindFirstChild("TouchGui")
	local frame = tg and tg:FindFirstChild("TouchControlFrame")
	local jb = frame and frame:FindFirstChild("JumpButton")
	local rp, rs = root.AbsolutePosition, gui.AbsoluteSize
	local cx, cy, d
	if jb and jb:IsA("GuiObject") and jb.AbsoluteSize.X > 0 then
		d = jb.AbsoluteSize.X
		cx = jb.AbsolutePosition.X + d / 2
		cy = jb.AbsolutePosition.Y + jb.AbsoluteSize.Y / 2
	else
		local small = math.min(rs.X, rs.Y) <= 500
		d = if small then 70 else 120
		cx = rp.X + rs.X - (d * 1.5 - 10) + d / 2
		cy = rp.Y + rs.Y - (if small then d + 20 else d * 1.75) + d / 2
	end
	Hud.placeTouch(refs, (cx - rp.X - rs.X) / s, (cy - rp.Y - rs.Y) / s, d / s)
end
HudController.placeTouch = placeTouch

local function applyScale()
	if not gui then
		return
	end
	local size = gui.AbsoluteSize
	local s = Scale.of(size.X, size.Y, isTouch()) * extraScale
	uiScale.Scale = s
	root.Size = UDim2.fromScale(1 / s, 1 / s)
	placeTouch()
end

local function refreshCamel()
	if not refs then
		return
	end
	if refs.camelNeeds then
		local folder = Workspace:FindFirstChild("Camels")
		local name = player:GetAttribute("CamelName")
		local camel = folder and name and folder:FindFirstChild(name)
		refs.camelNeeds.Visible = camel ~= nil and camel:GetAttribute("Feed") ~= nil
		if camel then
			for stat, fill in refs.camelBars do
				local v = (camel:GetAttribute(stat) or 100) / 100
				fill.Size = UDim2.new(math.clamp(v, 0, 1), 0, 1, 0)
				fill.BackgroundTransparency = if v < 0.25 then 0.15 + 0.35 * (math.sin(os.clock() * 8) * 0.5 + 0.5) else 0
			end
			local w = math.clamp(((camel:GetAttribute("Wound") :: number?) or 0) / 100, 0, 1)
			if refs.camelWound then
				local track = refs.camelWound.Parent :: GuiObject
				track.Visible = w > 0.01
				refs.camelWound.Size = UDim2.new(w, 0, 1, 0)
			end
		end
	end
end

local TEMP_COLOR = {
	hot = Color3.fromRGB(240, 72, 40),
	warm = Color3.fromRGB(255, 150, 40),
	mild = Color3.fromRGB(255, 214, 90),
	cool = Color3.fromRGB(120, 196, 255),
	cold = Color3.fromRGB(70, 130, 255),
}

local function refreshAll()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		tweenBar("Health", hum.Health / math.max(hum.MaxHealth, 1))
	end
	tweenBar("Stamina", (player:GetAttribute("Stamina") or 100) / math.max(player:GetAttribute("StaminaMax") or 100, 1))
	tweenBar("Water", (player:GetAttribute("Thirst") or 100) / 100)
	refs.silverText.Text = Hud.formatNumber(player:GetAttribute("Silver") or 0)
	local merit = player:GetAttribute("Merit") or 0
	refs.meritText.Text = "Rank " .. Progress.rank(merit) .. " | " .. Hud.formatNumber(merit)
	if refs.temp then
		local t = player:GetAttribute("Temp")
		refs.temp.Visible = t ~= nil
		if t then
			local word, key = Needs.feel(t)
			refs.tempText.Text = string.format("%d\u{00B0}C", t)
			refs.tempWord.Text = word
			refs.tempDot.BackgroundColor3 = TEMP_COLOR[key] or T.gold
		end
	end
	if refs.kmText then
		local km = Workspace:GetAttribute("JourneyKm") or 0
		local len = (Workspace:GetAttribute("JourneyLength") or 0) / 600
		refs.kmText.Text = if len > 0 then string.format("%.1f / %d km", km, math.floor(len + 0.5)) else string.format("%.1f km", km)
	end
	refreshCamel()
	local exhausted = player:GetAttribute("Exhausted")
	if refs.bars.Stamina then
		refs.bars.Stamina.fill.BackgroundTransparency = exhausted and 0.5 or 0
	end
end

local function showHint(text, seconds)
	if not refs then
		return
	end
	refs.hintText.Text = text
	refs.hint.Visible = not HudController.tutorialActive
	hintTimer = seconds or 0
end

function HudController.build()
	if root then
		root:Destroy()
	end
	root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.Parent = gui
	uiScale = Instance.new("UIScale")
	uiScale.Parent = root
	refs = Hud.build(root, { touch = isTouch(), journey = Workspace:GetAttribute("Mode") == "Journey", touchScale = touchScale })
	if journey() then
		refs.home = Hud.homeButton(root)
		refs.home.Activated:Connect(function()
			HudController.caravanCommand("home")
		end)
	end
	applyScale()
	HudController.buildTop()
	refreshAll()
	refs.hintText.Text = idleHint()
	refs.hint.Visible = journey() and not sprintedOnce and not HudController.tutorialActive
	HudController.refs = refs
	HudController.root = root
	placeTouch()
	for _, fn in HudController.hudListeners do
		task.spawn(fn, root)
	end
end

HudController.showHint = showHint

-- v10: the route bar and the settings button in the Roblox top bar row; the tutorial and notices under it
function HudController.topFrame()
	local size = top and top.AbsoluteSize or Vector2.new(0, 0)
	if size.X < 100 or size.Y < 20 then
		local inset = GuiService.TopbarInset
		size = if inset.Height > 0 then Vector2.new(inset.Width, inset.Height) else Vector2.new(700, 58)
	end
	local x = if top and top.AbsoluteSize.X >= 100 then top.AbsolutePosition.X else nil
	local screenW = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize.X or nil
	return TopBar.frame(size.X, size.Y, isTouch(), x, screenW)
end

function HudController.buildTop()
	if barRoot then
		barRoot:Destroy()
		barRoot = nil
	end
	if topRoot then
		topRoot:Destroy()
		topRoot = nil
	end
	if not top or not notice or not refs then
		return
	end
	barRoot = Instance.new("Frame")
	barRoot.Name = "Root"
	barRoot.BackgroundTransparency = 1
	barRoot.Size = UDim2.fromScale(1, 1)
	barRoot.Parent = top
	local f = HudController.topFrame()
	refs.gear = TopBar.gear(barRoot, f)
	if not journey() then
		refs.group, refs.groupBadge = TopBar.groupButton(barRoot, f, Group.icon(150))
		refs.daily, refs.dailyBadge = TopBar.dailyButton(barRoot, f)
	end
	topRoot = Instance.new("Frame")
	topRoot.Name = "Root"
	topRoot.BackgroundTransparency = 1
	topRoot.Size = UDim2.fromScale(1, 1)
	topRoot.Parent = notice
	HudController.noticeAt = HudController.noticeAt or { y = 6 }
	HudController.topRoot = topRoot
	HudController.barRoot = barRoot
	for _, fn in HudController.topListeners do
		task.spawn(fn, topRoot)
	end
	refreshJourneyNow()
end

local remotes
function HudController.caravanCommand(action)
	remotes = remotes or require(ReplicatedStorage.Shared.Net).client()
	remotes.Katar:FireServer(action)
end

-- the RETURN button once the city is reached (journey only; v22 has no route pill)
local function refreshJourney()
	if refs and refs.home and journey() then
		refs.home.Visible = (Workspace:GetAttribute("CaravanState") or "OnRoad") == "Arrived"
	end
end
HudController.refreshJourney = refreshJourney
refreshJourneyNow = refreshJourney

-- riding swaps the sprint tip for the riding controls
function HudController.setRiding(on)
	ridingNow = on
	if on and journey() then
		rodeOnce = true
	end
	if not refs then
		return
	end
	if on then
		local hint = if journey() then (if isTouch() then Hud.TOUCH_RIDE_HINT else Hud.RIDE_HINT) else (if isTouch() then Hud.TOUCH_LOBBY_RIDE_HINT else Hud.LOBBY_RIDE_HINT)
		showHint(hint, 8)
	else
		refs.hintText.Text = idleHint()
		refs.hint.Visible = journey() and not sprintedOnce
	end
end

-- on the back of a friend's camel: they drive, you only need to know how to get off
function HudController.setGuest(on)
	if refs and on then
		showHint(if isTouch() then Hud.TOUCH_GUEST_HINT else Hud.GUEST_HINT, 6)
	end
end

function HudController.setTouchScale(s)
	touchScale = s
	HudController.build()
end

function HudController.setLargeText(on)
	extraScale = on and 1.15 or 1
	applyScale()
end

function HudController.setHints(on)
	if refs then
		refs.hint.Visible = on and journey() and not sprintedOnce and not HudController.tutorialActive
	end
end

-- the tutorial pill says what to do: the hint line under it would only repeat it
function HudController.setTutorial(on)
	HudController.tutorialActive = on
	if refs then
		refs.hint.Visible = not on and journey() and not sprintedOnce
	end
end

function HudController.start()
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	end)
	gui = Instance.new("ScreenGui")
	gui.Name = "KervanHud"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = player:WaitForChild("PlayerGui")
	HudController.gui = gui
	top = Instance.new("ScreenGui")
	top.Name = "KervanTop"
	top.ResetOnSpawn = false
	top.IgnoreGuiInset = true
	top.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
	top.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	top.DisplayOrder = 4
	top.Parent = player:WaitForChild("PlayerGui")
	HudController.top = top
	notice = Instance.new("ScreenGui")
	notice.Name = "KervanNotice"
	notice.ResetOnSpawn = false
	notice.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	notice.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	notice.DisplayOrder = 5
	notice.Parent = player:WaitForChild("PlayerGui")
	HudController.notice = notice
	HudController.build()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		applyScale()
		HudController.buildTop()
	end)
	local pending = false
	local function rebuildTop()
		if pending then
			return
		end
		pending = true
		task.defer(function()
			pending = false
			HudController.buildTop()
		end)
	end
	top:GetPropertyChangedSignal("AbsoluteSize"):Connect(rebuildTop)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(rebuildTop)
	local function hookTouchGui(tg)
		if tg.Name ~= "TouchGui" then
			return
		end
		task.delay(0.5, placeTouch)
		local jb = tg:WaitForChild("TouchControlFrame", 10)
		jb = jb and jb:WaitForChild("JumpButton", 10)
		if jb then
			jb:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeTouch)
			jb:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeTouch)
			placeTouch()
		end
	end
	player.PlayerGui.ChildAdded:Connect(hookTouchGui)
	local existing = player.PlayerGui:FindFirstChild("TouchGui")
	if existing then
		task.spawn(hookTouchGui, existing)
	end
	Workspace:GetAttributeChangedSignal("Mode"):Connect(HudController.build)
	task.spawn(function()
		while true do
			task.wait(0.25)
			refreshCamel()
		end
	end)
	for _, a in { "Stamina", "StaminaMax", "Thirst", "Silver", "Merit", "Exhausted", "Temp", "Freezing" } do
		player:GetAttributeChangedSignal(a):Connect(refreshAll)
	end
	player:GetAttributeChangedSignal("Running"):Connect(function()
		if player:GetAttribute("Running") and not sprintedOnce and rodeOnce and refs then
			sprintedOnce = true
			refs.hint.Visible = false
		end
	end)
	player:GetAttributeChangedSignal("Exhausted"):Connect(function()
		if player:GetAttribute("Exhausted") then
			showHint("Out of breath - rest a moment", 2.5)
		end
	end)
	local function hookCharacter(c)
		local hum = c:WaitForChild("Humanoid", 10)
		if hum then
			hum.HealthChanged:Connect(refreshAll)
			refreshAll()
		end
	end
	Workspace:GetAttributeChangedSignal("JourneyKm"):Connect(refreshAll)
	player.CharacterAdded:Connect(hookCharacter)
	if player.Character then
		task.spawn(hookCharacter, player.Character)
	end
	local journeyT = 0
	game:GetService("RunService").Heartbeat:Connect(function(dt)
		journeyT -= dt
		if journeyT <= 0 then
			journeyT = 0.2
			refreshJourney()
		end
		if hintTimer > 0 then
			hintTimer -= dt
			if hintTimer <= 0 and refs then
				refs.hintText.Text = idleHint()
				refs.hint.Visible = journey() and not sprintedOnce and not ridingNow and not HudController.tutorialActive
			end
		end
	end)
end

-- tutorial: a soft gold glow that breathes on the HUD button the current step is about
-- (slot1..slot4, use, camel, load, run, call). Stays until the step is done.
local pulses = {}
local function pulseTarget(name)
	if not refs then
		return nil
	end
	local slot = string.match(name, "^slot(%d)$")
	if slot then
		local t = refs.hotbar and refs.hotbar.slot[tonumber(slot)]
		return t and t.button
	end
	if name == "use" then
		return refs.use and refs.use.button
	elseif name == "camel" then
		return refs.hotbar and refs.hotbar.camel
	end
	local r = refs[name]
	if type(r) == "table" then
		return r.button
	end
	return r
end

function HudController.pulse(name, on)
	local old = pulses[name]
	if old then
		old.tween:Cancel()
		old.stroke:Destroy()
		pulses[name] = nil
	end
	local b = on and pulseTarget(name)
	if not b then
		return
	end
	local ring = Instance.new("Frame")
	ring.Name = "TutorialPulse"
	ring.BackgroundTransparency = 1
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.new(1, 8, 1, 8)
	ring.ZIndex = b.ZIndex + 6
	local corner = b:FindFirstChildOfClass("UICorner")
	local c = Instance.new("UICorner")
	c.CornerRadius = if corner then UDim.new(corner.CornerRadius.Scale, corner.CornerRadius.Offset + 4) else UDim.new(0, 12)
	c.Parent = ring
	local st = Instance.new("UIStroke")
	st.Color = T.gold
	st.Thickness = 3
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = ring
	ring.Parent = b
	local tw = TweenService:Create(st, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Thickness = 6, Transparency = 0.6 })
	tw:Play()
	pulses[name] = { stroke = ring, tween = tw }
end

-- the big USE button: what you hold (nil hides it), hold progress 0..1
function HudController.setUse(id, word)
	if refs and refs.use then
		ActionButton.fill(refs.use, id, word)
	end
end

function HudController.useProgress(f)
	if refs and refs.use then
		ActionButton.progress(refs.use, f)
	end
end

HudController.Theme = T
return HudController
