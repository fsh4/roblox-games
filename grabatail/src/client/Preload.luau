--!strict
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Worlds = require(Shared.Worlds)
local Assets = require(script.Parent.Assets)
local Guard = require(script.Parent.Guard)
local Audio = require(script.Parent.Sound)
local Store = require(script.Parent.Store)

local Preload = {}
local LIMIT = 6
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

local function images(): { any }
	local list = {}
	for _, id in Assets.Images do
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

local function world(index: number): { any }
	local name = Worlds.List[index].Name
	local list: { any } = { library:FindFirstChild("W_" .. name) }
	for _, info in Animals.List do
		if info.World == name or (index == 1 and info.World == "Any") then
			table.insert(list, library:FindFirstChild("A_" .. info.Name))
			for _, big in { if info.Name == "StarWhale" then "A_GiantWhale" else "A_Titan" .. info.Name, "A_Titan" .. info.Name .. "Wing" } do
				table.insert(list, library:FindFirstChild(big))
			end
		end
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

function Preload.start()
	local open = false
	local function ready()
		if not open then
			open = true
			part(1)
		end
	end
	task.delay(LIMIT, function()
		while not Store.Profile do
			task.wait(0.1)
		end
		ready()
	end)
	task.spawn(function()
		part(0.25)
		local first: { any } = images()
		for _, list in { Audio.warm(FIRST), Audio.songs("Fair") } do
			table.move(list, 1, #list, #first + 1, first)
		end
		load(first)
		part(0.5)
		load(world(1))
		part(0.75)
		load(props())
		while not Store.Profile do
			task.wait(0.05)
		end
		ready()
		load(Audio.songs("Meadow"))
		load(Audio.everything())
		for _, name in { "Stampede", Worlds.List[Worlds.at(Store.Profile.Best)].Name } do
			load(Audio.songs(name))
		end
		local best = Worlds.at(Store.Profile.Best)
		for index = best + 1, 2, -1 do
			if Worlds.List[index] then
				load(world(index))
			end
		end
		for index = best + 2, #Worlds.List do
			load(world(index))
		end
	end)
end

return Preload
