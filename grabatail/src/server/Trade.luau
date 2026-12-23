--!strict
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Config = require(Shared.Config)
local Data = require(script.Parent.Data)
local Money = require(script.Parent.Money)
local Pens = require(script.Parent.Pens)
local Runs = require(script.Parent.Runs)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

type Side = { Player: Player, Ids: { number }, Ready: boolean }
type Deal = { Sides: { Side }, At: number, Turn: number, Till: number? }

local Trade = {}
local MOST, ASK, EACH, STILL, COUNT = 6, 20, 4, 1.5, 3
local deals: { [Player]: Deal } = {}
local asks: { [Player]: { [Player]: number } } = {}
local asked: { [Player]: number } = {}

local function free(player: Player): boolean
	return Data.live(player) and player:GetAttribute("CanTrade") == true and not Runs.Live[player] and not deals[player]
end

local function sides(deal: Deal, player: Player): (Side, Side)
	if deal.Sides[1].Player == player then
		return deal.Sides[1], deal.Sides[2]
	end
	return deal.Sides[2], deal.Sides[1]
end

local function pets(side: Side): { Catch.Pet }?
	local profile = Data.get(side.Player)
	if not profile then
		return nil
	end
	local rows = {}
	for _, id in side.Ids do
		local found: Catch.Pet?
		for _, pet in profile.Pets do
			if pet.Id == id then
				found = pet
			end
		end
		if not found then
			return nil
		end
		table.insert(rows, found)
	end
	return rows
end

local function show(deal: Deal)
	for _, side in deal.Sides do
		local mine, theirs = sides(deal, side.Player)
		Tell.to(side.Player, "Trade", {
			With = theirs.Player.UserId, Name = theirs.Player.DisplayName, Mine = mine.Ids, Theirs = pets(theirs) or {}, Ready = mine.Ready, Other = theirs.Ready,
			Count = if deal.Till then COUNT else nil,
		})
	end
end

local function stop(deal: Deal, why: string?, good: boolean?)
	deal.Turn += 1
	for _, side in deal.Sides do
		if deals[side.Player] == deal then
			deals[side.Player] = nil
			if side.Player.Parent then
				Tell.to(side.Player, "Trade", nil, why, good)
			end
		end
	end
end

local function room(side: Side, gain: number): boolean
	local profile = Data.get(side.Player)
	return profile ~= nil and #profile.Pets - #side.Ids + gain <= profile.Slots + Config.Pen.Keep
end

local function pull(profile: Data.Profile, ids: { number })
	for index = #profile.Pets, 1, -1 do
		if table.find(ids, profile.Pets[index].Id) then
			table.remove(profile.Pets, index)
		end
	end
end

local function push(profile: Data.Profile, rows: { Catch.Pet })
	for _, pet in rows do
		local inside = 0
		for _, other in profile.Pets do
			inside += if other.Barn then 0 else 1
		end
		table.insert(profile.Pets, { Id = profile.NextId, Name = pet.Name, Variant = pet.Variant, Size = pet.Size, Odds = pet.Odds, Barn = if inside >= profile.Slots then true else nil })
		profile.NextId += 1
	end
end

local function swap(deal: Deal)
	local a, b = deal.Sides[1], deal.Sides[2]
	local first, second = Data.get(a.Player), Data.get(b.Player)
	local gives, takes = pets(a), pets(b)
	if not first or not second or not gives or not takes or not Data.live(a.Player) or not Data.live(b.Player) or Runs.Live[a.Player] or Runs.Live[b.Player] then
		stop(deal, "Trade cancelled")
		return
	end
	if not room(a, #takes) or not room(b, #gives) then
		stop(deal, "Not enough room in the barn")
		return
	end
	Money.settle(a.Player)
	Money.settle(b.Player)
	pull(first, a.Ids)
	pull(second, b.Ids)
	push(first, takes)
	push(second, gives)
	stop(deal, "Trade done!", true)
	for _, side in { a, b } do
		Pens.changed(side.Player)
		Track.event(side.Player, "Trade", #gives + #takes)
		task.spawn(Data.save, side.Player)
	end
end

local function touch(deal: Deal)
	deal.At = os.clock()
	deal.Turn += 1
	deal.Till = nil
	deal.Sides[1].Ready, deal.Sides[2].Ready = false, false
	show(deal)
end

local function target(player: Player, id: any): Player?
	local other = if type(id) == "number" then Players:GetPlayerByUserId(id) else nil
	return if other and other ~= player then other else nil
end

function Trade.start()
	Data.Ready:Connect(function(player: Player)
		local ok, policy = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		player:SetAttribute("CanTrade", ok and policy.IsPaidItemTradingAllowed == true)
	end)
	Players.PlayerRemoving:Connect(function(player)
		local deal = deals[player]
		if deal then
			stop(deal, "They left")
		end
		asks[player], asked[player] = nil, nil
		for _, row in asks do
			row[player] = nil
		end
	end)
	Tell.on("TradeAsk", function(player, id: any)
		local other = target(player, id)
		local now = os.clock()
		if not other or now - (asked[player] or -EACH) < EACH or not free(player) then
			return
		end
		asked[player] = now
		if not free(other) then
			Tell.to(player, "Toast", other.DisplayName .. " is busy right now", true)
			return
		end
		local row = asks[other] or {}
		asks[other] = row
		row[player] = now
		Tell.to(other, "TradeAsk", player.UserId, player.DisplayName)
		Tell.to(player, "Toast", "Trade sent to " .. other.DisplayName)
	end)
	Tell.on("TradeYes", function(player, id: any)
		local other = target(player, id)
		local row = asks[player]
		local at = if other and row then row[other] else nil
		if not other or not row or not at then
			return
		end
		row[other] = nil
		if os.clock() - at > ASK or not free(player) or not free(other) then
			Tell.to(player, "Toast", "That trade is gone", true)
			return
		end
		local deal: Deal = { Sides = { { Player = other, Ids = {}, Ready = false }, { Player = player, Ids = {}, Ready = false } }, At = os.clock(), Turn = 0 }
		deals[player], deals[other] = deal, deal
		show(deal)
	end)
	Tell.on("TradePut", function(player, id: any)
		local deal, profile = deals[player], Data.get(player)
		if not deal or not profile or type(id) ~= "number" then
			return
		end
		local mine = sides(deal, player)
		local index = table.find(mine.Ids, id)
		if index then
			table.remove(mine.Ids, index)
		else
			local has = false
			for _, pet in profile.Pets do
				has = has or pet.Id == id
			end
			if not has or #mine.Ids >= MOST then
				return
			end
			table.insert(mine.Ids, id)
		end
		touch(deal)
	end)
	Tell.on("TradeReady", function(player, on: any)
		local deal = deals[player]
		if not deal then
			return
		end
		local mine, theirs = sides(deal, player)
		if on ~= true then
			touch(deal)
			return
		end
		if os.clock() - deal.At < STILL or #mine.Ids + #theirs.Ids == 0 or mine.Ready then
			return
		end
		mine.Ready = true
		if theirs.Ready then
			deal.Till = os.clock() + COUNT
			local turn = deal.Turn
			task.delay(COUNT, function()
				if deals[player] == deal and deal.Turn == turn and mine.Ready and theirs.Ready then
					swap(deal)
				end
			end)
		end
		show(deal)
	end)
	Tell.on("TradeStop", function(player)
		local deal = deals[player]
		if deal then
			stop(deal, "Trade cancelled")
		end
	end)
	table.insert(Runs.Began, function(player)
		local deal = deals[player]
		if deal then
			stop(deal, "Trade cancelled")
		end
	end)
end

return Trade
