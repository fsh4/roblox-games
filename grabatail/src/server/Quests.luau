--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Intro = require(Shared.Intro)
local Rules = require(Shared.Quests)
local Data = require(script.Parent.Data)
local Money = require(script.Parent.Money)
local Perks = require(script.Parent.Perks)
local Runs = require(script.Parent.Runs)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

local Quests = {}

local function prize(player: Player): number
	return math.max(Rules.Coins * Rules.tier((Data.get(player) :: Data.Profile).Best) ^ 2, math.floor(Money.rate(player) * Rules.Income))
end

local function today(player: Player, profile: Data.Profile): { Rules.Row }
	local day = Runs.day()
	if profile.Quest.Day ~= day then
		local late = 0
		for _, row in profile.Quest.Rows do
			late += if row.Have >= row.Goal and not row.Done then 1 else 0
		end
		profile.Quest = { Day = day, Rows = Rules.roll(day, profile.Best) }
		if late > 0 and Intro.on(profile, "Quests") then
			Money.add(player, prize(player) * late, "Quest")
			Money.tell(player)
			Tell.to(player, "Toast", "Yesterday's quests paid out!")
		end
	end
	return profile.Quest.Rows
end

function Quests.send(player: Player)
	local profile = Data.get(player)
	if profile then
		Tell.to(player, "Patch", { Quest = { Rows = today(player, profile), Coins = prize(player), Left = 86400 - os.time() % 86400 } })
	end
end

function Quests.bump(player: Player, key: string, amount: number)
	local profile = Data.get(player)
	if not profile or amount <= 0 then
		return
	end
	local moved = false
	for _, row in today(player, profile) do
		if row.Key == key and row.Have < row.Goal then
			row.Have = math.min(row.Goal, row.Have + math.floor(amount))
			moved = moved or row.Have == row.Goal or row.Key ~= "Reps" or row.Have % 5 == 0
		end
	end
	if moved then
		Quests.send(player)
	end
end

function Quests.start()
	table.insert(Runs.Ended, function(player: Player, _profile: Data.Profile, run: Runs.Run)
		if run.Lead then
			return
		end
		Quests.bump(player, "Metres", math.max(run.Top - run.Start, 0))
		Quests.bump(player, "Grabs", run.Grabs)
		Quests.bump(player, "Perfects", math.min(run.Perfects, run.Grabs))
		Quests.bump(player, "Catches", #run.Cart + #run.Pack)
	end)
	Tell.on("Quest", function(player, index: any)
		local profile = Data.get(player)
		if not profile or not Intro.on(profile, "Quests") then
			return
		end
		local rows = today(player, profile)
		local row = if type(index) == "number" then rows[index] else nil
		if not row or row.Done or row.Have < row.Goal then
			return
		end
		row.Done = true
		local coins = prize(player)
		Money.add(player, coins, "Quest")
		Money.tell(player)
		local left = 0
		for _, other in rows do
			left += if other.Done then 0 else 1
		end
		if left == 0 then
			Perks.give(player, "Luck", Rules.Luck)
			Tell.to(player, "Toast", "All quests done! 2x luck for " .. Rules.Luck .. " minutes")
			Track.event(player, "Quests")
		else
			Tell.to(player, "Toast", "Quest done!")
		end
		Quests.send(player)
	end)
	task.spawn(function()
		local day = Runs.day()
		while true do
			task.wait(5)
			if Runs.day() ~= day then
				day = Runs.day()
				for _, player in Players:GetPlayers() do
					Quests.send(player)
				end
			end
		end
	end)
end

return Quests
