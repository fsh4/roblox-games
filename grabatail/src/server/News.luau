--!strict
local HttpService = game:GetService("HttpService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Tell = require(script.Parent.Tell)

local News = {}
News.Server = 10000
News.World = 100000

local TOPIC = "catch1"
local EVERY, GAP = 20, 6
local sent, heard = -EVERY, -GAP
local waiting: any = nil

local function publish(row: any)
	sent = os.clock()
	pcall(function()
		MessagingService:PublishAsync(TOPIC, HttpService:JSONEncode(row))
	end)
end

function News.catch(player: Player, pet: Catch.Pet, after: number)
	if pet.Odds < News.Server then
		return
	end
	local name = player.DisplayName
	task.delay(after, function()
		Tell.all("News", name, pet, player.UserId)
	end)
	if pet.Odds < News.World then
		return
	end
	local row = { J = game.JobId, N = name, P = Animals.Index[pet.Name], V = pet.Variant, S = pet.Size, O = pet.Odds }
	if os.clock() - sent >= EVERY then
		publish(row)
	elseif not waiting or waiting.O < row.O then
		waiting = row
	end
end

local function receive(message: any)
	local ok, row = pcall(HttpService.JSONDecode, HttpService, message.Data)
	if not ok or type(row) ~= "table" or row.J == game.JobId or os.clock() - heard < GAP then
		return
	end
	local info = Animals.List[row.P]
	if type(row.N) ~= "string" or #row.N > 40 or not info or not Animals.Variants[row.V] or not Catch.Sizes[row.S] or type(row.O) ~= "number" then
		return
	end
	heard = os.clock()
	Tell.all("World", row.N, { Id = 0, Name = info.Name, Variant = row.V, Size = row.S, Odds = row.O })
end

function News.start()
	task.spawn(function()
		for try = 1, 5 do
			local ok = pcall(function()
				MessagingService:SubscribeAsync(TOPIC, receive)
			end)
			if ok then
				break
			end
			task.wait(try * 5)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(5)
			if waiting and os.clock() - sent >= EVERY and #Players:GetPlayers() > 0 then
				local row = waiting
				waiting = nil
				publish(row)
			end
		end
	end)
end

return News
