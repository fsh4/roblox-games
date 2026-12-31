--!strict
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Powers = require(Shared.Powers)
local Week = require(Shared.Week)
local Boards = require(script.Parent.Boards)
local Data = require(script.Parent.Data)
local Money = require(script.Parent.Money)
local Perks = require(script.Parent.Perks)
local Potions = require(script.Parent.Potions)
local Runs = require(script.Parent.Runs)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

type Extra = { Key: string, Count: number }

local Champ = {}
local SETTLE, EVERY = 300, 30
local dice = Random.new()
local found: { Week: number, Id: number }?

local function staff(id: number): boolean?
	local ok, groups = pcall(function()
		return GroupService:GetGroupsAsync(id)
	end)
	if not ok or type(groups) ~= "table" then
		return nil
	end
	for _, row in groups do
		if row.Id == Powers.Group then
			return row.Rank >= Powers.Rank
		end
	end
	return false
end

local function find(week: number): number?
	local rows = Boards.top(week)
	if not rows then
		return nil
	end
	for _, id in rows do
		local ours = staff(id)
		if ours == nil then
			return nil
		elseif not ours then
			return id
		end
	end
	return 0
end

local function bottle(profile: Data.Profile, key: string, count: number): Extra?
	return if Potions.add(profile, key, count) then { Key = key, Count = count } else nil
end

local function coins(player: Player): Extra
	local amount = math.max(Week.Prize.Coins, math.floor(Money.rate(player) * Week.Prize.Hours * 3600))
	Money.add(player, amount, "Champ")
	return { Key = "Coins", Count = amount }
end

local function give(player: Player, week: number)
	local profile = Data.get(player)
	if not profile or not Data.live(player) or profile.Held or player:GetAttribute("Wiped") or Runs.Live[player] then
		return
	end
	if profile.Champ >= week or profile.Joined >= Week.from(week + 1) then
		return
	end
	profile.Champ = week
	local prize = bottle(profile, Week.Prize.Potion, 1) or coins(player)
	local roll = dice:NextNumber()
	local extra = (if roll < 0.2 then bottle(profile, "Cosmic", 1) elseif roll < 0.55 then bottle(profile, "Lucky", 3) else nil) or coins(player)
	Perks.give(player, "Mega", Week.Prize.Minutes)
	Potions.send(player)
	Money.tell(player)
	Tell.to(player, "Champ", { prize, extra })
	Track.event(player, "Champ")
end

local function step()
	local now = os.time()
	local week = Week.at(now)
	if now - Week.from(week) < SETTLE then
		return
	end
	if not found or found.Week ~= week - 1 then
		local id = find(week - 1)
		if not id then
			return
		end
		found = { Week = week - 1, Id = id }
		Boards.crown(id)
	end
	local player = if found and found.Id > 0 then Players:GetPlayerByUserId(found.Id) else nil
	if player and found then
		give(player, found.Week)
	end
end

function Champ.start()
	task.spawn(function()
		while true do
			task.wait(EVERY)
			pcall(step)
		end
	end)
end

return Champ
