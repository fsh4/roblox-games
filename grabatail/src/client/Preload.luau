--!strict
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Worlds = require(Shared.Worlds)
local Assets = require(script.Parent.Assets)
local Guard = require(script.Parent.Guard)
local Net = require(script.Parent.Net)
local Audio = require(script.Parent.Sound)
local Vfx = require(script.Parent.Scenes.Vfx) :: any
local Store = require(script.Parent.Store)
local Icons = require(script.Parent.UI.Icons)

local Preload = {}
local LIMIT, LATE = 9, 1.2
local LANES, LOT, CALM = 6, 6, 3
local SIGHT = 900
local BATCH, REST, LOOK, LOOKS = 12, 0.25, 4, 8
local ART = { "Icons", "Gear", "More", "Extra", "Event", "Gloss", "Gloss2", "Toy", "Stud", "Puff", "Glow", "Shade", "Ring", "Star", "AnimalsN1" }
local FIRST = { "Click", "Hover", "Open", "Close", "Grab", "Latch", "Swing", "Snore", "Perfect", "Chain", "Yank", "Boost", "Swoosh", "Leap", "Land", "Gallop", "Wind", "Slide", "Coin", "Pig1", "Pig2", "Pig3" }
local PACK = { 12402863039, 14322954718, 87962185594365, 107202748597502, 17062452122 }
local library = ReplicatedStorage:WaitForChild("Models")

local lost: { [string]: boolean } = {}
local missing: { string } = {}

local function load(list: { any })
	if #list > 0 then
		pcall(function()
			ContentProvider:PreloadAsync(list, function(id, status)
				if status == Enum.AssetFetchStatus.Failure and not lost[id] then
					lost[id] = true
					table.insert(missing, string.match(id, "%d+") or id)
				end
			end)
		end)
	end
	if #missing > 0 then
		Guard.note("Assets", #missing .. " missing: " .. table.concat(missing, " ", 1, math.min(#missing, 12)))
		table.clear(missing)
	end
end

local function sky(world: string): { any }
	local list = {}
	for _, tail in { "", "Up", "Dn", "Sun" } do
		table.insert(list, (Assets.Images :: any)["Sky" .. world .. tail])
	end
	return list
end

local function arts(): ({ any }, { any })
	local first, rest = sky(Worlds.List[1].Name), {}
	for _, name in ART do
		table.insert(first, (Assets.Images :: any)[name])
	end
	for name, id in Assets.Images do
		if not string.match(name, "^Animals[^N]%d") and not table.find(first, id) then
			table.insert(rest, id)
		end
	end
	return first, rest
end

local function seen(): { any }
	local camera = Workspace.CurrentCamera
	local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local eye = if root then root.CFrame.Position elseif camera then camera.CFrame.Position else Vector3.zero
	local list: { any }, far: { [any]: number } = {}, {}
	local known: { [string]: any } = {}
	for _, item in Workspace:GetDescendants() do
		if item:IsA("MeshPart") and item.MeshId ~= "" then
			local gap = (item.CFrame.Position - eye).Magnitude
			local before = known[item.MeshId]
			if gap < SIGHT and not before then
				known[item.MeshId] = item
				far[item] = gap
				table.insert(list, item)
			elseif before and gap < far[before] then
				far[before] = gap
			end
		end
	end
	table.sort(list, function(a, b)
		return far[a] < far[b]
	end)
	return list
end

local function mine(): ({ any }, { any })
	local models, looks = {}, {}
	for _, pet in Store.Profile.Pets do
		local look = Icons.page(pet.Name, pet.Variant)
		if look and #looks < LOOKS and not table.find(looks, look) then
			table.insert(looks, look)
		end
		local model = library:FindFirstChild("A_" .. pet.Name)
		if model and not pet.Barn and not table.find(models, model) then
			table.insert(models, model)
		end
	end
	return models, looks
end

local function effects(): { any }
	local list = {}
	for _, id in Vfx do
		table.insert(list, id)
	end
	for _, id in PACK do
		table.insert(list, string.format("rbxassetid://%.0f", id))
	end
	return list
end

local function props(): { any }
	local list = {}
	for _, folder in library:GetChildren() do
		if string.sub(folder.Name, 1, 2) == "P_" or folder.Name == "A_Charms" then
			table.insert(list, folder)
		end
	end
	return list
end

local function herd(index: number, start: string): { any }
	local name = Worlds.List[index].Name
	local list = {}
	for _, info in Animals.List do
		if info.World == name or (index == 1 and info.World == "Any") then
			table.insert(list, library:FindFirstChild(start .. info.Name))
		end
	end
	return list
end

local function world(index: number): { any }
	local list = herd(index, "A_")
	table.insert(list, library:FindFirstChild("W_" .. Worlds.List[index].Name))
	return list
end

local function lates(index: number): { any }
	local list = herd(index, "B_")
	table.move(herd(index, "A_Titan"), 1, #Animals.List, #list + 1, list)
	for _, info in Animals.List do
		local wing = if info.World == Worlds.List[index].Name then library:FindFirstChild("A_Titan" .. info.Name .. "Wing") else nil
		if wing then
			table.insert(list, wing)
		end
	end
	if index == 1 then
		table.insert(list, library:FindFirstChild("A_GiantWhale"))
	end
	return list
end

local reached = 0
local function part(value: number)
	if value > reached then
		reached = value
		Players.LocalPlayer:SetAttribute("Loaded", value)
	end
end

local function calm(list: { any })
	for from = 1, #list, BATCH do
		load(table.move(list, from, math.min(from + BATCH - 1, #list), 1, {}))
		task.wait(REST)
	end
end

local function rush(list: { any }, show: boolean)
	local lanes, lot = if show then LANES else CALM, if show then LOT else 1
	local at, done, busy = 1, 0, lanes
	local ended: number?
	for _ = 1, lanes do
		task.spawn(function()
			while at <= #list do
				local from = at
				at += lot
				load(table.move(list, from, math.min(from + lot - 1, #list), 1, {}))
				done = math.min(#list, done + lot)
				if show then
					part(0.2 + 0.75 * done / #list)
				end
			end
			ended = ended or os.clock()
			busy -= 1
		end)
	end
	while busy > 0 and not (ended and os.clock() - ended > LATE) do
		task.wait()
	end
end

function Preload.start()
	local open = false
	local function ready()
		if not open then
			open = true
			part(1)
			Net.send("Loaded")
		end
	end
	local me = Players.LocalPlayer
	me:GetAttributeChangedSignal("Skip"):Connect(ready)
	task.spawn(function()
		part(0.1)
		while not Store.Profile do
			task.wait(0.05)
		end
		part(0.2)
		task.delay(LIMIT, ready)
		task.wait(0.2)
		local first, rest = arts()
		local pets, looks = mine()
		local near = seen()
		table.move(near, 1, #near, #first + 1, first)
		task.spawn(function()
			load(Audio.warm(FIRST))
			load(Audio.first("Fair"))
		end)
		rush(first, true)
		ready()
		local got = { [1] = true }
		local lists = { pets, world(1), props() }
		for index = math.max(2, Worlds.at(Store.Profile.Best) - 1), Worlds.at(Store.Profile.Best) do
			got[index] = true
			table.insert(lists, world(index))
		end
		for _, list in lists do
			rush(list, false)
		end
		load(Audio.songs("Meadow"))
		load(Audio.songs("Fair"))
		calm(looks)
		calm(rest)
		calm(effects())
		calm(Audio.everything())
		calm(lates(1))
		load(Audio.songs("Stampede"))
		for index in got do
			if index > 1 then
				load(Audio.songs(Worlds.List[index].Name))
				calm(lates(index))
			end
		end
		while true do
			local best = Worlds.at(Store.Profile.Best)
			for index = 2, math.min(best + 1, #Worlds.List) do
				if not got[index] then
					got[index] = true
					load(Audio.songs(Worlds.List[index].Name))
					calm(world(index))
					calm(lates(index))
				end
			end
			task.wait(LOOK)
		end
	end)
end

return Preload
