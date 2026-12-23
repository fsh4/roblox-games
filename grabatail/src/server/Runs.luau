--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Config = require(Shared.Config)
local Gloves = require(Shared.Gloves)
local Grip = require(Shared.Grip)
local Herd = require(Shared.Herd)
local Stampede = require(Shared.Stampede)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Badges = require(script.Parent.Badges)
local Characters = require(script.Parent.Characters)
local Data = require(script.Parent.Data)
local Money = require(script.Parent.Money)
local Pens = require(script.Parent.Pens)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

export type Run = {
	Seed: number,
	World: number,
	Start: number,
	Luck: Herd.Luck,
	At: number,
	S: number,
	Top: number,
	Coins: number,
	Grabs: number,
	Hitch: number,
	New: { { string | number } },
	Seen: { [number]: boolean },
	LastGrab: number,
	Lead: Player?,
	Joined: number,
	Chance: boolean,
	Over: boolean,
	Pulls: number,
	PullAt: number,
	Pay: number,
	Held: { Name: string, Variant: number, World: number },
	Perfects: number,
	Safe: boolean,
	First: boolean,
}

local Runs = {}
local NEWS = 1000
local GAP = 9
local caught: { [Player]: number } = {}
local dice = Random.new()
local live: { [Player]: Run } = {}
local offers: { [Player]: { any } } = {}
Runs.Live = live
Runs.Road = math.random(1, 1000000)

function Runs.day(): number
	return os.time() // 86400
end

function Runs.gold(): string
	return Herd.goldOfDay(Runs.day())
end

local function offer(player: Player)
	local profile = Data.get(player)
	if not profile then
		return
	end
	local list = {}
	local wild = Stampede.at(workspace:GetServerTimeNow())
	local luck: Herd.Luck = { Boost = if player:GetAttribute("Luck") then 2 else 1, Gold = Runs.gold(), First = profile.Runs == 0, Stampede = wild }
	for index, world in Worlds.List do
		local seed = math.random(1, 2 ^ 26)
		local name, variant = Herd.pick(seed, 0, index, luck)
		if profile.Runs == 0 and index == 1 then
			name, variant = "Pig", 1
		end
		list[index] = { Seed = seed, World = index, Start = if index == 1 then -34 else world.From + 12, Name = name, Variant = variant, Luck = luck }
	end
	offers[player] = list
	Tell.to(player, "Offer", list)
end

function Runs.max(player: Player): number
	local profile = Data.get(player)
	if not profile then
		return Config.Grip.Base
	end
	return Grip.max(profile.Trained, profile.Tails, player:GetAttribute("Grip") == true)
end

local function multiplier(player: Player, profile: Data.Profile): number
	return Gloves.ByName[profile.Glove].Coins * (if player:GetAttribute("Coins") then 2 else 1)
end

local function begin(player: Player, world: number, lead: Player?): Run?
	local profile = Data.get(player)
	local mine = offers[player]
	if not profile or not mine then
		return nil
	end
	local o = mine[world]
	local run: Run = {
		Seed = o.Seed, World = world, Start = o.Start, Luck = o.Luck, At = os.clock(), S = o.Start, Top = o.Start, Coins = 0, Grabs = 0, Hitch = 0, New = {}, Seen = {}, LastGrab = 0,
		Lead = lead, Joined = 0, Chance = false, Over = false, Pulls = 0, PullAt = 0, Pay = multiplier(player, profile),
		Held = { Name = o.Name, Variant = o.Variant, World = world }, Perfects = 0, Safe = false, First = profile.Runs == 0,
	}
	live[player] = run
	Characters.hold(player, true)
	player:SetAttribute("Running", true)
	return run
end

local function learn(player: Player, profile: Data.Profile, run: Run, name: string, variant: number)
	profile.Grabs += 1
	if not Grip.owns(profile.Tails, name, variant) then
		profile.Tails[name] = bit32.bor(profile.Tails[name] or 0, bit32.lshift(1, variant - 1))
		table.insert(run.New, { name, variant })
		Badges.give(player, "Tail")
		Tell.to(player, "Patch", { Tails = profile.Tails, Max = Runs.max(player) })
	end
end

local function limit(run: Run): number
	return run.Start + (os.clock() - run.At) * Config.Speed.Limit + Config.Speed.Slack
end

local function friends(player: Player): number
	local count = 0
	for _, other in Players:GetPlayers() do
		if other ~= player and player:GetAttribute("Friend" .. other.UserId) then
			count += 1
		end
	end
	return count
end

function Runs.count(player: Player, metres: number, perfects: number, wild: boolean, fell: boolean): Catch.Count
	local profile = Data.get(player)
	return {
		Metres = metres, Perfects = perfects, Glove = if profile then Gloves.ByName[profile.Glove].Luck else 0, Friends = friends(player),
		Pass = player:GetAttribute("Luck") == true, Stampede = wild, Fell = fell,
	}
end

local function catch(player: Player, profile: Data.Profile, run: Run): any
	local now = os.clock()
	if now - (caught[player] or -GAP) < GAP then
		return nil
	end
	caught[player] = now
	local held = run.Held
	local count = Runs.count(player, math.max(run.Top - run.Start, 0), math.min(run.Perfects, run.Grabs), run.Luck.Stampede == true, not run.Safe)
	local luck = Catch.luck(count)
	local pet = Catch.open(dice, profile.NextId, held.Name, held.Variant, held.World, luck, run.First)
	profile.NextId += 1
	local how, sold = Pens.add(player, pet)
	if pet.Variant > held.Variant then
		learn(player, profile, run, pet.Name, pet.Variant)
	end
	Track.event(player, "Catch", Animals.ByName[pet.Name].Rarity)
	if pet.Odds >= NEWS then
		task.delay(3, function()
			Tell.others(player, "News", player.DisplayName, pet)
		end)
	end
	return { Pet = pet, Luck = luck, Count = count, How = how, Sold = sold, Income = Catch.income(pet) }
end

local function finish(player: Player, quiet: boolean?)
	local run = live[player]
	if not run then
		return
	end
	live[player] = nil
	player:SetAttribute("Running", nil)
	local profile = Data.get(player)
	if not profile then
		return
	end
	local from = math.max(run.Start, 0)
	local share = 1
	if run.Lead then
		share = Config.Friend
		from = math.max(run.Joined, 0)
	end
	local top = math.max(run.Top, from)
	local before = Runs.max(player)
	local trained = 0
	local s = from
	while s < top do
		local e = math.min(s + 50, top)
		trained += Grip.train(s, e)
		s = e
	end
	trained *= share
	local coins = math.floor(run.Coins * run.Pay * share + 0.5)
	profile.Trained += trained
	Money.add(player, coins, "Run")
	if not run.Lead then
		profile.Runs += 1
	end
	local record = not run.Lead and top > profile.Best
	local bestBefore = profile.Best
	if record then
		profile.Best = math.floor(top)
	end
	if run.Lead then
		profile.Friends += 1
	end
	Track.event(player, "RunEnd", math.floor(top))
	Track.step(player, "FirstEnd")
	if run.Lead then
		Track.event(player, "RodeAlong")
	elseif profile.Runs == 2 then
		Track.step(player, "SecondRun")
	elseif profile.Runs == 5 then
		Track.step(player, "FifthRun")
	end
	if profile.Best >= Worlds.List[2].From then
		Track.step(player, "Savanna")
		Badges.reached(player, profile.Best)
	end
	local prize = if run.Lead then nil else catch(player, profile, run)
	Runs.stats(player)
	if quiet then
		return
	end
	Pens.changed(player)
	Tell.others(player, "Stop", player.UserId)
	Tell.to(player, "Result", {
		Top = math.floor(top), Best = profile.Best, Before = bestBefore, Record = record, Coins = coins, New = run.New, Grip = Runs.max(player), Was = before, World = run.World, Safe = run.Safe, Catch = prize,
		Profile = { Coins = profile.Coins, Trained = profile.Trained, Best = profile.Best, Tails = profile.Tails, Runs = profile.Runs, Max = Runs.max(player) },
	})
	offer(player)
	for other, theirs in live do
		if theirs.Lead == player then
			finish(other)
		end
	end
end

function Runs.stats(player: Player)
	local profile = Data.get(player)
	local stats = player:FindFirstChild("leaderstats")
	if not profile then
		return
	end
	if not stats then
		stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		for _, name in { "Best", "Coins/s" } do
			local value = Instance.new("IntValue")
			value.Name = name
			value.Parent = stats
		end
		stats.Parent = player
	end
	local folder = stats :: Instance
	local best, income = folder:FindFirstChild("Best") :: IntValue, folder:FindFirstChild("Coins/s") :: IntValue
	best.Value = profile.Best
	income.Value = math.floor(Money.rate(player))
end

function Runs.revive(player: Player): boolean
	local run = live[player]
	if run and run.Over and not run.Chance then
		run.Chance = true
		run.Over = false
		run.At -= 10
		Tell.to(player, "Revive")
		return true
	end
	return false
end

function Runs.offer(player: Player)
	offer(player)
end

function Runs.start()
	Tell.on("Start", function(player, world: any)
		local profile = Data.get(player)
		if live[player] or not profile or type(world) ~= "number" or not Worlds.List[world] or (world > 1 and profile.Best < Worlds.List[world].From) then
			return
		end
		local run = begin(player, world, nil)
		if run then
			local o = offers[player][world]
			learn(player, profile, run, o.Name, o.Variant)
			Track.step(player, "Grabbed")
			Tell.others(player, "Go", player.UserId, o.Name, o.Variant, o.Start)
		end
	end)
	Tell.on("Grab", function(player, k: any, s: any, how: any, home: any, perfect: any)
		local run = live[player]
		local profile = Data.get(player)
		if not run or not profile or run.Lead or run.Over or type(k) ~= "number" or k ~= k or k % 1 ~= 0 or k < 1 or k > 4000 or run.Seen[k] then
			return
		end
		local at = Util.clean(s, run.Start, limit(run))
		local now = os.clock()
		if not at or now - run.LastGrab < 0.35 then
			return
		end
		run.Seen[k] = true
		run.LastGrab = now
		run.Grabs += 1
		local world = Worlds.at(at)
		if (home == world - 1 and Worlds.at(at - 3000) == home) or (home == world + 1 and Worlds.at(at + 400) == home) then
			world = home
		end
		local name, variant = Herd.pick(run.Seed, k, world, run.Luck)
		run.Held = { Name = name, Variant = variant, World = world }
		if how == "Land" and perfect == true then
			run.Perfects += 1
		end
		if how == "Land" then
			Track.step(player, "Leaped")
			Track.step(player, "Landed")
		end
		learn(player, profile, run, name, variant)
	end)
	Tell.onState(function(player, data)
		local run = live[player]
		if not run or type(data) ~= "table" then
			return
		end
		local s = Util.clean(data[1], run.Start - 60, limit(run))
		if not s then
			return
		end
		local clean = table.create(12, 0)
		for index = 1, 12 do
			local value = data[index]
			if type(value) ~= "number" or value ~= value then
				return
			end
			clean[index] = value
		end
		run.S = s
		run.Top = math.max(run.Top, s)
		run.Hitch = math.clamp(data[12], 0, 24)
		for _, other in Players:GetPlayers() do
			if other ~= player then
				Tell.state(other, player, clean)
			end
		end
	end)
	Tell.on("Step", function(player, name: any)
		if type(name) == "string" and #name < 20 then
			Track.step(player, name)
		end
	end)
	Tell.on("Over", function(player)
		local run = live[player]
		if run then
			run.Over = true
		end
	end)
	Tell.on("End", function(player, top: any, coins: any, how: any)
		local run = live[player]
		if not run then
			return
		end
		if not run.Lead then
			local t = Util.clean(top, run.Start, limit(run)) or run.Top
			run.Top = math.max(run.Start, math.min(t, run.Top + 400))
			local span = math.max(run.Top - run.Start, 0)
			local world = Worlds.List[Worlds.at(run.Top)]
			local most = (span / 200 * 40 + run.Grabs * 60 + 40) * 10 * world.Coin
			run.Coins = Util.clean(coins, 0, most) or 0
			run.Safe = how == "Home" and not run.Over and span >= Config.Home.Metres - 30
			for other, theirs in live do
				if theirs.Lead == player then
					theirs.Top = run.Top
					local part = if span > 1 then math.clamp((run.Top - math.max(theirs.Joined, run.Start)) / span, 0, 1) else 0
					theirs.Coins = run.Coins * part
				end
			end
		end
		finish(player)
	end)
	Tell.on("Home", function(player)
		if not live[player] then
			Characters.hold(player, false)
		end
	end)
	Tell.on("Follow", function(player, id: any)
		local lead = if type(id) == "number" then Players:GetPlayerByUserId(id) else nil
		if live[player] or not lead or lead == player then
			return
		end
		local theirs = live[lead]
		if not theirs or theirs.Lead or theirs.Over then
			return
		end
		local run = begin(player, 1, lead)
		if run then
			run.Joined = theirs.S
			run.Top = theirs.S
			local place = 0
			for _, other in live do
				if other.Lead == lead then
					place += 1
				end
			end
			Tell.all("Join", player.UserId, lead.UserId, place, theirs.S)
		end
	end)
	Tell.on("Pull", function(player)
		local run = live[player]
		if not run or not run.Lead then
			return
		end
		local now = os.clock()
		if now - run.PullAt < 0.12 then
			return
		end
		run.PullAt = now
		run.Pulls += 1
		Tell.to(run.Lead, "Pull", player.UserId)
	end)
	local wild = Stampede.at(workspace:GetServerTimeNow())
	task.spawn(function()
		while true do
			task.wait(1)
			local now = Stampede.at(workspace:GetServerTimeNow())
			if now ~= wild then
				wild = now
				for _, player in Players:GetPlayers() do
					if offers[player] and not live[player] then
						offer(player)
					end
				end
			end
		end
	end)
	local function meet(a: Player, b: Player)
		task.spawn(function()
			local ok, yes = pcall(function()
				return a:IsFriendsWithAsync(b.UserId)
			end)
			if ok and yes then
				a:SetAttribute("Friend" .. b.UserId, true)
				b:SetAttribute("Friend" .. a.UserId, true)
			end
		end)
	end
	Players.PlayerAdded:Connect(function(player)
		for _, other in Players:GetPlayers() do
			if other ~= player then
				meet(player, other)
			end
		end
	end)
	table.insert(Data.Leaving, function(player)
		local run = live[player]
		if run and not run.Lead then
			local span = math.max(run.Top - run.Start, 0)
			run.Coins = span / 200 * 6 * Worlds.List[Worlds.at(run.Top)].Coin
			for other, theirs in live do
				if theirs.Lead == player then
					theirs.Top = run.Top
					theirs.Coins = run.Coins
					finish(other)
				end
			end
		end
		finish(player, true)
		offers[player] = nil
		caught[player] = nil
		Track.gone(player)
		Badges.gone(player)
		Tell.others(player, "Stop", player.UserId)
	end)
end

return Runs
