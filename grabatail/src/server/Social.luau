--!strict
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Rules = require(Shared.Perks)
local Data = require(script.Parent.Data)
local Money = require(script.Parent.Money)
local Pens = require(script.Parent.Pens)
local Perks = require(script.Parent.Perks)
local Runs = require(script.Parent.Runs)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

local Social = {}
local EVERY = 90
local busy: { [Player]: boolean } = {}

local function store(): DataStore?
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("Invites")
	end)
	return if ok then result else nil
end

local function count()
	for _, player in Players:GetPlayers() do
		local pals = 0
		for _, other in Players:GetPlayers() do
			if other ~= player and player:GetAttribute("Friend" .. other.UserId) then
				pals += 1
			end
		end
		pals = math.min(pals, Rules.Pals)
		if Perks.pals(player) ~= pals then
			Perks.settle(player)
			player:SetAttribute("Pals", pals)
			Money.tell(player)
			Runs.stats(player)
		end
	end
end

local function meet(a: Player, b: Player)
	task.spawn(function()
		local ok, yes = pcall(function()
			return a:IsFriendsWithAsync(b.UserId)
		end)
		if ok and yes and a.Parent and b.Parent then
			a:SetAttribute("Friend" .. b.UserId, true)
			b:SetAttribute("Friend" .. a.UserId, true)
			count()
		end
	end)
end

local function thank(player: Player, profile: Data.Profile, guest: number, name: string)
	local key = tostring(guest)
	if profile.Guests[key] or profile.Invites >= Rules.Thanks.Most then
		return
	end
	profile.Guests[key] = true
	profile.Invites += 1
	local coins = math.max(Rules.Thanks.Coins, math.floor(Money.rate(player) * Rules.Thanks.Minutes * 60))
	Money.add(player, coins, "Invite")
	Perks.give(player, "Luck", Rules.Thanks.Luck)
	if profile.Invites == Rules.Thanks.Pet then
		Pens.add(player, { Id = profile.NextId, Name = "Unicorn", Variant = 5, Size = 2, Odds = 0 })
		profile.NextId += 1
		if bit32.band(profile.Tails.Unicorn or 0, 16) == 0 then
			profile.Tails.Unicorn = bit32.bor(profile.Tails.Unicorn or 0, 16)
		end
		Pens.changed(player, { Tails = profile.Tails, Max = Runs.max(player) })
	end
	Money.tell(player, { Invites = profile.Invites })
	Tell.to(player, "Toast", string.sub(name, 1, 24) .. " joined with your invite! 2x luck")
	Track.event(player, "Invited", profile.Invites)
end

local function collect(player: Player)
	local profile = Data.get(player)
	local box = store()
	if busy[player] or not profile or not box or not Data.live(player) or player.UserId <= 0 then
		return
	end
	busy[player] = true
	local rows: { any } = {}
	local ok = pcall(function()
		local key = "u" .. player.UserId
		local seen = box:GetAsync(key)
		if type(seen) ~= "table" or #seen == 0 then
			return
		end
		box:UpdateAsync(key, function(old: any)
			rows = if type(old) == "table" then old else {}
			return {}
		end)
	end)
	busy[player] = nil
	if ok and player.Parent then
		for _, row in rows do
			if type(row) == "table" and type(row.Id) == "number" then
				thank(player, profile, row.Id, tostring(row.Name or "A friend"))
			end
		end
	end
end

local function arrived(player: Player, profile: Data.Profile)
	if profile.Host ~= 0 or profile.Runs > 0 then
		return
	end
	local ok, data = pcall(function()
		return player:GetJoinData()
	end)
	local host = if ok and type(data) == "table" then (data :: any).ReferredByPlayerId else nil
	if type(host) ~= "number" or host <= 0 or host == player.UserId then
		return
	end
	profile.Host = host
	Money.add(player, Rules.Welcome.Coins, "Invite")
	Perks.give(player, "Luck", Rules.Welcome.Luck)
	Money.tell(player)
	Tell.to(player, "Toast", "Friend gift: " .. Rules.Welcome.Coins .. " coins and 2x luck!")
end

local function rode(player: Player, profile: Data.Profile, run: Runs.Run)
	if profile.Host <= 0 or profile.Thanked or run.Lead then
		return
	end
	profile.Thanked = true
	local host, name = profile.Host, player.DisplayName
	task.spawn(function()
		local box = store()
		if not box then
			return
		end
		for try = 1, 3 do
			local ok = pcall(function()
				box:UpdateAsync("u" .. host, function(old: any)
					local list = if type(old) == "table" then old else {}
					if #list < 40 then
						table.insert(list, { Id = player.UserId, Name = name })
					end
					return list
				end)
			end)
			if ok then
				break
			end
			task.wait(try * 2)
		end
		local here = Players:GetPlayerByUserId(host)
		if here then
			collect(here)
		end
	end)
end

function Social.start()
	Players.PlayerAdded:Connect(function(player)
		for _, other in Players:GetPlayers() do
			if other ~= player then
				meet(player, other)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		busy[player] = nil
		task.defer(count)
	end)
	Data.Ready:Connect(function(player: Player, profile: Data.Profile)
		arrived(player, profile)
		task.spawn(collect, player)
	end)
	table.insert(Runs.Ended, rode)
	task.spawn(function()
		while true do
			task.wait(EVERY)
			for _, player in Players:GetPlayers() do
				collect(player)
			end
		end
	end)
end

assert(Animals.ByName.Unicorn)

return Social
