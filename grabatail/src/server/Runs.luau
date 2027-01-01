--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Cart = require(Shared.Cart)
local Catch = require(Shared.Catch)
local Config = require(Shared.Config)
local Conga = require(Shared.Conga)
local Crew = require(Shared.Crew)
local Curio = require(Shared.Curio)
local Intro = require(Shared.Intro)
local Gloves = require(Shared.Gloves)
local Grip = require(Shared.Grip)
local Herd = require(Shared.Herd)
local Layout = require(Shared.Pens)
local Rebirth = require(Shared.Rebirth)
local Rift = require(Shared.Rift)
local Road = require(Shared.Road)
local Season = require(Shared.Season)
local Stampede = require(Shared.Stampede)
local Story = require(Shared.Story)
local Util = require(Shared.Util)
local Week = require(Shared.Week)
local Worlds = require(Shared.Worlds)
local Badges = require(script.Parent.Badges)
local Characters = require(script.Parent.Characters)
local Data = require(script.Parent.Data)
local Fair = require(script.Parent.Fair)
local Faults = require(script.Parent.Faults)
local Money = require(script.Parent.Money)
local News = require(script.Parent.News)
local Pens = require(script.Parent.Pens)
local Perks = require(script.Parent.Perks)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

export type Held = { K: number, Name: string, Variant: number, World: number, At: number, Till: number?, Sure: boolean?, Size: number?, Skin: number? }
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
	Fair: Fair.Track,
	Glove: string,
	Heard: boolean,
	Lead: Player?,
	Joined: number,
	Chance: boolean,
	Over: boolean,
	Pulls: number,
	PullAt: number,
	Pay: number,
	Held: Held,
	Log: { [number]: Held },
	Cart: { Cart.Cargo },
	Pack: { Cart.Cargo },
	Bare: boolean,
	Big: boolean,
	Perfects: number,
	Safe: boolean,
	First: boolean,
	Crew: number,
	Seat: number,
	Extra: { [number]: { Name: string, Variant: number, Nap: number?, S: number? } },
	Cubes: { [number]: boolean },
	Gate: number?,
	Lit: number,
	Rang: number,
	Line: number,
	LineK: number,
	Danced: boolean,
	Echo: number,
	Page: number,
	Read: number,
}

local LEFT = 14
local Runs = {}
local HOARD, REFILL = 4, 15
local IDLE, REST = 6, 75
local idle: { [Player]: { Left: number, At: number } } = {}
local rule = Config.Fair
local caught: { [Player]: { Left: number, At: number } } = {}
local FULL, EACH = 10, 7
local carried: { [Player]: { Left: number, At: number } } = {}
local dice = Random.new()
local showers: { [Player]: number } = {}
local live: { [Player]: Run } = {}
local offers: { [Player]: { any } } = {}
local older: { [Player]: { any } } = {}
Runs.Live = live
Runs.Offers = offers
Runs.Began = {} :: { (Player) -> () }
Runs.Ended = {} :: { (Player, Data.Profile, Run) -> () }
Runs.Nap = function(_: Player, _: number): boolean
	return false
end
Runs.Road = math.random(1, 1000000)
local road = Road.new(Runs.Road)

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
	local now = workspace:GetServerTimeNow()
	local mask = if Intro.on(profile, "Storm") then Stampede.mask(now) else 0
	local luck: Herd.Luck = { Boost = (if player:GetAttribute("Luck") then 2 else 1) * Perks.luck(player), Gold = Runs.gold(), First = profile.Runs == 0, Shut = Intro.shut(profile), Ease = Intro.ease(profile), Stampede = mask > 0, Wild = if mask > 0 then mask else nil, Treat = if profile.Runs == 3 then 6 else nil, Guest = Season.now(os.time()) }
	local shower = if mask > 0 then Stampede.find(now, Stampede.Meteor) else nil
	if shower and (showers[player] or 0) < shower.Id then
		luck.Meteor = math.random(16, 30)
	end
	for index, world in Worlds.List do
		local seed = math.random(1, 2 ^ 26)
		local name, variant = Herd.pick(seed, 0, index, luck)
		if profile.Runs == 0 and index == 1 then
			name, variant = "Pig", 1
		end
		list[index] = { Seed = seed, World = index, Start = if index == 1 then -34 else world.From + 12, Name = name, Variant = variant, Luck = luck }
	end
	older[player] = offers[player]
	offers[player] = list
	Tell.to(player, "Offer", list)
end

function Runs.max(player: Player): number
	local profile = Data.get(player)
	if not profile then
		return Config.Grip.Base
	end
	return Grip.max(profile.Trained, profile.Tails, player:GetAttribute("Grip") == true, Intro.worn(profile))
end

function Runs.wear(player: Player, profile: Data.Profile)
	player:SetAttribute("Worn", table.concat(Intro.worn(profile), ","))
end

local function multiplier(player: Player, profile: Data.Profile): number
	return Gloves.ByName[profile.Glove].Coins * (if player:GetAttribute("Coins") then 2 else 1) * Perks.coins(player)
end

local function begin(player: Player, world: number, lead: Player?): Run?
	if player:GetAttribute("PetThrow") or player:GetAttribute("JarThrow") or player:GetAttribute("Tugging") or player:GetAttribute("Racing") then
		return nil
	end
	local profile = Data.get(player)
	local mine = offers[player]
	if not profile or not mine then
		return nil
	end
	local o = mine[world]
	local held: Held = { K = 0, Name = o.Name, Variant = o.Variant, World = world, At = os.clock() }
	player:SetAttribute("Training", nil)
	local run: Run = {
		Seed = o.Seed, World = world, Start = o.Start, Luck = o.Luck, At = os.clock(), S = o.Start, Top = o.Start, Coins = 0, Grabs = 0, Hitch = 0, New = {}, Seen = {}, Fair = Fair.new(o.Start, Runs.max(player), if lead then nil else Rebirth.gate(o.Start, profile.Rebirths, profile.Best)), Glove = profile.Glove, Heard = false,
		Lead = lead, Joined = 0, Chance = false, Over = false, Pulls = 0, PullAt = 0, Pay = multiplier(player, profile),
		Held = held, Log = { [0] = held }, Cart = {}, Pack = {}, Bare = true, Perfects = 0, Safe = false, First = profile.Runs == 0, Big = player:GetAttribute("Trailer") == true, Crew = 0, Seat = 1, Extra = {}, Cubes = {},
		Gate = if lead then nil else Rebirth.gate(o.Start, profile.Rebirths, profile.Best), Lit = 0, Rang = 0, Echo = 700000, Page = Story.passed(o.Start), Read = 0, Line = 0, LineK = -1, Danced = false,
	}
	live[player] = run
	for _, fn in Runs.Began do
		fn(player)
	end
	Characters.hold(player, true)
	player:SetAttribute("Running", true)
	return run
end
Runs.begin = begin

function Runs.own(player: Player, name: string, variant: number): boolean
	local profile = Data.get(player)
	if not profile or Grip.owns(profile.Tails, name, variant) then
		return false
	end
	profile.Tails[name] = bit32.bor(profile.Tails[name] or 0, bit32.lshift(1, variant - 1))
	Badges.give(player, "Tail")
	local _, species = Grip.count(profile.Tails)
	if #profile.Worn < Grip.slots(species) then
		table.insert(profile.Worn, name .. ":" .. variant)
		Runs.wear(player, profile)
	end
	Tell.to(player, "Patch", { Tails = profile.Tails, Worn = profile.Worn, Max = Runs.max(player) })
	return true
end

local function learn(player: Player, profile: Data.Profile, run: Run, name: string, variant: number)
	profile.Grabs += 1
	if Runs.own(player, name, variant) then
		table.insert(run.New, { name, variant })
	end
end

local function limit(run: Run): number
	return Fair.limit(run.Fair)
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

function Runs.count(player: Player, metres: number, perfects: number, wild: boolean, fell: boolean, glove: string?): Catch.Count
	local profile = Data.get(player)
	return {
		Metres = metres, Perfects = perfects, Glove = if profile then Gloves.ByName[glove or profile.Glove].Luck else 0, Friends = friends(player),
		Pass = player:GetAttribute("Luck") == true, Stampede = wild, Fell = fell, Times = Perks.luck(player),
	}
end

local function load(run: Run, list: any, now: number)
	run.Held.Till = now
	local most = Cart.room(run.Big)
	local cart: { Cart.Cargo } = {}
	local used: { [number]: boolean } = {}
	local sure = 0
	local function put(k: number, log: any)
		used[k] = true
		table.insert(cart, Cart.cargo(k, log.Name, log.Variant, log.World, log.Size))
	end
	for k, log in run.Log do
		if log.Sure then
			put(k, log)
			cart[#cart].Sure = true
			sure += 1
		end
	end
	if type(list) == "table" then
		for index = 1, math.min(#list, 12) do
			local k = list[index]
			local log = if type(k) == "number" then run.Log[k] else nil
			if log and not used[k] and #cart < most and ((log.Till or now) - log.At >= Cart.hold(log.Name, log.Skin or log.Variant) * 0.8 - 0.4 or (run.Safe and log == run.Held)) then
				put(k, log)
			end
		end
	else
		for k, log in run.Log do
			if not used[k] and (log.Till or now) - log.At >= Cart.hold(log.Name, log.Skin or log.Variant) then
				put(k, log)
			end
		end
	end
	run.Bare = #cart == 0
	if run.Bare then
		local best = run.Held
		if now - best.At < rule.Hold then
			for _, log in run.Log do
				local long, top = (log.Till or now) - log.At, (best.Till or now) - best.At
				if long > top or (long == top and log.K < best.K) then
					best = log
				end
			end
		end
		put(best.K, best)
	end
	table.sort(cart, function(a: Cart.Cargo, b: Cart.Cargo)
		if (a.Sure == true) ~= (b.Sure == true) then
			return a.Sure == true
		end
		return if a.Worth == b.Worth then a.K < b.K else a.Worth > b.Worth
	end)
	local room = math.max(if run.Safe then most else 1, sure)
	run.Cart, run.Pack = {}, {}
	for index = 1, math.min(#cart, math.max(most, sure)) do
		table.insert(if index <= room then run.Cart else run.Pack, cart[index])
	end
end

local function catch(player: Player, profile: Data.Profile, run: Run): { any }?
	local now = os.clock()
	local purse = caught[player] or { Left = HOARD, At = now }
	purse.Left = math.min(HOARD, purse.Left + (now - purse.At) / REFILL)
	purse.At = now
	caught[player] = purse
	if #run.Cart == 0 then
		load(run, nil, now)
	end
	if run.Bare and now - run.At < rule.Crate then
		run.Cart, run.Pack = {}, {}
		return nil
	end
	if run.Grabs == 0 then
		local rest = idle[player] or { Left = IDLE, At = now }
		rest.Left = math.min(IDLE, rest.Left + (now - rest.At) / REST)
		rest.At = now
		idle[player] = rest
		if rest.Left < 1 then
			run.Cart, run.Pack = {}, {}
			Tell.to(player, "Toast", "Leap to one more tail for a crate!")
			return nil
		end
		rest.Left -= 1
	end
	if purse.Left >= 1 then
		purse.Left -= 1
	elseif run.Bare then
		run.Cart, run.Pack = {}, {}
		Tell.to(player, "Toast", "Ride a bit longer for a crate!")
		return nil
	else
		table.move(run.Cart, 1, #run.Cart, #run.Pack + 1, run.Pack)
		run.Cart = {}
	end
	local hands = carried[player] or { Left = FULL, At = now }
	hands.Left = math.min(FULL, hands.Left + (now - hands.At) / EACH)
	hands.At = now
	carried[player] = hands
	for _, list in { run.Pack, run.Cart } do
		while #list > 0 and hands.Left < #run.Pack + #run.Cart do
			table.remove(list)
		end
	end
	hands.Left -= #run.Pack + #run.Cart
	if #run.Pack + #run.Cart == 0 then
		Tell.to(player, "Toast", "Ride a bit longer for a crate!")
		return nil
	end
	local rows: { any } = {}
	for _, cargo in run.Pack do
		local pet: Catch.Pet = { Id = profile.NextId, Name = cargo.Name, Variant = cargo.Variant, Size = cargo.Size, Odds = Catch.odds(cargo.Name, cargo.Variant, cargo.Size, cargo.World) }
		profile.NextId += 1
		table.insert(rows, { Pet = pet, Luck = 1, How = Pens.add(player, pet), Income = Catch.income(pet) })
	end
	local base = Runs.count(player, math.max(run.Top - run.Start, 0), math.min(run.Perfects, run.Grabs), run.Luck.Stampede == true, not run.Safe, run.Glove)
	table.sort(run.Cart, function(a: Cart.Cargo, b: Cart.Cargo)
		return a.Worth < b.Worth
	end)
	for index, cargo in run.Cart do
		profile.Crates += 1
		local count = table.clone(base)
		count.Tenth = profile.Crates % Config.Cart.Tenth == 0
		local luck = Catch.luck(count)
		local least = if index == #run.Cart and (run.First or (not profile.Shiny and profile.Runs >= 3)) or count.Tenth then 2 else 1
		local pet = Catch.open(dice, profile.NextId, cargo.Name, cargo.Variant, cargo.World, luck, run.First, least, Stampede.giant(run.Luck.Wild), run.Luck.Wild, cargo.Size)
		profile.NextId += 1
		if pet.Variant > 1 and not run.First then
			profile.Shiny = true
		end
		local how = Pens.add(player, pet)
		if pet.Variant ~= cargo.Variant then
			learn(player, profile, run, pet.Name, pet.Variant)
			profile.Grabs -= 1
		end
		Track.event(player, "Catch", Animals.ByName[pet.Name].Rarity)
		table.insert(rows, { Pet = pet, Luck = luck, Count = count, How = how, Income = Catch.income(pet) })
	end
	table.sort(rows, function(a: any, b: any)
		return a.Pet.Odds < b.Pet.Odds
	end)
	News.catch(player, rows[#rows].Pet, 3 + #rows * 2)
	return rows
end

local function close(player: Player, profile: Data.Profile, run: Run, quiet: boolean?)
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
	trained *= share * Perks.train(player)
	local coins = math.floor(run.Coins * run.Pay * share * Crew.bonus(run.Crew) + 0.5)
	if not run.Lead then
		coins += math.floor(Money.rate(player) * Config.Ride.Share * (if Stampede.coins(run.Luck.Wild) then Config.Ride.Gold else 1) * math.max(math.min(os.clock() - run.At, (top - from) / Config.Ride.Pace), 0))
	end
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
	local now = os.time()
	if not run.Lead and top > Week.best(profile.Week, now) then
		profile.Week = { Id = Week.at(now), Best = math.floor(top) }
	end
	if run.Lead and top - from >= 100 then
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
	if profile.Best >= Worlds.List[Worlds.Index.Savanna].From then
		Track.step(player, "Savanna")
	end
	if profile.Best >= Worlds.List[2].From then
		Badges.reached(player, profile.Best)
	end
	local prize = if run.Lead then nil else catch(player, profile, run)
	for _, fn in Runs.Ended do
		fn(player, profile, run)
	end
	Runs.stats(player)
	if quiet then
		return
	end
	Pens.changed(player)
	Tell.others(player, "Stop", player.UserId)
	Tell.to(player, "Result", {
		Top = math.floor(top), Best = profile.Best, Before = bestBefore, Record = record, Coins = coins, New = run.New, Grip = Runs.max(player), Was = before, World = run.World, Seed = if run.Lead then nil else run.Seed, Safe = run.Safe, Catch = if prize then prize[#prize] else nil, List = prize, Crates = profile.Crates,
		Profile = { Coins = profile.Coins, Trained = profile.Trained, Best = profile.Best, Week = profile.Week, Tails = profile.Tails, Runs = profile.Runs, Crates = profile.Crates, Max = Runs.max(player) },
	})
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
	local ok, why = pcall(close, player, profile, run, quiet)
	if not ok then
		warn("[Runs] " .. tostring(why))
		Faults.add("Server finish: " .. string.sub(tostring(why), 1, 200))
		if not quiet then
			local top = math.floor(math.max(run.Top, 0))
			Tell.to(player, "Result", { Top = top, Best = profile.Best, Before = profile.Best, Record = false, Coins = 0, New = {}, Grip = Runs.max(player), Was = Runs.max(player), World = run.World, Seed = if run.Lead then nil else run.Seed, Safe = run.Safe, Crates = profile.Crates, Profile = {} })
		end
	end
	if quiet then
		return
	end
	offers[player] = nil
	offer(player)
	for other, theirs in table.clone(live) do
		if theirs.Lead == player then
			finish(other)
		end
	end
end

function Runs.drop(player: Player): boolean
	local profile = Data.get(player)
	if not profile or profile.Held or not Data.live(player) then
		return false
	end
	player:SetAttribute("Wiped", true)
	for other, theirs in table.clone(live) do
		if theirs.Lead == player then
			finish(other)
		end
	end
	live[player] = nil
	player:SetAttribute("Running", nil)
	return true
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
		Tell.to(player, "Revive")
		return true
	end
	return false
end

function Runs.offer(player: Player)
	offer(player)
end

function Runs.show(player: Player)
	local list = offers[player]
	if list then
		Tell.to(player, "Offer", list)
	elseif not live[player] then
		offer(player)
	end
end

local function fortune(player: Player, run: Run, name: string): number
	local metres = math.max(math.min(run.Top, limit(run)) - run.Start, 0)
	return Curio.luck(Catch.luck(Runs.count(player, metres, math.min(run.Perfects, run.Grabs), run.Luck.Stampede == true, false, run.Glove)), name)
end

local function dance(player: Player, profile: Data.Profile, run: Run, world: number)
	run.Danced = true
	local log = run.Held
	local value = Curio.roll(dice, "Skin", world, fortune(player, run, log.Name))
	local size, variant = Curio.apply("Skin", value, log.Size or 1, log.Variant)
	log.Skin = log.Skin or log.Variant
	log.Variant, log.Sure = variant, true
	if Runs.own(player, log.Name, variant) then
		table.insert(run.New, { log.Name, variant })
	end
	Track.event(player, "Conga", variant)
	Tell.to(player, "Conga", log.K, size, variant)
end

function Runs.start()
	local function ring(player: Player, profile: Data.Profile, run: Run, at: number, now: number)
		run.Lit += 1
		if run.Lit < Rift.Need or now - run.Rang < Rift.Rest then
			return
		end
		run.Lit, run.Rang = 0, now
		run.Echo += 1
		profile.Calls += 1
		local name, variant = Rift.call(dice, workspace:GetServerTimeNow(), at, profile.Calls, run.Luck.Boost)
		if name == Rift.Pet then
			profile.Calls = 0
		end
		run.Extra[run.Echo] = { Name = name, Variant = variant }
		Track.event(player, "Call", Animals.ByName[name].Rarity)
		Tell.to(player, "Call", run.Echo, name, variant)
	end
	Tell.on("Start", function(player, world: any, seed: any)
		local profile = Data.get(player)
		if live[player] or not profile or Layout.stored(profile.Pets) >= Layout.hold(profile.Slots) + Config.Pen.Slack or type(world) ~= "number" or not Worlds.List[world] or (world > 1 and profile.Best < Worlds.List[world].From) or Rebirth.lock(world, profile.Rebirths, profile.Best) or Runs.max(player) < Grip.gate(world) then
			return
		end
		local past = older[player]
		if past and past[world].Seed == seed then
			offers[player] = past
		end
		local run = begin(player, world, nil)
		if run then
			local o = offers[player][world]
			learn(player, profile, run, o.Name, o.Variant)
			Track.step(player, "Grabbed")
			Tell.others(player, "Go", player.UserId, o.Name, o.Variant, o.Start)
		end
	end)
	Tell.on("Page", function(player, page: any, side: any)
		local run = live[player]
		local profile = Data.get(player)
		if not run or not profile or run.Lead or run.Over or type(page) ~= "number" or page % 1 ~= 0 or page <= run.Page or (side ~= Story.Gold and side ~= Story.Star) then
			return
		end
		local place = Story.place(page)
		if place < Story.From or place > limit(run) + Config.Fair.Over then
			return
		end
		run.Page = page
		run.Read += 1
		run.Echo += 1
		local name, variant, last = Story.call(dice, side, run.Read, profile.Ends, run.Luck.Boost)
		if last then
			profile.Ends = if name == Story.Pet then 0 else profile.Ends + 1
		end
		run.Extra[run.Echo] = { Name = name, Variant = variant }
		Track.event(player, "Page", side)
		Tell.to(player, "Call", run.Echo, name, variant)
	end)
	Tell.on("Grab", function(player, k: any, s: any, how: any, home: any, perfect: any)
		local run = live[player]
		local profile = Data.get(player)
		if not run or not profile or run.Lead or run.Over or type(k) ~= "number" or k ~= k or k % 1 ~= 0 or k < 1 or run.Seen[k] then
			return
		end
		local extra = run.Extra[k]
		if not extra and k > 4000 or not Fair.grab(run.Fair, k, s, how, if extra then extra.S or -math.huge else nil) then
			return
		end
		local at = Util.clean(s, run.Start, limit(run))
		local now = os.clock()
		if not at then
			return
		end
		run.Seen[k] = true
		run.S = math.max(run.S, at)
		run.Top = math.max(run.Top, at)
		run.Grabs += 1
		local world = Worlds.at(at)
		if (home == world - 1 and Worlds.at(at - 3000) == home) or (home == world + 1 and Worlds.at(at + 400) == home) then
			world = home
		end
		local name, variant
		local sure
		if extra and extra.Nap then
			sure = if Runs.Nap(player, extra.Nap) then true else nil
			name, variant = extra.Name, if sure then extra.Variant else 1
			world = Worlds.Index[Animals.ByName[name].World] or world
		elseif extra then
			name, variant = extra.Name, extra.Variant
			if k > 700000 then
				world = Worlds.Index[Animals.ByName[name].World] or world
			end
		else
			name, variant = Herd.pick(run.Seed, k, world, run.Luck)
		end
		run.Held.Till = now
		run.Held = { K = k, Name = name, Variant = variant, World = world, At = now, Sure = sure }
		if run.Luck.Meteor == k then
			showers[player] = workspace:GetServerTimeNow()
		end
		run.Log[k] = run.Held
		if how == "Land" and perfect == true then
			run.Perfects += 1
			if Worlds.List[world].Own and Rift.inside(at) then
				ring(player, profile, run, at, now)
			end
		end
		if how == "Land" then
			Track.step(player, "Leaped")
			Track.step(player, "Landed")
		end
		learn(player, profile, run, name, variant)
		if Stampede.conga(run.Luck.Wild) and not Worlds.List[world].Own then
			run.Line, run.LineK = Conga.count(run.Line, run.LineK, k, how)
			if run.Line >= Conga.Need and not run.Danced then
				dance(player, profile, run, world)
			end
		end
	end)
	Tell.on("Cube", function(player, key: any, k: any)
		local run = live[player]
		local profile = Data.get(player)
		if not run or not profile or run.Lead or run.Over or type(key) ~= "number" or key % 1 ~= 0 or key < 0 or run.Cubes[key] or (run.Luck.Shut and run.Luck.Shut.Cube) or type(k) ~= "number" then
			return
		end
		local log, now = run.Log[k], os.clock()
		if not log or (log ~= run.Held and now - (log.Till or 0) > 2) then
			return
		end
		local index = key // 100
		if index * Road.Length > run.S + Curio.Reach or (index + 1) * Road.Length < run.S - Curio.Reach then
			return
		end
		for _, item in road:items(index) do
			if item.Key == key and item.Kind == "Cube" and item.S > run.Start and item.S < limit(run) and math.abs(item.S - run.S) < Curio.Reach then
				run.Cubes[key] = true
				local kind = if item.Name == "CubeSize" then "Size" else "Skin"
				local value = Curio.roll(dice, kind, Worlds.at(item.S), fortune(player, run, log.Name))
				local was, skin = log.Size or 1, log.Variant
				local size, variant = Curio.apply(kind, value, was, skin)
				log.Skin = log.Skin or skin
				log.Size, log.Variant = size, variant
				if variant ~= skin and Runs.own(player, log.Name, variant) then
					table.insert(run.New, { log.Name, variant })
				end
				Track.event(player, "Cube", if kind == "Size" then value else value + 10)
				Tell.to(player, "Cube", key, k, kind, value, size, variant, size == was and variant == skin)
				return
			end
		end
	end)
	Tell.onState(function(player, data)
		local run = live[player]
		if not run or run.Lead then
			return
		end
		local clean = if type(data) == "table" then Fair.packet(data) else nil
		local s = if clean then Fair.move(run.Fair, data[1]) else nil
		if not clean or not s then
			return
		end
		run.Heard = true
		clean[1] = s
		clean[7] = math.clamp(data[7], s - 200, s + 400)
		run.S = s
		run.Top = math.max(run.Top, s)
		run.Hitch = clean[12]
		for _, other in Players:GetPlayers() do
			if other ~= player then
				Tell.state(other, player, clean)
			end
		end
	end)
	Tell.on("Step", function(player, name: any)
		if name == "Leaped" and live[player] then
			Track.step(player, "Leaped")
		end
	end)
	Tell.on("Over", function(player)
		local run = live[player]
		if run then
			run.Over = true
		end
	end)
	Tell.on("End", function(player, top: any, coins: any, how: any, cart: any)
		local run = live[player]
		if not run then
			return
		end
		if not run.Lead then
			local t = Util.clean(top, run.Start, limit(run)) or run.Top
			run.Top = math.max(run.Start, math.min(t, run.Top + (if run.Heard then rule.Lost else rule.Blind)))
			local span = math.max(run.Top - run.Start, 0)
			local world = Worlds.List[Worlds.at(run.Top)]
			local most = (span / 200 * 40 + run.Grabs * 60 + 40) * 2 * world.Coin
			run.Coins = if os.clock() - run.At < rule.Crate then 0 else Util.clean(coins, 0, most) or 0
			run.Safe = how == "Home" and not run.Over and span >= Config.Home.Metres - 30
			load(run, cart, os.clock())
			for other, theirs in live do
				if theirs.Lead == player then
					theirs.Top = run.Top
					theirs.Crew = run.Crew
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
	Tell.on("Reset", function(player)
		if not live[player] then
			Characters.reset(player)
		end
	end)
	local wild = Stampede.mask(workspace:GetServerTimeNow())
	task.spawn(function()
		while true do
			task.wait(1)
			local now = Stampede.mask(workspace:GetServerTimeNow())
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
	table.insert(Perks.Changed, function(player)
		if offers[player] and not live[player] then
			offer(player)
		end
	end)
	table.insert(Data.Leaving, function(player)
		local run = live[player]
		if run and not run.Lead then
			local span = math.max(run.Top - run.Start, 0)
			run.Coins = span / 200 * LEFT * Worlds.List[Worlds.at(run.Top)].Coin
			for other, theirs in live do
				if theirs.Lead == player then
					theirs.Top = run.Top
					theirs.Coins = run.Coins
					finish(other)
				end
			end
		end
		finish(player, true)
		offers[player], older[player] = nil, nil
		caught[player], carried[player], idle[player] = nil, nil, nil
		showers[player] = nil
		Track.gone(player)
		Badges.gone(player)
		Tell.others(player, "Stop", player.UserId)
	end)
end

return Runs
