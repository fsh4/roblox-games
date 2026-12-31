--!strict
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Catch = require(Shared.Catch)
local Week = require(Shared.Week)
local Data = require(script.Parent.Data)
local Tell = require(script.Parent.Tell)

local Boards = {}
local SHOWN = { "Week", "Luck", "Pen" }
local latest: { [string]: { any } } = {}
local shown = Week.at(os.time())
local names: { [number]: string } = {}

local LATE = 200

local function store(key: string, week: number?): OrderedDataStore?
	local ok, result = pcall(function()
		return DataStoreService:GetOrderedDataStore(Config.BoardKey .. "_" .. (if key == "Week" then "Week" .. (week or Week.at(os.time())) else key))
	end)
	return if ok then result else nil
end

local function nameOf(id: number): string
	if names[id] then
		return names[id]
	end
	local player = Players:GetPlayerByUserId(id)
	if player then
		names[id] = player.DisplayName
		return player.DisplayName
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(id)
	end)
	names[id] = if ok then name else "Player"
	return names[id]
end

local function push(player: Player)
	local profile = Data.get(player)
	if not profile or not Data.live(player) or player.UserId <= 0 or player:GetAttribute("Wiped") then
		return
	end
	local rows: { [string]: number } = { Best = profile.Best, Week = Week.best(profile.Week, os.time()), Luck = profile.Luckiest, Pen = Catch.total(profile.Pets) }
	local id = tostring(player.UserId)
	local mark, now = profile.Week, os.time()
	local week = Week.at(now)
	if mark.Id == week - 1 and mark.Best >= 1 and now - Week.from(week) < LATE then
		task.spawn(function()
			local s = store("Week", mark.Id)
			if s then
				pcall(function()
					s:SetAsync(id, math.floor(mark.Best))
				end)
			end
		end)
	end
	task.spawn(function()
		for key, value in rows do
			local s = store(key)
			if s and value >= 1 then
				pcall(function()
					s:SetAsync(id, math.floor(value))
				end)
			end
		end
	end)
end

function Boards.top(week: number): { number }?
	local s = store("Week", week)
	if not s then
		return nil
	end
	local ok, pages = pcall(function()
		return s:GetSortedAsync(false, 10)
	end)
	if not ok then
		return nil
	end
	local ids = {}
	for _, entry in pages:GetCurrentPage() do
		table.insert(ids, tonumber(entry.key) or 0)
	end
	return ids
end

function Boards.crown(id: number)
	latest.Champ = if id > 0 then { nameOf(id) } else nil
	Tell.all("Boards", latest)
end

function Boards.forget(id: number)
	for _, key in { "Best", "Week", "Luck", "Pen" } do
		local s = store(key)
		if s then
			pcall(function()
				s:RemoveAsync(tostring(id))
			end)
		end
	end
end

local function read()
	local week = Week.at(os.time())
	if week ~= shown then
		shown, latest.Week, latest.Champ = week, {}, nil
	end
	for _, key in SHOWN do
		local s = store(key)
		if s then
			local ok, pages = pcall(function()
				return s:GetSortedAsync(false, 10)
			end)
			if ok then
				local rows = {}
				for rank, entry in pages:GetCurrentPage() do
					rows[rank] = { nameOf(tonumber(entry.key) or 0), entry.value, tonumber(entry.key) }
				end
				latest[key] = rows
			end
		end
	end
	Tell.all("Boards", latest)
end

function Boards.start()
	table.insert(Data.Leaving, push)
	Tell.on("Boards", function(player)
		Tell.to(player, "Boards", latest)
	end)
	task.spawn(function()
		while true do
			read()
			task.wait(75)
			for _, player in Players:GetPlayers() do
				push(player)
				task.wait(0.5)
			end
		end
	end)
end

return Boards
