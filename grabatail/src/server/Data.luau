--!strict
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Config = require(Shared.Config)
local Eggs = require(Shared.Eggs)

local Catch = require(Shared.Catch)
local Quests = require(Shared.Quests)
local Week = require(Shared.Week)
local Stations = require(Shared.Stations)
local Worlds = require(Shared.Worlds)
local ProfileStore = require(script.Parent.ProfileStore) :: any
local Track = require(script.Parent.Track)

export type Held = { Id: string, With: number, Give: { Catch.Pet }, Take: { Catch.Pet }, GiveP: { [string]: number }?, TakeP: { [string]: number }? }
export type Profile = {
	Version: number,
	Long: boolean,
	Coins: number,
	Trained: number,
	Best: number,
	Tails: { [string]: number },
	Worn: { string },
	Gloves: { [string]: boolean },
	Glove: string,
	Runs: number,
	Open: boolean,
	Grabs: number,
	Gift: { Day: number, Streak: number },
	Set: { Music: boolean, Sound: boolean, Low: boolean?, Show: number?, Scenes: { [string]: number }? },
	Bought: { [string]: boolean },
	Seed: number,
	Chances: number,
	Spare: number,
	SpareAt: number,
	Friends: number,
	Joined: number,
	Pets: { Catch.Pet },
	NextId: number,
	Slots: number,
	Luckiest: number,
	Seen: number,
	Caught: number,
	Crates: number,
	Shiny: boolean,
	Bar: number,
	Boost: { [string]: number },
	Champ: number,
	Rebirths: number,
	Host: number,
	Thanked: boolean,
	Guests: { [string]: boolean },
	Invites: number,
	Quest: { Day: number, Rows: { Quests.Row } },
	Codes: { [string]: boolean },
	Rev: number,
	Egg: Eggs.State,
	Goal: number,
	Fused: number,
	Album: { [string]: number },
	Learn: { [string]: boolean },
	Calls: number,
	Ends: number,
	Race: { Points: number, Runs: number, Wins: number },
	Odd: { Catch.Pet },
	Potions: { [string]: number },
	Census: { [string]: number },
	Week: Week.Mark,
	Held: Held?,
}

local Data = {}
local LOCK, AUTO, WAIT = 1800, 120, 80
local VERSION = 7
local KNOWN = 3
type Marks = { number }
local FIRST: Marks = { 0, 2500, 7000, 13500, 22000, 33000 }
local SECOND: Marks = { 0, 3000, 8500, 16500, 27000, 40000 }
local THIRD: Marks = {}
for index, name in { "Meadow", "Savanna", "Jungle", "Snow", "Dino", "Moon" } do
	THIRD[index] = Worlds.List[Worlds.Index[name]].From
end

local function fresh(): Profile
	return {
		Version = VERSION,
		Long = true, Coins = 0, Trained = 0, Best = 0, Tails = {}, Worn = {}, Gloves = { Bare = true }, Glove = "Bare", Runs = 0, Open = false, Grabs = 0,
		Gift = { Day = 0, Streak = 0 }, Set = { Music = true, Sound = true, Show = 1 }, Bought = {}, Seed = math.random(1, 2 ^ 30), Chances = 0, Spare = Config.Spare.First, SpareAt = os.time(), Friends = 0, Joined = os.time(),
		Pets = {}, NextId = 1, Slots = Config.Pen.First, Luckiest = 0, Seen = os.time(), Caught = 0, Crates = 0, Shiny = false, Bar = 1,
		Boost = {}, Rebirths = 0, Host = 0, Thanked = false, Guests = {}, Invites = 0, Quest = { Day = 0, Rows = {} }, Codes = {}, Rev = 0,
		Egg = { Day = 0, Play = 0, Step = 1, Dream = 0, First = false, Hatched = 0 }, Goal = 0, Fused = 0, Album = {}, Learn = {}, Calls = 0, Ends = 0, Race = { Points = 0, Runs = 0, Wins = 0 }, Odd = {}, Potions = {}, Census = {}, Week = { Id = 0, Best = 0 }, Champ = 0,
	}
end

ProfileStore.SetConstant("AUTO_SAVE_PERIOD", AUTO)
local store = ProfileStore.New(Config.SaveKey, {})

type Slot = { Profile: Profile, Live: boolean, Box: any }
local slots: { [Player]: Slot } = {}
local going: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local ready = Instance.new("BindableEvent")
Data.Ready = ready.Event

local function moved(best: number, old: Marks, new: Marks): number
	for index = #old, 1, -1 do
		if best >= old[index] then
			local after = old[index + 1]
			local share = best - old[index]
			return math.floor(new[index] + (if after then share / (after - old[index]) * (new[index + 1] - new[index]) else share))
		end
	end
	return best
end

local function fill(profile: any): Profile
	local version = profile.Version or 1
	if version < 3 and profile.Slots then
		profile.Slots += 2
	end
	if not profile.Long and profile.Best then
		profile.Best = moved(profile.Best, FIRST, SECOND)
	end
	if version < 5 then
		profile.Best = moved(profile.Best or 0, SECOND, THIRD)
		profile.Bar = Stations.Old[profile.Bar or 1] or 1
	end
	if version < 6 and (profile.Rebirths or 0) > 0 then
		profile.Rebirths += 1
	end
	if version < 7 and (profile.Runs or 0) >= KNOWN then
		profile.Open = true
	end
	profile.Long = true
	profile.Version = VERSION
	for key, value in fresh() :: any do
		if profile[key] == nil then
			profile[key] = value
		end
	end
	return profile
end

local function known(pet: any): boolean
	return Animals.ByName[pet.Name] ~= nil and Animals.Variants[pet.Variant] ~= nil and Catch.Sizes[pet.Size] ~= nil
end

local function sort(profile: Profile): Profile
	local good, odd = {}, {}
	for _, list in { profile.Pets, profile.Odd } do
		for _, pet in list do
			table.insert(if known(pet) then good else odd, pet)
		end
	end
	if #odd > 0 or #profile.Odd > 0 then
		profile.Pets, profile.Odd = good, odd
	end
	return profile
end

local function single(profile: Profile)
	local seen: { [string]: boolean } = {}
	for index = #profile.Pets, 1, -1 do
		local tag = profile.Pets[index].Tag
		if tag then
			if seen[tag] then
				table.remove(profile.Pets, index)
			end
			seen[tag] = true
		end
	end
end

local function former(player: Player): (boolean, any)
	local key = "u" .. player.UserId
	for try = 1, 8 do
		local old: any
		local ok = pcall(function()
			DataStoreService:GetDataStore(Config.OldKey):UpdateAsync(key, function(value: any)
				old = value
				return nil
			end)
		end)
		if player.Parent == nil then
			return false, nil
		end
		if ok and not (try < 7 and old and old.Lock and os.time() - old.Lock.At < LOCK) then
			return true, if old then old.Profile else nil
		end
		task.wait(if ok then 2 else try)
	end
	return false, nil
end

local function leave(player: Player)
	if going[player] or not slots[player] then
		return
	end
	going[player] = true
	local slot = slots[player]
	slot.Profile.Seen = os.time()
	for _, fn in Data.Leaving do
		local ok, problem = pcall(fn, player)
		if not ok then
			warn(problem)
		end
	end
	slot.Profile.Seen = os.time()
end

local function open(player: Player)
	local key = "u" .. player.UserId
	local began, faults = os.clock(), 0
	local watch = ProfileStore.OnError:Connect(function(_, _, bad)
		if bad == key then
			faults += 1
		end
	end)
	local fine, box = pcall(function()
		return store:StartSessionAsync(key, {
			Cancel = function()
				return player.Parent ~= Players or os.clock() - began > WAIT or faults > 4
			end,
		})
	end)
	watch:Disconnect()
	if not fine then
		box = nil
	end
	if box and box.Data.Version == nil then
		local ok, old = former(player)
		if ok and box:IsActive() then
			for name, value in old or fresh() do
				box.Data[name] = value
			end
			fill(box.Data)
		else
			box:EndSession()
			box = nil
		end
	end
	if player.Parent ~= Players then
		if box then
			box:EndSession()
		end
		return
	end
	local slot: Slot
	if box and box:IsActive() then
		box:AddUserId(player.UserId)
		single(sort(fill(box.Data)))
		slot = { Profile = box.Data, Live = true, Box = box }
		box.OnLastSave:Connect(function()
			leave(player)
		end)
		box.OnSessionEnd:Connect(function()
			slot.Live = false
			if player.Parent == Players and not ProfileStore.IsClosing then
				player:Kick("Your save is open on another server. Please rejoin.")
			end
		end)
	else
		slot = { Profile = fill(fresh()), Live = false, Box = nil }
		player:SetAttribute("NoSave", true)
		if not RunService:IsStudio() then
			player:Kick("Your save did not load. Nothing is lost! Please join again.")
		end
	end
	slots[player] = slot
	ready:Fire(player, slot.Profile)
end

function Data.get(player: Player): Profile?
	local slot = slots[player]
	return if slot then slot.Profile else nil
end

function Data.wait(player: Player): Profile?
	while player.Parent and not slots[player] do
		task.wait(0.1)
	end
	return Data.get(player)
end

function Data.live(player: Player): boolean
	local slot = slots[player]
	return slot ~= nil and slot.Live and slot.Box:IsActive()
end

function Data.save(player: Player): boolean
	local slot = slots[player]
	if not slot or not Data.live(player) then
		return false
	end
	slot.Profile.Seen = os.time()
	slot.Profile.Rev += 1
	local goal = slot.Profile.Rev
	local function done(): boolean
		return (slot.Box.LastSavedData.Rev or 0) >= goal
	end
	for try = 1, 4 do
		if not slot.Box:IsActive() then
			break
		end
		local over = false
		local faults = ProfileStore.OnError:Connect(function(_, _, bad)
			over = over or bad == slot.Box.Key
		end)
		slot.Box:Save()
		local limit = os.clock() + 8
		while not done() and not over and os.clock() < limit do
			task.wait(0.05)
		end
		faults:Disconnect()
		if done() then
			return true
		end
		task.wait(try)
	end
	return done()
end

function Data.reset(player: Player): boolean
	local slot = slots[player]
	if not slot or not Data.live(player) or slot.Profile.Held then
		return false
	end
	local seed = fresh()
	seed.Rev, seed.Census = slot.Profile.Rev, table.clone(slot.Profile.Census)
	local box = slot.Profile :: any
	local function clean()
		local rev = box.Rev
		for name in table.clone(box) do
			box[name] = nil
		end
		for name, value in table.clone(seed) :: any do
			box[name] = value
		end
		box.Rev = rev
	end
	clean()
	local good = Data.save(player)
	local counted = seed.Census
	seed = fresh()
	seed.Census = counted
	clean()
	return good
end

Data.Leaving = {} :: { (Player) -> () }

local function close(player: Player)
	local slot = slots[player]
	if not slot then
		return
	end
	leave(player)
	if slot.Box then
		slot.Box:EndSession()
	end
	slots[player] = nil
end

function Data.start()
	local function add(player: Player)
		Track.step(player, "Joined")
		task.spawn(open, player)
	end
	Players.PlayerAdded:Connect(add)
	for _, player in Players:GetPlayers() do
		add(player)
	end
	Players.PlayerRemoving:Connect(close)
end

return Data
