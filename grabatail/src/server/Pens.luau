--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Config = require(Shared.Config)
local Layout = require(Shared.Pens)
local Data = require(script.Parent.Data)
local Money = require(script.Parent.Money)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

local Pens = {}
local owners: { [number]: Player } = {}
local COOL = 0.12
local acted: { [Player]: number } = {}

local function view(player: Player): { any }?
	local profile = Data.get(player)
	local index = player:GetAttribute("Pen")
	if not profile or type(index) ~= "number" then
		return nil
	end
	local rows = {}
	for _, pet in Layout.sorted(profile.Pets) do
		table.insert(rows, { pet.Id, Animals.Index[pet.Name], pet.Variant, pet.Size })
	end
	return { player.UserId, index, profile.Slots, rows, Money.rate(player) }
end

local function show(player: Player)
	local row = view(player)
	if row then
		Tell.all("Pen", row)
	end
end
Pens.show = show

local function changed(player: Player, more: { [string]: any }?)
	local profile = Data.get(player)
	if not profile then
		return
	end
	local patch = more or {}
	patch.Pets = profile.Pets
	patch.Slots = profile.Slots
	Money.tell(player, patch)
	show(player)
	local stats = player:FindFirstChild("leaderstats")
	local income = stats and stats:FindFirstChild("Coins/s")
	if income and income:IsA("IntValue") then
		income.Value = math.floor(Money.rate(player))
	end
end
Pens.changed = changed

local function placed(profile: Data.Profile): number
	local count = 0
	for _, pet in profile.Pets do
		if not pet.Barn then
			count += 1
		end
	end
	return count
end

local function find(profile: Data.Profile, id: any): (Catch.Pet?, number)
	if type(id) == "number" then
		for index, pet in profile.Pets do
			if pet.Id == id then
				return pet, index
			end
		end
	end
	return nil, 0
end

local function weakest(profile: Data.Profile, barn: boolean): Catch.Pet?
	local found: Catch.Pet?
	for _, pet in profile.Pets do
		if (pet.Barn == true) == barn and (not found or Catch.income(pet) < Catch.income(found)) then
			found = pet
		end
	end
	return found
end

local function quick(player: Player): boolean
	local now = os.clock()
	if now - (acted[player] or 0) < COOL then
		return false
	end
	acted[player] = now
	return true
end

function Pens.add(player: Player, pet: Catch.Pet): (string, number)
	local profile = Data.get(player)
	if not profile then
		return "None", 0
	end
	Money.settle(player)
	local barn = #profile.Pets - placed(profile)
	local how, sold = "Pen", 0
	if placed(profile) >= profile.Slots then
		local low = weakest(profile, false)
		if low and Catch.income(low) < Catch.income(pet) then
			low.Barn = true
			how = "Swap"
		else
			pet.Barn = true
			how = "Barn"
		end
		if barn >= Config.Pen.Keep then
			local worst = weakest(profile, true)
			if worst and (not pet.Barn or Catch.income(worst) < Catch.income(pet)) then
				local _, index = find(profile, worst.Id)
				table.remove(profile.Pets, index)
				sold = Catch.price(worst)
			elseif pet.Barn then
				sold = Catch.price(pet)
				how = "Sold"
			end
			profile.Coins += sold
		end
	end
	if how ~= "Sold" then
		table.insert(profile.Pets, pet)
	end
	profile.Caught += 1
	profile.Luckiest = math.max(profile.Luckiest, pet.Odds)
	return how, sold
end

function Pens.away(player: Player): number
	local profile = Data.get(player)
	if not profile then
		return 0
	end
	local night = player:GetAttribute("Night") == true
	local gone = math.clamp(os.time() - profile.Seen, 0, if night then Config.Pen.Night else Config.Pen.Away)
	profile.Seen = os.time()
	if gone < 60 then
		return 0
	end
	return math.floor(Money.rate(player) * gone * (if night then Config.Pen.NightRate else Config.Pen.AwayRate))
end

function Pens.start()
	local function join(player: Player)
		for index = 1, Layout.Count do
			if not owners[index] then
				owners[index] = player
				player:SetAttribute("Pen", index)
				break
			end
		end
	end
	for _, player in Players:GetPlayers() do
		join(player)
	end
	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(function(player)
		for index, owner in owners do
			if owner == player then
				owners[index] = nil
				Tell.all("PenGone", index)
			end
		end
		acted[player] = nil
	end)
	Data.Ready:Connect(function(player: Player)
		show(player)
	end)
	Tell.on("Pens", function(player)
		for _, other in Players:GetPlayers() do
			local row = view(other)
			if row then
				Tell.to(player, "Pen", row)
			end
		end
	end)
	Tell.on("Slot", function(player)
		local profile = Data.get(player)
		local price = if profile then Layout.price(profile.Slots) else nil
		if not profile or not price or not quick(player) or not Money.take(player, price, "Slot") then
			return
		end
		profile.Slots = Layout.grow(profile.Slots)
		for _ = 1, profile.Slots - placed(profile) do
			local best: Catch.Pet?
			for _, pet in profile.Pets do
				if pet.Barn and (not best or Catch.income(pet) > Catch.income(best)) then
					best = pet
				end
			end
			if not best then
				break
			end
			best.Barn = nil
		end
		Track.event(player, "Slot", profile.Slots)
		changed(player, { Built = profile.Slots })
	end)
	Tell.on("Place", function(player, id: any)
		local profile = Data.get(player)
		if not profile or not quick(player) then
			return
		end
		local pet = find(profile, id)
		if not pet then
			return
		end
		Money.settle(player)
		if pet.Barn then
			if placed(profile) >= profile.Slots then
				local low = weakest(profile, false)
				if low then
					low.Barn = true
				end
			end
			pet.Barn = nil
		else
			pet.Barn = true
		end
		changed(player)
	end)
	Tell.on("Best", function(player)
		local profile = Data.get(player)
		if not profile or not quick(player) then
			return
		end
		Money.settle(player)
		local list = table.clone(profile.Pets)
		table.sort(list, function(a, b)
			local x, y = Catch.income(a), Catch.income(b)
			return if x == y then a.Id < b.Id else x > y
		end)
		for index, pet in list do
			pet.Barn = if index > profile.Slots then true else nil
		end
		changed(player)
	end)
	Tell.on("Sell", function(player, id: any)
		local profile = Data.get(player)
		if not profile or not quick(player) then
			return
		end
		local pet, index = find(profile, id)
		if not pet then
			return
		end
		Money.settle(player)
		local price = Catch.price(pet)
		table.remove(profile.Pets, index)
		profile.Coins += price
		Track.coins(player, price, profile.Coins, "Sell")
		changed(player, { Sold = price })
	end)
	Tell.on("SellBarn", function(player, rank: any)
		local profile = Data.get(player)
		if not profile or type(rank) ~= "number" or not quick(player) then
			return
		end
		Money.settle(player)
		local sum = 0
		for index = #profile.Pets, 1, -1 do
			local pet = profile.Pets[index]
			if pet.Barn and pet.Variant == 1 and pet.Size == 1 and Animals.ByName[pet.Name].Rarity <= math.min(rank, 3) then
				sum += Catch.price(pet)
				table.remove(profile.Pets, index)
			end
		end
		if sum > 0 then
			profile.Coins += sum
			Track.coins(player, sum, profile.Coins, "Sell")
			changed(player, { Sold = sum })
		end
	end)
end

return Pens
