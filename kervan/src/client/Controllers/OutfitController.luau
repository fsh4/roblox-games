-- Yusuf's CLASSES and CAMELS tabs (step 8d), driven from ShopController: builds the card list from Progress and
-- the player's attributes (silver, rank, what they own and take), sends buy / take to the server and shows a
-- still three-quarter view of each camel breed in its own colours.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Progress = require(Shared.Progress)
local Camel = require(Shared.Creatures.Camel)
local OutfitPanel = require(Shared.Ui.OutfitPanel)
local SoundController = require(script.Parent.SoundController)

local player = Players.LocalPlayer

local OutfitController = {}

local refs
local remotes
local kind = nil -- "Classes" | "Camels" | nil (hidden)
local say = nil -- Yusuf's subtitle, from ShopController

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

local function entries(k)
	local have = owned(k)
	local picked = if k == "Classes" then player:GetAttribute("Class") elseif k == "Camels" then player:GetAttribute("CamelBreed") else nil
	local out = {}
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
			state = stateOf(k, it, have, picked),
		})
	end
	return out
end

local function preview(view, colors)
	local world = Instance.new("WorldModel")
	world.Parent = view
	local look = Camel.visual("Ride", colors)
	look.Direct = true
	look.Model.Parent = world
	look:Update(CFrame.new(0, 3.2, 0), {})
	local cam = Instance.new("Camera")
	cam.FieldOfView = 34
	cam.CFrame = CFrame.lookAt(Vector3.new(-15, 9.5, -13), Vector3.new(0, 5.2, 0))
	cam.Parent = view
	view.CurrentCamera = cam
end

local function act(entry)
	if entry.state == "buy" then
		remotes.Progress:FireServer("buy", entry.kind, entry.id)
	elseif entry.state == "own" then
		remotes.Progress:FireServer("pick", entry.kind, entry.id)
	elseif entry.state == "rank" then
		SoundController.play("no", 0.5)
		if say then
			say("rank")
		end
	elseif entry.state == "poor" then
		SoundController.play("no", 0.5)
		if say then
			say("poor")
		end
	end
end

function OutfitController.refresh()
	if not refs or not kind then
		return
	end
	local groups
	if kind == "Classes" then
		groups = { { title = nil, entries = entries("Classes") } }
	else
		groups = { { title = "CAMEL BREEDS  \u{00B7}  the one you ride", entries = entries("Camels") }, { title = "CAMEL GEAR  \u{00B7}  fitted to every camel", entries = entries("Gear") } }
	end
	local pos = refs.scroll.CanvasPosition
	for _, card in OutfitPanel.fill(refs, groups) do
		if card.view then
			preview(card.view, card.entry.colors)
		end
		card.button.Activated:Connect(function()
			SoundController.play("click", 0.45)
			act(card.entry)
		end)
	end
	refs.scroll.CanvasPosition = pos
end

function OutfitController.show(k)
	kind = k
	refs.area.Visible = k ~= nil
	if k then
		refs.scroll.CanvasPosition = Vector2.zero
		OutfitController.refresh()
	end
end

function OutfitController.isOpen()
	return kind ~= nil
end

-- panel = the shop panel, top = its header height; sayKind(lineKind) speaks a Shop.LINES line
function OutfitController.attach(panel, touch, top, sayKind)
	remotes = Net.client()
	say = sayKind
	refs = OutfitPanel.build(panel, touch, top)
	remotes.Progress.OnClientEvent:Connect(function(what, action, k, id, ok, why)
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
		task.delay(0.1, OutfitController.refresh)
	end)
	for _, a in { "Silver", "Rank", "OwnedClasses", "OwnedCamels", "OwnedGear", "Class", "CamelBreed" } do
		player:GetAttributeChangedSignal(a):Connect(function()
			if kind then
				OutfitController.refresh()
			end
		end)
	end
	return refs
end

return OutfitController
