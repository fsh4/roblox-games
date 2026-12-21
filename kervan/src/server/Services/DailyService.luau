--!strict
-- The daily gift (rules in Shared.Daily). Lobby only: the client asks, the server decides by its own clock and pays
-- through the profile, so a day can never be claimed twice.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Daily = require(Shared.Daily)
local Net = require(Shared.Net)
local Shop = require(Shared.Shop)
local DataService = require(script.Parent.DataService)

local DailyService = {}

local last: { [Player]: number } = {}

function DailyService.publish(player: Player, now: number?)
	local d = DataService.get(player)
	if d then
		player:SetAttribute("DailyCount", d.DailyCount)
		player:SetAttribute("DailyReady", Daily.ready(d.DailyDay, now or os.time()))
	end
end

function DailyService.claim(player: Player, now: number?): number?
	local slot = nil
	DataService.change(player, function(d)
		slot = Daily.claim(d, now or os.time(), Shop.MAX_EACH)
	end)
	DailyService.publish(player, now)
	return slot
end

function DailyService.start()
	local remotes = Net.server()
	if Config.isJourney() then
		return
	end
	-- a first visit already has its welcome gift: no line about a second one
	local function loaded(player: Player)
		local d = DataService.get(player)
		player:SetAttribute("DailyNudge", d ~= nil and d.WelcomeGift == true)
		DailyService.publish(player)
	end
	DataService.Loaded:Connect(loaded)
	for _, p in Players:GetPlayers() do
		if DataService.isLoaded(p) then
			loaded(p)
		end
	end
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
	remotes.Daily.OnServerEvent:Connect(function(player: Player)
		local now = os.clock()
		if last[player] and now - last[player] < Daily.COOLDOWN then
			return
		end
		last[player] = now
		remotes.Daily:FireClient(player, DailyService.claim(player) or 0)
	end)
	-- midnight passes while people stand in the lobby
	task.spawn(function()
		while true do
			task.wait(30)
			for _, p in Players:GetPlayers() do
				DailyService.publish(p)
			end
		end
	end)
end

return DailyService
