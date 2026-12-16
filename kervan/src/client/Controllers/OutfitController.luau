-- Yusuf's CLASSES and CAMELS tabs, driven from ShopController: builds the tiles from Progress and the player's
-- attributes (silver, rank, what they own and take), keeps the chosen tile per tab, sends buy / take to the
-- server, and shows each camel breed as a small turned 3D camel in its own colours.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Progress = require(Shared.Progress)
local Camel = require(Shared.Creatures.Camel)
local OutfitPanel = require(Shared.Ui.OutfitPanel)
local ShopPanel = require(Shared.Ui.ShopPanel)
local SoundController = require(script.Parent.SoundController)

local player = Players.LocalPlayer

local OutfitController = {}

local refs
local remotes
local kind = nil -- "Classes" | "Camels" | nil (hidden)
local chosen = {} -- kind -> index
local list = {}
local say = nil
local onShow = nil -- (entry, picked) the chosen tile, for the showroom

local function owned(k)
	local set = {}
	for id in string.gmatch(player:GetAttribute("Owned" .. k) or "", "[^,]+") do
		set[id] = true
	end
	return set
end

local function stateOf(k, it, have, picked)
	if have[it.id] then
		if k == "Gear" then
			return "fitted"
		end
		return if picked == it.id then "on" else "own"
	end
	if (player:GetAttribute("Rank") or 1) < it.rank then
		return "rank"
	end
	if (player:GetAttribute("Silver") or 0) < it.price then
		return "poor"
	end
	return "buy"
end

local function add(out, k, tag)
	local have = owned(k)
	local picked = if k == "Classes" then player:GetAttribute("Class") elseif k == "Camels" then player:GetAttribute("CamelBreed") else nil
	for _, it in Progress.KINDS[k] do
		table.insert(out, {
			id = it.id,
			kind = k,
			name = it.name,
			perks = it.perks,
			icon = it.icon,
			camel = k == "Camels",
			colors = it.colors,
			price = it.price,
			rank = it.rank,
			tag = tag,
			state = stateOf(k, it, have, picked),
		})
	end
end

local function entries(k)
	local out = {}
	if k == "Classes" then
		add(out, "Classes", nil)
	else
		add(out, "Camels", "BREED")
		add(out, "Gear", "GEAR")
	end
	return out
end

local function preview(t, e)
	if t.breed == e.id then
		return
	end
	if t.view then
		t.view:Destroy()
	end
	local view = Instance.new("ViewportFrame")
	view.Name = "View"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(170, 160, 150)
	view.LightColor = Color3.fromRGB(255, 240, 220)
	view.LightDirection = Vector3.new(-0.6, -1, -0.4)
	view.ZIndex = 26
	view.Parent = t.pic
	local world = Instance.new("WorldModel")
	world.Parent = view
	local ok = pcall(function()
		local look = Camel.visual("Ride", e.colors)
		look.Direct = true
		look.Model.Parent = world
		look:Update(CFrame.new(0, 3.2, 0), {})
	end)
	local cam = Instance.new("Camera")
	cam.FieldOfView = 40
	cam.CFrame = CFrame.lookAt(Vector3.new(-13, 8, -11), Vector3.new(0, 4.8, 0))
	cam.Parent = view
	view.CurrentCamera = cam
	t.view, t.breed = view, e.id
	if not ok then
		view:Destroy()
		t.view, t.breed = nil, nil
		t.icon.Visible = true
		t.icon.Image = ""
	end
end

local function draw()
	if not refs or not kind then
		return
	end
	list = entries(kind)
	local i = chosen[kind]
	if not i or not list[i] then
		i = 1
		for n, e in list do
			if e.state == "on" then
				i = n
				break
			end
		end
		chosen[kind] = i
	end
	OutfitPanel.fill(refs, list, i)
	if onShow then
		onShow(list[i], false)
	end
	for n, t in refs.tiles do
		local e = list[n]
		if e and e.camel then
			preview(t, e)
		elseif t.view then
			t.view:Destroy()
			t.view, t.breed = nil, nil
		end
	end
end
OutfitController.refresh = draw

function OutfitController.select(i)
	if not kind or not list[i] then
		return
	end
	if chosen[kind] ~= i then
		chosen[kind] = i
		SoundController.play("click", 0.4)
		draw()
		if onShow then
			onShow(list[i], true)
		end
	end
end

-- keys / pad: move the gold frame like on SUPPLIES
function OutfitController.move(d)
	if not kind then
		return
	end
	local i = (chosen[kind] or 1) + d
	if i >= 1 and i <= #list then
		OutfitController.select(i)
	end
end

function OutfitController.confirm()
	local e = kind and list[chosen[kind] or 1]
	if not e then
		return
	end
	if e.state == "buy" then
		remotes.Progress:FireServer("buy", e.kind, e.id)
	elseif e.state == "own" then
		remotes.Progress:FireServer("pick", e.kind, e.id)
	elseif e.state == "rank" or e.state == "poor" then
		SoundController.play("no", 0.5)
		if say then
			say(e.state)
		end
	end
end

function OutfitController.show(k)
	kind = k
	refs.area.Visible = k ~= nil
	draw()
end

function OutfitController.isOpen()
	return kind ~= nil
end

function OutfitController.current()
	return kind and list[chosen[kind] or 1]
end

-- panel = the shop panel; sayKind(lineKind) speaks a Shop.LINES line; shown(entry, picked) follows the chosen tile
function OutfitController.attach(panel, touch, sayKind, shown)
	remotes = Net.client()
	say = sayKind
	onShow = shown
	refs = OutfitPanel.build(panel, touch, ShopPanel, ShopPanel.bigButton)
	for i, t in refs.tiles do
		t.button.Activated:Connect(function()
			OutfitController.select(i)
		end)
	end
	refs.act.Activated:Connect(OutfitController.confirm)
	remotes.Progress.OnClientEvent:Connect(function(what, action, _, _, ok, why)
		if what ~= "result" then
			return
		end
		if ok then
			SoundController.play(if action == "buy" then "buy" else "pop", 0.6)
			if action == "buy" then
				SoundController.play("coins", 0.5)
			end
			if say then
				say(if action == "buy" then "outfit" else "take")
			end
		else
			SoundController.play("no", 0.6)
			if say then
				say(if why == "rank" then "rank" elseif why == "poor" then "poor" else "full")
			end
		end
		task.delay(0.1, draw)
	end)
	for _, a in { "Silver", "Rank", "OwnedClasses", "OwnedCamels", "OwnedGear", "Class", "CamelBreed" } do
		player:GetAttributeChangedSignal(a):Connect(draw)
	end
	return refs
end

return OutfitController
