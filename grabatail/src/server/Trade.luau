--!strict
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Config = require(Shared.Config)
local Intro = require(Shared.Intro)
local Layout = require(Shared.Pens)
local Bottles = require(Shared.Potions)
local Data = require(script.Parent.Data)
local Ledger = require(script.Parent.Ledger)
local Money = require(script.Parent.Money)
local Pens = require(script.Parent.Pens)
local Runs = require(script.Parent.Runs)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

type Bag = { [string]: number }
type Side = { Player: Player, Ids: { number }, Bag: Bag, Ready: boolean }
type Deal = { Sides: { Side }, At: number, Turn: number, Till: number?, Busy: boolean? }

local Trade = {}
local Rules = Config.Trade
local AGAIN = 20
local deals: { [Player]: Deal } = {}
local asks: { [Player]: { [Player]: number } } = {}
local asked: { [Player]: number } = {}

function Trade.open(player: Player): boolean
	local profile = Data.get(player)
	return Intro.on(profile, "Trade")
end

local function mark(player: Player)
	player:SetAttribute("TradeOpen", Trade.open(player))
end

local function free(player: Player): boolean
	local profile = Data.get(player)
	return profile ~= nil and profile.Held == nil and Data.live(player) and Trade.open(player) and player:GetAttribute("CanTrade") == true and not Runs.Live[player] and not deals[player]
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

local function kinds(bag: Bag): number
	local count = 0
	for _ in bag do
		count += 1
	end
	return count
end

local function owns(side: Side): boolean
	local profile = Data.get(side.Player)
	for key, count in side.Bag do
		if not Bottles.ByKey[key] or count < 1 or Bottles.count(profile, key) < count then
			return false
		end
	end
	return profile ~= nil
end

local function pour(profile: Data.Profile, bag: Bag?, way: number)
	for key, count in bag or {} do
		if Bottles.ByKey[key] then
			local after = Bottles.count(profile, key) + count * way
			profile.Potions[key] = if after > 0 then after else nil
		end
	end
end

local function show(deal: Deal)
	for _, side in deal.Sides do
		local mine, theirs = sides(deal, side.Player)
		Tell.to(side.Player, "Trade", {
			With = theirs.Player.UserId, Name = theirs.Player.DisplayName, Mine = mine.Ids, Theirs = pets(theirs) or {}, Bag = mine.Bag, Bottles = theirs.Bag, Ready = mine.Ready, Other = theirs.Ready,
			Count = if deal.Till then Rules.Count else nil, Busy = deal.Busy,
		})
	end
end

local function stop(deal: Deal, why: string?, good: boolean?)
	if deal.Busy then
		return
	end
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

local function room(side: Side, gain: number, bag: Bag): boolean
	local profile = Data.get(side.Player)
	for key, count in bag do
		if Bottles.count(profile, key) - (side.Bag[key] or 0) + count > Bottles.Most then
			return false
		end
	end
	return profile ~= nil and #profile.Pets - #side.Ids + gain <= profile.Slots + Layout.hold(profile.Slots)
end

local function pull(profile: Data.Profile, ids: { number })
	for index = #profile.Pets, 1, -1 do
		if table.find(ids, profile.Pets[index].Id) then
			table.remove(profile.Pets, index)
		end
	end
end

local function push(profile: Data.Profile, rows: { Catch.Pet }, own: boolean)
	for _, pet in rows do
		local inside = 0
		for _, other in profile.Pets do
			inside += if other.Barn then 0 else 1
		end
		local id = pet.Id
		if not own then
			id = profile.NextId
			profile.NextId += 1
		end
		table.insert(profile.Pets, { Id = id, Name = pet.Name, Variant = pet.Variant, Size = pet.Size, Odds = pet.Odds, Tag = pet.Tag, Barn = if inside >= profile.Slots or (own and pet.Barn) then true else nil })
	end
end

local function apply(player: Player, id: string, verdict: Ledger.Verdict): boolean
	local profile = Data.get(player)
	local held = if profile then profile.Held else nil
	if not profile or not held or held.Id ~= id or not Data.live(player) then
		return false
	end
	Money.settle(player)
	push(profile, if verdict == "Commit" then held.Take else held.Give, verdict ~= "Commit")
	pour(profile, if verdict == "Commit" then held.TakeP else held.GiveP, 1)
	profile.Held = nil
	Pens.changed(player, { Potions = profile.Potions })
	task.spawn(Data.save, player)
	return true
end

local function recover(player: Player)
	local profile = Data.get(player)
	local held = if profile then profile.Held else nil
	if not held or deals[player] or not Data.live(player) then
		return
	end
	local verdict = Ledger.decide(held.Id, "Abort")
	if verdict and not deals[player] and apply(player, held.Id, verdict) then
		Tell.to(player, "Toast", if verdict == "Commit" then "Your last trade is done!" else "Your trade was undone. Everything is back.")
	end
end

local function note(player: Player, rows: { Catch.Pet }, bag: Bag): { [string]: any }
	local list = {}
	for _, pet in rows do
		table.insert(list, string.format("%s:%d:%d:%s", pet.Name, pet.Variant, pet.Size, pet.Tag or ""))
	end
	return { Id = player.UserId, Pets = list, Potions = table.clone(bag) }
end

local function swap(deal: Deal)
	local a, b = deal.Sides[1], deal.Sides[2]
	local first, second = Data.get(a.Player), Data.get(b.Player)
	local gives, takes = pets(a), pets(b)
	if not first or not second or not gives or not takes or not owns(a) or not owns(b) or first.Held or second.Held or not Data.live(a.Player) or not Data.live(b.Player) or not Trade.open(a.Player) or not Trade.open(b.Player) or Runs.Live[a.Player] or Runs.Live[b.Player] then
		stop(deal, "Trade cancelled")
		return
	end
	if not room(a, #takes, b.Bag) or not room(b, #gives, a.Bag) then
		stop(deal, "Not enough room for this trade")
		return
	end
	for _, rows in { gives, takes } do
		for _, pet in rows do
			pet.Tag = pet.Tag or Ledger.tag()
		end
	end
	local id = Ledger.id()
	Money.settle(a.Player)
	Money.settle(b.Player)
	deal.Busy = true
	show(deal)
	first.Held = { Id = id, With = b.Player.UserId, Give = table.clone(gives), Take = table.clone(takes), GiveP = table.clone(a.Bag), TakeP = table.clone(b.Bag) }
	second.Held = { Id = id, With = a.Player.UserId, Give = table.clone(takes), Take = table.clone(gives), GiveP = table.clone(b.Bag), TakeP = table.clone(a.Bag) }
	pull(first, a.Ids)
	pull(second, b.Ids)
	pour(first, a.Bag, -1)
	pour(second, b.Bag, -1)
	local left, good = 2, 0
	for _, side in deal.Sides do
		task.spawn(function()
			local ok, saved = pcall(Data.save, side.Player)
			good += if ok and saved then 1 else 0
			left -= 1
		end)
	end
	while left > 0 do
		task.wait(0.05)
	end
	local verdict = Ledger.decide(id, if good == 2 then "Commit" else "Abort", { A = note(a.Player, gives, a.Bag), B = note(b.Player, takes, b.Bag) })
	local done = verdict == "Commit"
	if verdict then
		apply(a.Player, id, verdict)
		apply(b.Player, id, verdict)
	end
	deal.Busy = nil
	stop(deal, if done then "Trade done!" elseif verdict then "Trade failed. Nothing was lost." else "Trade is being checked. Your things are safe.", done)
	if done then
		for _, side in deal.Sides do
			Track.event(side.Player, "Trade", #gives + #takes)
		end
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
		mark(player)
		task.spawn(recover, player)
		local ok, policy
		for try = 1, 5 do
			ok, policy = pcall(function()
				return PolicyService:GetPolicyInfoForPlayerAsync(player)
			end)
			if ok or player.Parent ~= Players then
				break
			end
			task.wait(try * 3)
		end
		player:SetAttribute("CanTrade", ok and policy ~= nil and policy.IsPaidItemTradingAllowed == true)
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
		if not other or now - (asked[player] or -Rules.Each) < Rules.Each or not free(player) then
			return
		end
		asked[player] = now
		if not Trade.open(other) then
			Tell.to(player, "Toast", other.DisplayName .. " can trade from Rebirth " .. Intro.births("Trade"), true)
			return
		end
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
		if os.clock() - at > Rules.Ask or not free(player) or not free(other) then
			Tell.to(player, "Toast", "That trade is gone", true)
			return
		end
		local deal: Deal = { Sides = { { Player = other, Ids = {}, Bag = {}, Ready = false }, { Player = player, Ids = {}, Bag = {}, Ready = false } }, At = os.clock(), Turn = 0 }
		deals[player], deals[other] = deal, deal
		show(deal)
	end)
	Tell.on("TradePut", function(player, id: any)
		local deal, profile = deals[player], Data.get(player)
		if not deal or deal.Busy or not profile or type(id) ~= "number" then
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
			if not has or #mine.Ids + kinds(mine.Bag) >= Rules.Most then
				return
			end
			table.insert(mine.Ids, id)
		end
		touch(deal)
	end)
	Tell.on("TradeBottle", function(player, key: any, count: any)
		local deal, profile = deals[player], Data.get(player)
		if not deal or deal.Busy or not profile or type(key) ~= "string" or not Bottles.ByKey[key] or type(count) ~= "number" or count % 1 ~= 0 or count < 0 or count > Bottles.count(profile, key) then
			return
		end
		local mine = sides(deal, player)
		if count > 0 and not mine.Bag[key] and #mine.Ids + kinds(mine.Bag) >= Rules.Most then
			return
		end
		mine.Bag[key] = if count > 0 then count else nil
		touch(deal)
	end)
	Tell.on("TradeReady", function(player, on: any)
		local deal = deals[player]
		if not deal or deal.Busy then
			return
		end
		local mine, theirs = sides(deal, player)
		if on ~= true then
			touch(deal)
			return
		end
		if os.clock() - deal.At < Rules.Still or #mine.Ids + #theirs.Ids + kinds(mine.Bag) + kinds(theirs.Bag) == 0 or mine.Ready then
			return
		end
		mine.Ready = true
		if theirs.Ready then
			deal.Till = os.clock() + Rules.Count
			local turn = deal.Turn
			task.delay(Rules.Count, function()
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
	task.spawn(function()
		local beat = 0
		while true do
			task.wait(2)
			beat += 2
			for _, player in Players:GetPlayers() do
				mark(player)
				if beat % AGAIN == 0 then
					task.spawn(recover, player)
				end
			end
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
