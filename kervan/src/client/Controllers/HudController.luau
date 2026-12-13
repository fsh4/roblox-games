local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Ui = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Scale = require(Ui.Scale)
local T = require(Ui.Theme)

local HudController = {}

local player = Players.LocalPlayer
local gui, root, uiScale, refs
local extraScale = 1
local touchScale = 1
local hintTimer = 0
local ridingNow = false
local sprintedOnce = false

local function isTouch()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function journey()
	return Workspace:GetAttribute("Mode") == "Journey"
end

local function idleHint()
	return if journey() then (if isTouch() then Hud.TOUCH_HINT else Hud.DEFAULT_HINT) else ""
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

local function applyScale()
	if not gui then
		return
	end
	local size = gui.AbsoluteSize
	local s = Scale.of(size.X, size.Y, isTouch()) * extraScale
	uiScale.Scale = s
	root.Size = UDim2.fromScale(1 / s, 1 / s)
end

local function refreshAll()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		tweenBar("Health", hum.Health / math.max(hum.MaxHealth, 1))
	end
	tweenBar("Stamina", (player:GetAttribute("Stamina") or 100) / math.max(player:GetAttribute("StaminaMax") or 100, 1))
	tweenBar("Water", (player:GetAttribute("Thirst") or 100) / 100)
	tweenBar("Food", (player:GetAttribute("Hunger") or 100) / 100)
	refs.silverText.Text = Hud.formatNumber(player:GetAttribute("Silver") or 0)
	refs.meritText.Text = Hud.formatNumber(player:GetAttribute("Merit") or 0)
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
	refs.hint.Visible = true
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
	applyScale()
	refreshAll()
	refs.hint.Visible = journey() and not sprintedOnce
	HudController.refs = refs
	HudController.root = root
end

HudController.showHint = showHint

-- riding swaps the sprint tip for the riding controls
function HudController.setRiding(on)
	ridingNow = on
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
		refs.hint.Visible = on and journey() and not sprintedOnce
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
	HudController.build()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyScale)
	Workspace:GetAttributeChangedSignal("Mode"):Connect(HudController.build)
	for _, a in { "Stamina", "StaminaMax", "Thirst", "Hunger", "Silver", "Merit", "Exhausted" } do
		player:GetAttributeChangedSignal(a):Connect(refreshAll)
	end
	player:GetAttributeChangedSignal("Running"):Connect(function()
		if player:GetAttribute("Running") and not sprintedOnce then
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
	player.CharacterAdded:Connect(hookCharacter)
	if player.Character then
		task.spawn(hookCharacter, player.Character)
	end
	game:GetService("RunService").Heartbeat:Connect(function(dt)
		if hintTimer > 0 then
			hintTimer -= dt
			if hintTimer <= 0 and refs then
				refs.hintText.Text = idleHint()
				refs.hint.Visible = journey() and not sprintedOnce and not ridingNow
			end
		end
	end)
end

HudController.Theme = T
return HudController
