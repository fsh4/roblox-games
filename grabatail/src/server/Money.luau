--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Config = require(Shared.Config)
local Data = require(script.Parent.Data)
local Perks = require(script.Parent.Perks)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

local Money = {}
local EVERY = Config.Beat * 3
local last: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any

function Money.rate(player: Player): number
	local profile = Data.get(player)
	if not profile then
		return 0
	end
	return Catch.total(profile.Pets) * (if player:GetAttribute("Coins") then 2 else 1) * Perks.coins(player)
end

function Money.asleep(player: Player): number
	local profile = Data.get(player)
	if not profile then
		return 0
	end
	return Catch.total(profile.Pets) * (if player:GetAttribute("Coins") then 2 else 1) * Perks.lasting(player)
end

function Money.settle(player: Player)
	local profile = Data.get(player)
	if not profile then
		return
	end
	local now = os.clock()
	local from = last[player] or now
	last[player] = now
	profile.Coins += Money.rate(player) * (now - from)
end

function Money.tell(player: Player, more: { [string]: any }?)
	local profile = Data.get(player)
	if not profile then
		return
	end
	local patch: { [string]: any } = { Coins = profile.Coins, Income = Money.rate(player) }
	for key, value in more or {} do
		patch[key] = value
	end
	Tell.to(player, "Patch", patch)
end

function Money.add(player: Player, amount: number, why: string)
	local profile = Data.get(player)
	if profile then
		Money.settle(player)
		profile.Coins += amount
		Track.coins(player, amount, profile.Coins, why)
	end
end

function Money.take(player: Player, amount: number, why: string): boolean
	local profile = Data.get(player)
	if not profile then
		return false
	end
	Money.settle(player)
	if profile.Coins + 0.5 < amount then
		return false
	end
	profile.Coins = math.max(0, profile.Coins - amount)
	Track.coins(player, -amount, profile.Coins, why)
	return true
end

function Money.start()
	Perks.Settle = Money.settle
	table.insert(Data.Leaving, function(player)
		Money.settle(player)
		last[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(EVERY)
			for _, player in Players:GetPlayers() do
				if Data.get(player) and Money.rate(player) > 0 then
					Money.settle(player)
					Money.tell(player)
				end
			end
		end
	end)
end

return Money
