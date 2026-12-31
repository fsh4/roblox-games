--!strict
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Layout = require(Shared.Pens)
local Data = require(script.Parent.Data)
local Tell = require(script.Parent.Tell)

type Book = { [string]: number }

local Census = {}
local NAME, SHARDS = "Exist_v1", 8
local LOOK, FLUSH, FRESH = 30, 60, 240
local known: { Book } = {}
local waiting: { Book } = {}
for shard = 1, SHARDS do
	known[shard], waiting[shard] = {}, {}
end
local read: { number } = table.create(SHARDS, -math.huge)
local working: { boolean } = table.create(SHARDS, false)

local function key(name: string, variant: number, size: number): string
	return Animals.Index[name] .. "." .. variant .. "." .. size
end

local function shard(name: string): number
	return Animals.Index[name] % SHARDS + 1
end

local function good(value: any): Book
	local out: Book = {}
	if type(value) == "table" then
		for name, count in value do
			if type(name) == "string" and type(count) == "number" and count == count and count > 0 then
				out[name] = math.floor(count)
			end
		end
	end
	return out
end

local function count(player: Player)
	local profile = Data.get(player)
	if not profile or profile.Held or not Data.live(player) then
		return
	end
	local now: Book, home: { [string]: number } = {}, {}
	for _, pet in Layout.known(profile.Pets) do
		local name = key(pet.Name, pet.Variant, pet.Size)
		now[name] = (now[name] or 0) + 1
		home[name] = shard(pet.Name)
	end
	for name in profile.Census do
		now[name] = now[name] or 0
	end
	for name, many in now do
		local gap = many - (profile.Census[name] or 0)
		if gap ~= 0 then
			local place = home[name] or (tonumber(string.match(name, "^%d+")) or 0) % SHARDS + 1
			waiting[place][name] = (waiting[place][name] or 0) + gap
			profile.Census[name] = if many > 0 then many else nil
		end
	end
end

local function flush(place: number)
	local add = waiting[place]
	if working[place] or not next(add) then
		return
	end
	working[place], waiting[place] = true, {}
	local ok, after = pcall(function()
		return DataStoreService:GetDataStore(NAME):UpdateAsync("s" .. place, function(old: any)
			local book = good(old)
			for name, gap in add do
				local many = (book[name] or 0) + gap
				book[name] = if many > 0 then many else nil
			end
			return book
		end)
	end)
	if ok then
		known[place], read[place] = good(after), os.clock()
	else
		for name, gap in add do
			waiting[place][name] = (waiting[place][name] or 0) + gap
		end
	end
	working[place] = false
end

local function pull(place: number)
	if working[place] or os.clock() - read[place] < FRESH then
		return
	end
	working[place], read[place] = true, os.clock()
	local ok, book = pcall(function()
		return DataStoreService:GetDataStore(NAME):GetAsync("s" .. place)
	end)
	if ok then
		known[place] = good(book)
	else
		read[place] = os.clock() - FRESH + 30
	end
	working[place] = false
end

function Census.get(name: string, variant: number, size: number): number
	local place, id = shard(name), key(name, variant, size)
	return math.max((known[place][id] or 0) + (waiting[place][id] or 0), 0)
end

function Census.start()
	table.insert(Data.Leaving, count)
	Data.Ready:Connect(count)
	Tell.on("Exist", function(player, name: any, variant: any, size: any)
		if type(name) ~= "string" or not Animals.ByName[name] or Animals.hidden(name) or type(variant) ~= "number" or not Animals.Variants[variant] or type(size) ~= "number" or not Catch.Sizes[size] then
			return
		end
		pull(shard(name))
		Tell.to(player, "Exist", name, variant, size, math.max(Census.get(name, variant, size), 1))
	end)
	game:BindToClose(function()
		task.wait(2)
		for place = 1, SHARDS do
			task.spawn(flush, place)
		end
		local limit = os.clock() + 8
		while table.find(working, true) and os.clock() < limit do
			task.wait(0.1)
		end
	end)
	task.spawn(function()
		local beat = 0
		while true do
			task.wait(LOOK)
			beat += LOOK
			for _, player in Players:GetPlayers() do
				count(player)
			end
			if beat % FLUSH == 0 then
				for place = 1, SHARDS do
					task.spawn(flush, place)
				end
			end
		end
	end)
end

return Census
