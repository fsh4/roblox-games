--!strict
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Worlds = require(Shared.Worlds)
local Assets = require(script.Parent.Assets)
local Recordings = require(script.Parent.Recordings)
local Store = require(script.Parent.Store)

local Preload = {}
local LIMIT = 6
local library = ReplicatedStorage:WaitForChild("Models")

local function load(list: { any })
	if #list > 0 then
		pcall(function()
			ContentProvider:PreloadAsync(list)
		end)
	end
end

local function images(): { any }
	local list = {}
	for _, id in Assets.Images do
		table.insert(list, id)
	end
	return list
end

local function sounds(): { any }
	local list = {}
	for _, ids in { Assets.Sounds, Recordings.list() } do
		for name, id in ids do
			local sound = Instance.new("Sound")
			sound.Name = name
			sound.SoundId = id
			table.insert(list, sound)
		end
	end
	return list
end

local function props(): { any }
	local list = {}
	for _, folder in library:GetChildren() do
		if string.sub(folder.Name, 1, 2) == "P_" then
			table.insert(list, folder)
		end
	end
	return list
end

local function world(index: number): { any }
	local name = Worlds.List[index].Name
	local list: { any } = { library:FindFirstChild("W_" .. name) }
	for _, info in Animals.List do
		if info.World == name or (index == 1 and info.Name == "Unicorn") then
			table.insert(list, library:FindFirstChild("A_" .. info.Name))
		end
	end
	return list
end

local function part(value: number)
	Players.LocalPlayer:SetAttribute("Loaded", value)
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
		load(images())
		part(0.5)
		load(world(1))
		part(0.75)
		load(props())
		while not Store.Profile do
			task.wait(0.05)
		end
		ready()
		load(sounds())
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
