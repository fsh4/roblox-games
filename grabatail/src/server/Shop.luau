--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Gifts = require(Shared.Gifts)
local Gloves = require(Shared.Gloves)
local Grip = require(Shared.Grip)
local Intro = require(Shared.Intro)
local Products = require(Shared.Products)
local Util = require(Shared.Util)
local Config = require(Shared.Config)
local Data = require(script.Parent.Data)
local Eggs = require(script.Parent.Eggs)
local Money = require(script.Parent.Money)
local Passes = require(script.Parent.Passes)
local Pens = require(script.Parent.Pens)
local Perks = require(script.Parent.Perks)
local Quests = require(script.Parent.Quests)
local Runs = require(script.Parent.Runs)
local Spares = require(script.Parent.Spares)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

local TRIES = 5
local paid: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local Shop = {}

local function look(player: Player)
	local profile = Data.get(player)
	if profile then
		player:SetAttribute("Glove", profile.Glove)
		Runs.wear(player, profile)
	end
end

local function gift(profile: Data.Profile): (boolean, number)
	local day = Runs.day()
	if profile.Gift.Day == day then
		return false, profile.Gift.Streak
	end
	return true, if profile.Gift.Day == day - 1 then profile.Gift.Streak % #Gifts.Days + 1 else 1
end

local function present(player: Player, profile: Data.Profile): number
	return Gifts.scale(profile.Best, Catch.total(profile.Pets)) * (if Passes.has(player, "Vip") then 2 else 1)
end

local function pack(player: Player, item: Products.Item): number
	return math.max(item.Coins or 0, math.floor(Money.rate(player) * (item.Minutes or 0) * 60))
end

function Shop.send(player: Player)
	local profile = Data.get(player)
	if not profile then
		return
	end
	Money.settle(player)
	local away = if paid[player] then 0 else Pens.away(player, Runs.max(player))
	paid[player] = true
	if away > 0 then
		Money.add(player, away, "Away")
	end
	local open, streak = gift(profile)
	Tell.to(player, "Profile", {
		Coins = profile.Coins, Trained = profile.Trained, Best = profile.Best, Tails = profile.Tails, Worn = profile.Worn, Gloves = profile.Gloves, Glove = profile.Glove, Runs = profile.Runs, Open = profile.Open,
		Pets = profile.Pets, Slots = profile.Slots, Income = Money.rate(player), Luckiest = profile.Luckiest, Caught = profile.Caught, Away = away, Crates = profile.Crates, Bar = profile.Bar, Boost = profile.Boost, Rebirths = profile.Rebirths, Invites = profile.Invites, Gated = player:GetAttribute("Gated") == true, Spare = Spares.read(player, profile),
		Set = profile.Set, Max = Runs.max(player), Gift = { Open = open, Streak = streak, Scale = present(player, profile) }, Gold = Runs.gold(), Road = Runs.Road,
		Passes = Passes.all(player), Egg = Eggs.view(player), Goal = profile.Goal, Fused = profile.Fused, Album = profile.Album, Learn = profile.Learn, Race = profile.Race, Week = profile.Week,
	})
end

local function pass(player: Player, key: string)
	Money.settle(player)
	player:SetAttribute(key, true)
	local profile = Data.get(player)
	if not profile then
		return
	end
	local open, streak = gift(profile)
	Tell.to(player, "Patch", { Passes = Passes.all(player), Max = Runs.max(player), Income = Money.rate(player), Spare = Spares.read(player, profile), Gift = { Open = open, Streak = streak, Scale = present(player, profile) } })
	Pens.show(player)
end

local function receipt(info: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local profile = Data.wait(player)
	if not profile or not Data.live(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local id = tostring(info.PurchaseId)
	if profile.Bought[id] then
		return if Data.save(player) then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
	end
	for _, item in Products.Items do
		if item.Id == info.ProductId then
			if item.Key == "Chance" then
				if not Runs.revive(player) then
					local instead = math.max(1500, math.floor(Money.rate(player) * 600))
					Money.add(player, instead, "Pack")
					Money.tell(player)
					Tell.to(player, "Toast", "Too late to jump back in. Here are " .. Util.comma(instead) .. " coins instead.")
				end
			else
				Money.add(player, pack(player, item), "Pack")
				Money.tell(player, { Buy = item.Key })
			end
			profile.Bought[id] = true
			if Data.save(player) then
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

local function gate(player: Player)
	for try = 1, TRIES do
		local known, policy = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if not player.Parent then
			return
		end
		local shut = not known or policy.ArePaidRandomItemsRestricted == true
		if shut ~= (player:GetAttribute("Gated") == true) then
			player:SetAttribute("Gated", shut)
			Tell.to(player, "Patch", { Gated = shut })
		end
		if known then
			return
		end
		task.wait(2 ^ try)
	end
end

function Shop.start()
	local function join(player: Player, _profile: any)
		Passes.check(player, pass)
		look(player)
		Runs.stats(player)
		Track.step(player, "Loaded")
		gate(player)
	end
	Data.Ready:Connect(join)
	Tell.on("Hello", function(player)
		if Data.wait(player) then
			Passes.wait(player)
			Shop.send(player)
			Quests.send(player)
			Runs.show(player)
			for other, run in Runs.Live do
				if run.Lead then
					Tell.to(player, "Join", other.UserId, run.Lead.UserId, 1, run.Joined)
				end
			end
		end
	end)
	Tell.on("Buy", function(player, id: any)
		local profile = Data.get(player)
		local glove = if type(id) == "string" then Gloves.ByName[id] else nil
		if not profile or not glove or profile.Glove == id or Runs.Live[player] then
			return
		end
		if not profile.Gloves[id] then
			if not Data.live(player) or not Gloves.open(profile.Gloves, id) then
				return
			end
			if not Money.take(player, glove.Price, id) then
				return
			end
			profile.Gloves[id] = true
			Track.event(player, "Glove" .. id)
		end
		profile.Glove = id
		look(player)
		Money.tell(player, { Gloves = profile.Gloves, Glove = id })
	end)
	Tell.on("Wear", function(player, key: any)
		local profile = Data.get(player)
		if not profile or not Intro.on(profile, "Wear") or type(key) ~= "string" or #key > 24 then
			return
		end
		local parts = string.split(key, ":")
		local name, variant = parts[1], tonumber(parts[2])
		if #parts ~= 2 or not variant or not Animals.ByName[name] or not Animals.Variants[variant] or not Grip.owns(profile.Tails, name, variant) then
			return
		end
		key = name .. ":" .. variant
		local index = table.find(profile.Worn, key)
		if index then
			table.remove(profile.Worn, index)
		else
			local _, species = Grip.count(profile.Tails)
			while #profile.Worn >= Grip.slots(species) do
				table.remove(profile.Worn, 1)
			end
			table.insert(profile.Worn, key)
		end
		look(player)
		Tell.to(player, "Patch", { Worn = profile.Worn, Max = Runs.max(player) })
	end)
	Tell.on("WearBest", function(player)
		local profile = Data.get(player)
		if not profile or not Intro.on(profile, "Wear") then
			return
		end
		profile.Worn = Grip.best(profile.Tails)
		look(player)
		Tell.to(player, "Patch", { Worn = profile.Worn, Max = Runs.max(player) })
	end)
	Tell.on("Gift", function(player)
		local profile = Data.get(player)
		if not profile or not Intro.on(profile, "Gift") then
			return
		end
		local open, streak = gift(profile)
		if not open then
			return
		end
		local day = Gifts.Days[streak]
		local amount = day.Coins * present(player, profile)
		profile.Gift.Day = Runs.day()
		profile.Gift.Streak = streak
		Money.add(player, amount, "Gift")
		for _, kind in day.Boosts do
			Perks.give(player, kind, streak)
		end
		Money.tell(player, { Gift = { Open = false, Streak = streak, Scale = present(player, profile) }, Won = amount })
	end)
	Tell.on("Set", function(player, key: any, value: any)
		local profile = Data.get(player)
		if profile and (key == "Music" or key == "Sound" or key == "Low") and type(value) == "boolean" then
			(profile.Set :: any)[key] = value
		elseif profile and key == "Show" and (value == 1 or value == 2 or value == 3 or value == 4) then
			profile.Set.Show = value
		end
	end)
	Tell.on("Scene", function(player, name: any)
		local profile = Data.get(player)
		if profile and type(name) == "string" and table.find(Config.Scenes, name) then
			local set = profile.Set :: any
			set.Scenes = set.Scenes or {}
			set.Scenes[name] = math.min((set.Scenes[name] or 0) + 1, 99)
		end
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, bought)
		local item = if bought then Passes.find(id) else nil
		if not item or Passes.has(player, item.Key) then
			return
		end
		if Passes.sure(player, item) then
			pass(player, item.Key)
			Track.event(player, "Pass" .. item.Key)
			Tell.to(player, "Toast", item.Name .. " is yours. Thank you!")
		else
			Tell.to(player, "Toast", "Still waiting for Roblox. If you bought a pass, rejoin to get it.")
		end
	end)
	MarketplaceService.ProcessReceipt = receipt
	task.spawn(function()
		local day = Runs.day()
		while true do
			task.wait(5)
			if Runs.day() ~= day then
				day = Runs.day()
				for _, player in Players:GetPlayers() do
					local profile = Data.get(player)
					if profile then
						local open, streak = gift(profile)
						Tell.to(player, "Patch", { Gift = { Open = open, Streak = streak, Scale = present(player, profile) } })
					end
				end
			end
		end
	end)
end

return Shop
