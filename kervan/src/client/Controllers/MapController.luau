-- v46 the road map: M, the MAP button or the gamepad's Select opens it. The whole road, the oases and the city, the
-- undug sand mounds (red X, from the server's Workspace.MoundMap) and where everyone is.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Journey = require(Shared.Journey)
local MapPanel = require(Shared.Ui.MapPanel)
local Scale = require(Shared.Ui.Scale)

local MapController = {}

local player = Players.LocalPlayer
local sheetGui: ScreenGui
local buttonRoot: Frame
local buttonScale: UIScale
local refs = nil
local layout = nil
local open = false
local builtFor = Vector2.zero

local function isTouch()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function viewport(): Vector2
	local cam = Workspace.CurrentCamera
	return if cam then cam.ViewportSize else Vector2.new(1280, 720)
end

local function ensureLayout()
	if layout then
		return layout
	end
	local seed = Workspace:GetAttribute("JourneySeed")
	if not seed then
		return nil
	end
	local sp = Journey.spine(seed)
	sp.seed = seed
	layout = MapPanel.layout(sp, Journey.plan(sp, seed))
	return layout
end

local function refreshMounds()
	if refs and layout then
		MapPanel.setMounds(refs, layout, MapPanel.parse(Workspace:GetAttribute("MoundMap")))
	end
end

local function refreshPlayers()
	if not refs or not layout then
		return
	end
	local list = {}
	local mine = nil
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r then
			if p == player then
				mine = { r.Position.X, r.Position.Z, true }
			else
				table.insert(list, { r.Position.X, r.Position.Z, false })
			end
		end
	end
	if mine then
		table.insert(list, mine)
	end
	MapPanel.setPlayers(refs, layout, list)
end

local function build()
	local m = ensureLayout()
	if not m then
		return false
	end
	for _, ch in sheetGui:GetChildren() do
		ch:Destroy()
	end
	local v = viewport()
	builtFor = v
	local shade = Instance.new("TextButton")
	shade.Name = "Shade"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = Color3.new(0, 0, 0)
	shade.BackgroundTransparency = 0.55
	shade.BorderSizePixel = 0
	shade.Size = UDim2.fromScale(1, 1)
	shade.ZIndex = 1
	shade.Parent = sheetGui
	shade.Activated:Connect(function()
		MapController.toggle(false)
	end)
	refs = MapPanel.build(sheetGui, isTouch(), m, MapPanel.cellPx(v.X, v.Y))
	refs.close.Activated:Connect(function()
		MapController.toggle(false)
	end)
	refreshMounds()
	refreshPlayers()
	return true
end

function MapController.toggle(want: boolean?)
	local on = if want == nil then not open else want
	if on and (not refs or (viewport() - builtFor).Magnitude > 1) then
		if not build() then
			return
		end
	end
	open = on
	sheetGui.Enabled = on
	if on then
		refreshMounds()
		refreshPlayers()
	end
end

function MapController.isOpen(): boolean
	return open
end

local function placeButton()
	local v = viewport()
	buttonScale.Scale = Scale.of(v.X, v.Y, isTouch())
end

function MapController.start()
	if not Config.isJourney() then
		return
	end
	local pg = player:WaitForChild("PlayerGui")
	sheetGui = Instance.new("ScreenGui")
	sheetGui.Name = "KervanMap"
	sheetGui.ResetOnSpawn = false
	sheetGui.IgnoreGuiInset = true
	sheetGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sheetGui.DisplayOrder = 12
	sheetGui.Enabled = false
	sheetGui.Parent = pg

	local bg = Instance.new("ScreenGui")
	bg.Name = "KervanMapButton"
	bg.ResetOnSpawn = false
	bg.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	bg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	bg.DisplayOrder = 4
	bg.Parent = pg
	buttonRoot = Instance.new("Frame")
	buttonRoot.Name = "Root"
	buttonRoot.BackgroundTransparency = 1
	buttonRoot.Size = UDim2.fromScale(1, 1)
	buttonRoot.Parent = bg
	buttonScale = Instance.new("UIScale")
	buttonScale.Parent = buttonRoot
	local button = MapPanel.button(buttonRoot, isTouch())
	button.Size = UDim2.new(0, button.Size.X.Offset, 0, button.Size.Y.Offset)
	button.Activated:Connect(function()
		MapController.toggle()
	end)
	placeButton()
	bg:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		placeButton()
		buttonRoot.Size = UDim2.fromScale(1 / buttonScale.Scale, 1 / buttonScale.Scale)
		if open then
			build()
		end
	end)
	buttonRoot.Size = UDim2.fromScale(1 / buttonScale.Scale, 1 / buttonScale.Scale)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or UserInputService:GetFocusedTextBox() then
			return
		end
		if input.KeyCode == Enum.KeyCode.M or input.KeyCode == Enum.KeyCode.ButtonSelect then
			MapController.toggle()
		elseif input.KeyCode == Enum.KeyCode.Escape and open then
			MapController.toggle(false)
		end
	end)
	Workspace:GetAttributeChangedSignal("MoundMap"):Connect(refreshMounds)
	Workspace:GetAttributeChangedSignal("JourneySeed"):Connect(function()
		layout = nil
		refs = nil
		if open then
			MapController.toggle(true)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			if open then
				refreshPlayers()
			end
		end
	end)
end

return MapController
