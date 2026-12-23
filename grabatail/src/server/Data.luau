--!strict
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local Catch = require(Shared.Catch)
local Quests = require(Shared.Quests)
local Worlds = require(Shared.Worlds)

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
	Grabs: number,
	Gift: { Day: number, Streak: number },
	Set: { Music: boolean, Sound: boolean, Show: number? },
	Bought: { [string]: boolean },
	Seed: number,
	Chances: number,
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
	Rebirths: number,
	Host: number,
	Thanked: boolean,
	Guests: { [string]: boolean },
	Invites: number,
	Quest: { Day: number, Rows: { Quests.Row } },
	Codes: { [string]: boolean },
}

local Data = {}
local LOCK = 1800
local AUTO = 120
local VERSION = 4
local OLD = { 0, 2500, 7000, 13500, 22000, 33000 }

local function fresh(): Profile
	return {
		Version = VERSION,
		Long = true, Coins = 0, Trained = 0, Best = 0, Tails = {}, Worn = {}, Gloves = { Bare = true }, Glove = "Bare", Runs = 0, Grabs = 0,
		Gift = { Day = 0, Streak = 0 }, Set = { Music = true, Sound = true, Show = 1 }, Bought = {}, Seed = math.random(1, 2 ^ 30), Chances = 0, Friends = 0, Joined = os.time(),
		Pets = {}, NextId = 1, Slots = Config.Pen.First, Luckiest = 0, Seen = os.time(), Caught = 0, Crates = 0, Shiny = false, Bar = 1,
		Boost = {}, Rebirths = 0, Host = 0, Thanked = false, Guests = {}, Invites = 0, Quest = { Day = 0, Rows = {} }, Codes = {},
	}
end

local store: DataStore?
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.SaveKey)
	end)
	if ok then
		store = result
	end
end

type Slot = { Profile: Profile, Live: boolean, Saved: number, Ready: boolean }
local slots: { [Player]: Slot } = {}
local ready = Instance.new("BindableEvent")
Data.Ready = ready.Event

local function longer(best: number): number
	for index = #OLD, 1, -1 do
		local from, now = OLD[index], Worlds.List[index].From
		if best >= from then
			local after = OLD[index + 1]
			return math.floor(if after then now + (best - from) / (after - from) * (Worlds.List[index + 1].From - now) else now + best - from)
		end
	end
	return best
end

local function fill(profile: any): Profile
	if (profile.Version or 1) < 3 and profile.Slots then
		profile.Slots += 2
	end
	if not profile.Long and profile.Best then
		profile.Best = longer(profile.Best)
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

local function write(player: Player, release: boolean): boolean
	local slot = slots[player]
	if not slot or not slot.Live or not store then
		return false
	end
	local key = "u" .. player.UserId
	slot.Profile.Seen = os.time()
	for try = 1, 4 do
		local ok, result = pcall(function()
			return (store :: DataStore):UpdateAsync(key, function(old: any)
				if old and old.Lock and old.Lock.Job ~= game.JobId and os.time() - old.Lock.At < LOCK then
					return nil
				end
				return { Profile = slot.Profile, Lock = if release then nil else { Job = game.JobId, At = os.time() } }, { player.UserId }
			end)
		end)
		if ok then
			if result == nil then
				slot.Live = false
				player:Kick("Your save is open on another server. Please rejoin.")
			end
			slot.Saved = os.clock()
			return result ~= nil
		end
		task.wait(try * 1.5)
	end
	return false
end

local function open(player: Player)
	local key = "u" .. player.UserId
	local profile: Profile?
	local live = false
	if store then
		for try = 1, 7 do
			local busy = false
			local ok, result = pcall(function()
				return (store :: DataStore):UpdateAsync(key, function(old: any)
					if old and old.Lock and old.Lock.Job ~= game.JobId and os.time() - old.Lock.At < LOCK and try < 6 then
						busy = true
						return nil
					end
					return { Profile = if old and old.Profile then old.Profile else fresh(), Lock = { Job = game.JobId, At = os.time() } }, { player.UserId }
				end)
			end)
			if player.Parent == nil then
				return
			end
			if ok and result then
				profile = (result :: any).Profile
				live = true
				break
			end
			task.wait(if busy then 2 else try)
		end
	end
	local slot: Slot = { Profile = fill(profile or fresh()), Live = live, Saved = os.clock(), Ready = true }
	slots[player] = slot
	if not live then
		player:SetAttribute("NoSave", true)
	end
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

function Data.save(player: Player): boolean
	return write(player, false)
end

function Data.live(player: Player): boolean
	local slot = slots[player]
	return slot ~= nil and slot.Live
end

Data.Leaving = {} :: { (Player) -> () }

local function close(player: Player)
	for _, fn in Data.Leaving do
		fn(player)
	end
	write(player, true)
	slots[player] = nil
end

function Data.start()
	local function add(player: Player)
		task.spawn(open, player)
	end
	Players.PlayerAdded:Connect(add)
	for _, player in Players:GetPlayers() do
		add(player)
	end
	Players.PlayerRemoving:Connect(close)
	game:BindToClose(function()
		local left = 0
		for _, player in Players:GetPlayers() do
			left += 1
			task.spawn(function()
				close(player)
				left -= 1
			end)
		end
		local limit = os.clock() + 25
		while left > 0 and os.clock() < limit do
			task.wait(0.1)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(10)
			for player, slot in slots do
				if os.clock() - slot.Saved > AUTO then
					slot.Saved = os.clock()
					task.spawn(write, player, false)
				end
			end
		end
	end)
end

return Data
