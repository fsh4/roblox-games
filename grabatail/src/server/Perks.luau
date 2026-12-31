--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Album = require(Shared.Album)
local Rebirth = require(Shared.Rebirth)
local Rules = require(Shared.Perks)
local Data = require(script.Parent.Data)
local Tell = require(script.Parent.Tell)

local Perks = {}
Perks.Settle = nil :: ((Player) -> ())?
Perks.Changed = {} :: { (Player) -> () }

type Lift = { Times: number, Till: number }
local all: Lift = { Times = 1, Till = 0 }
local own: { [Player]: Lift } = {}

local function lift(row: Lift?): number
	return if row and row.Till > os.time() then row.Times else 1
end

function Perks.boosted(player: Player, kind: string): boolean
	local profile = Data.get(player)
	return profile ~= nil and Rules.on(profile.Boost[kind], os.time())
end

function Perks.pals(player: Player): number
	return (player:GetAttribute("Pals") :: any) or 0
end

function Perks.coins(player: Player): number
	local profile = Data.get(player)
	return Rules.friends(Perks.pals(player)) * Rebirth.coins(if profile then profile.Rebirths else 0) * Album.coins(if profile then profile.Album else {}) * (if Perks.boosted(player, "Coins") then Rules.Boost else 1) * (if player:GetAttribute("Vip") then Rules.Vip else 1)
end

function Perks.lasting(player: Player): number
	local profile = Data.get(player)
	return Rebirth.coins(if profile then profile.Rebirths else 0) * Album.coins(if profile then profile.Album else {}) * (if player:GetAttribute("Vip") then Rules.Vip else 1)
end

function Perks.luck(player: Player): number
	local profile = Data.get(player)
	return Album.luck(if profile then profile.Album else {}) * (if Perks.boosted(player, "Mega") then Rules.Mega elseif Perks.boosted(player, "Luck") then Rules.Boost else 1) * lift(all) * lift(own[player])
end

function Perks.train(player: Player): number
	local profile = Data.get(player)
	return Rebirth.train(if profile then profile.Rebirths else 0)
end

local function show(player: Player)
	local profile = Data.get(player)
	if not profile then
		return
	end
	local luck = Perks.luck(player)
	if player:GetAttribute("LuckX") ~= luck then
		player:SetAttribute("LuckX", luck)
		for _, fn in Perks.Changed do
			fn(player)
		end
	end
end
Perks.show = show

function Perks.settle(player: Player)
	local fn = Perks.Settle
	if fn then
		fn(player)
	end
end

function Perks.give(player: Player, kind: string, minutes: number)
	local profile = Data.get(player)
	if not profile or not table.find(Rules.Kinds, kind) then
		return
	end
	Perks.settle(player)
	local now = os.time()
	profile.Boost[kind] = math.min(math.max(profile.Boost[kind] or 0, now) + math.floor(minutes * 60), now + Rules.Longest)
	show(player)
	Tell.to(player, "Patch", { Boost = profile.Boost })
end

function Perks.lift(player: Player?, times: number, seconds: number)
	local row = { Times = math.clamp(times, 1, Rules.Most), Till = os.time() + seconds }
	if player then
		own[player] = row
		show(player)
		return
	end
	all = row
	workspace:SetAttribute("LuckTimes", row.Times)
	workspace:SetAttribute("LuckTill", row.Till)
	for _, other in Players:GetPlayers() do
		show(other)
	end
end

function Perks.start()
	Data.Ready:Connect(function(player: Player)
		show(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		own[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				show(player)
			end
		end
	end)
end

return Perks
