-- v46 the Map item: hold it and tap (PlayController.opens.Map) to open a sheet of the land around you. The sheet
-- follows you square by square down the road; undug sand mounds are red X (Workspace.MoundMap), players diamonds.
-- It shuts when the map leaves your hand, on Escape / B, the close button or a tap beside it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cargo = require(Shared.Cargo)
local Config = require(Shared.Config)
local Journey = require(Shared.Journey)
local MapPanel = require(Shared.Ui.MapPanel)
local PlayController = require(script.Parent.PlayController)

local MapController = {}

local player = Players.LocalPlayer
local gui: ScreenGui
local refs = nil
local layout = nil
local open = false
local sp, plan = nil, nil
local builtFor = Vector2.zero

local function isTouch()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function viewport(): Vector2
	local cam = Workspace.CurrentCamera
	return if cam then cam.ViewportSize else Vector2.new(1280, 720)
end

local function root(): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- the map in hand: in the arms, or the bag slot picked
local function holding(): boolean
	local carry = Cargo.decode(player:GetAttribute("Carry"))
	if carry[1] then
		return carry[1] == "Map"
	end
	local bag = Cargo.decode(player:GetAttribute("Bag"))
	local held = player:GetAttribute("Held")
	return type(held) == "number" and bag[held] == "Map"
end

local function world()
	local seed = Workspace:GetAttribute("JourneySeed")
	if not seed then
		return false
	end
	if not sp or sp.seed ~= seed then
		sp = Journey.spine(seed)
		sp.seed = seed
		plan = Journey.plan(sp, seed)
		layout = nil
	end
	return true
end

local function tileNow(): number
	local r = root()
	if not r or not sp then
		return 0
	end
	local s = Journey.project(sp, r.Position)
	return MapPanel.tileOf(sp, s)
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

local function build(k: number)
	for _, ch in gui:GetChildren() do
		ch:Destroy()
	end
	layout = MapPanel.layout(sp, plan, k)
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
	shade.Parent = gui
	shade.Activated:Connect(function()
		MapController.toggle(false)
	end)
	refs = MapPanel.build(gui, isTouch(), layout, MapPanel.cellPx(v.X, v.Y))
	refs.close.Activated:Connect(function()
		MapController.toggle(false)
	end)
	refreshMounds()
	refreshPlayers()
end

function MapController.toggle(want: boolean?)
	local on = if want == nil then not open else want
	if on then
		if not world() then
			return
		end
		local k = tileNow()
		if not refs or not layout or layout.k ~= k or (viewport() - builtFor).Magnitude > 1 then
			build(k)
		end
	end
	open = on
	gui.Enabled = on
	if on then
		refreshMounds()
		refreshPlayers()
	end
end

function MapController.isOpen(): boolean
	return open
end

function MapController.start()
	if not Config.isJourney() then
		return
	end
	gui = Instance.new("ScreenGui")
	gui.Name = "KervanMap"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 12
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")
	PlayController.opens.Map = function()
		MapController.toggle()
	end
	UserInputService.InputBegan:Connect(function(input)
		if open and (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB) then
			MapController.toggle(false)
		end
	end)
	Workspace:GetAttributeChangedSignal("MoundMap"):Connect(refreshMounds)
	task.spawn(function()
		while true do
			task.wait(0.25)
			if open then
				if not holding() then
					MapController.toggle(false)
				elseif layout and tileNow() ~= layout.k then
					build(tileNow())
				else
					refreshPlayers()
				end
			end
		end
	end)
end

return MapController
