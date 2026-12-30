--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Rules = require(Shared.Eggs)
local Intro = require(Shared.Intro)
local Data = require(script.Parent.Data)
local News = require(script.Parent.News)
local Pens = require(script.Parent.Pens)
local Runs = require(script.Parent.Runs)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

export type View = { Step: number, Key: string?, Ready: number, Play: number, Dream: number, First: boolean, Hatched: number }

local Eggs = {}
local COOL, EVERY = 0.8, 15
local dice = Random.new()
local since: { [Player]: number } = {}
local acted: { [Player]: number } = {}

local function now(): number
	return math.floor(Workspace:GetServerTimeNow())
end

local function settle(player: Player, profile: Data.Profile): Rules.State
	local egg = profile.Egg
	local clock, day = os.clock(), Runs.day()
	local item = Rules.now(egg)
	if egg.Day ~= day and item and egg.Play + 0.5 >= item.At then
		since[player] = clock
		return egg
	end
	if egg.Day ~= day then
		egg.Day, egg.Play, egg.Step = day, 0, 1
	end
	egg.Play += clock - (since[player] or clock)
	since[player] = clock
	return egg
end

function Eggs.view(player: Player): View?
	local profile = Data.get(player)
	if not profile then
		return nil
	end
	local egg = settle(player, profile)
	local item = Rules.now(egg)
	return {
		Step = egg.Step, Key = if item then item.Key else nil, Ready = Workspace:GetServerTimeNow() + (if item then item.At - egg.Play else 0), Play = egg.Play,
		Dream = egg.Dream, First = egg.First, Hatched = egg.Hatched,
	}
end

function Eggs.send(player: Player)
	local view = Eggs.view(player)
	if view then
		Tell.to(player, "Patch", { Egg = view })
	end
end

function Eggs.free(player: Player, profile: Data.Profile): boolean
	return Data.live(player) and profile.Held == nil and not Runs.Live[player]
end

function Eggs.give(player: Player, profile: Data.Profile, pet: Catch.Pet, key: string)
	profile.NextId += 1
	local new = Runs.own(player, pet.Name, pet.Variant)
	local how = Pens.add(player, pet)
	Tell.to(player, "Hatched", { Pet = pet, How = how, New = new, Pack = key })
	Pens.changed(player)
	Runs.stats(player)
	News.catch(player, pet, 8)
end

local function hatch(player: Player, dream: any)
	local profile = Data.get(player)
	local clock = os.clock()
	if not profile or not Intro.on(profile, "Nest") or clock - (acted[player] or -COOL) < COOL or not Eggs.free(player, profile) then
		return
	end
	acted[player] = clock
	local state = settle(player, profile)
	local egg: Rules.Egg?
	if dream == true then
		if state.Dream == 0 or now() < state.Dream then
			return
		end
		egg = Rules.Dream
		state.Dream = now() + Rules.Again
	else
		egg = Rules.now(state)
		if not egg or state.Play + 0.5 < egg.At then
			Eggs.send(player)
			return
		end
		if state.First then
			state.Step += 1
		else
			state.First = true
			state.Play = 0
			state.Dream = now() + Rules.Sleep
			Track.step(player, "FirstEgg")
		end
	end
	local item = egg :: Rules.Egg
	state.Hatched += 1
	local name, world = Rules.pick(dice, item, profile.Best)
	local pet = Catch.open(dice, profile.NextId, name, 1, world, item.Luck, false, item.Skin)
	Eggs.give(player, profile, pet, item.Key)
	Eggs.send(player)
	Track.event(player, item.Key)
end

function Eggs.start()
	Data.Ready:Connect(function(player: Player)
		since[player] = os.clock()
	end)
	table.insert(Data.Leaving, function(player: Player)
		local profile = Data.get(player)
		if profile then
			settle(player, profile)
		end
		since[player], acted[player] = nil, nil
	end)
	Tell.on("Hatch", hatch)
	task.spawn(function()
		while true do
			task.wait(EVERY)
			for _, player in Players:GetPlayers() do
				local profile = Data.get(player)
				if profile then
					local before = profile.Egg.Day
					settle(player, profile)
					if before ~= profile.Egg.Day then
						Eggs.send(player)
					end
				end
			end
		end
	end)
end

return Eggs
