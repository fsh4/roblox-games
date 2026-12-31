--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Config = require(Shared.Config)
local Grip = require(Shared.Grip)
local Intro = require(Shared.Intro)
local Mutate = require(Shared.Mutate)
local Sim = require(Shared.Sim)
local Worlds = require(Shared.Worlds)
local Data = require(script.Parent.Data)
local Runs = require(script.Parent.Runs)
local Tell = require(script.Parent.Tell)

local Naps = {}
local dice = Random.new()
local nap: Sim.Nap? = nil
local serial = 500000
local due = 0

local function skin(world: number): number
	local roll = dice:NextNumber() * (if Worlds.List[world].Own then 8 else 1)
	for step = #Config.Nap.Skin, 1, -1 do
		if roll < Config.Nap.Skin[step] * Mutate.rate(world, step + 1) then
			return Animals.Ladder[step + 1]
		end
	end
	return 1
end

local function animal(world: number): string
	local home = Worlds.List[world].Name
	local sum = 0
	local pool: { { Name: string, Weight: number } } = {}
	for _, info in Animals.List do
		local weight = if info.World == home and not info.Rare then Config.Nap.Share[info.Rarity] else 0
		if weight > 0 then
			sum += weight
			table.insert(pool, { Name = info.Name, Weight = weight })
		end
	end
	local at = dice:NextNumber() * sum
	for _, entry in pool do
		at -= entry.Weight
		if at < 0 then
			return entry.Name
		end
	end
	return pool[#pool].Name
end

local function zone(): number?
	local list: { number } = {}
	for _, player in Players:GetPlayers() do
		local profile = Data.get(player)
		if profile and Intro.on(profile, "Nap") then
			local top = Worlds.at(profile.Best)
			table.insert(list, if Runs.max(player) < Grip.need(Worlds.List[top].From) then top - 1 else top)
		end
	end
	if #list == 0 then
		return nil
	end
	local top = list[dice:NextInteger(1, #list)]
	return math.max(1, if dice:NextNumber() < Config.Nap.Lower then top - 1 else top)
end

local function give(run: Runs.Run, it: Sim.Nap)
	run.Extra[it.K] = { Name = it.Name, Variant = it.Variant, Nap = it.Id, S = it.S }
end

local function stop(by: string?)
	local it = nap
	if it then
		nap = nil
		due = os.clock() + dice:NextNumber(Config.Nap.Least, Config.Nap.Most)
		Tell.all("NapEnd", it.Id, by)
	end
end

function Naps.now(): boolean
	local world = zone()
	if not world then
		return false
	end
	stop(nil)
	serial += 1
	local it: Sim.Nap = {
		Id = serial, K = serial, World = world, Name = animal(world), Variant = skin(world), S = Worlds.List[world].From + dice:NextNumber(Config.Nap.Near, Config.Nap.Far), U = dice:NextNumber(-11, 11),
		Till = workspace:GetServerTimeNow() + Config.Nap.Last,
	}
	nap = it
	for _, run in Runs.Live do
		if not run.Lead and not (run.Luck.Shut and run.Luck.Shut.Nap) then
			give(run, it)
		end
	end
	Tell.all("Nap", it)
	return true
end

function Naps.start()
	due = os.clock() + Config.Nap.First
	Runs.Nap = function(player: Player, id: number): boolean
		if not nap or nap.Id ~= id then
			return false
		end
		stop(player.DisplayName)
		return true
	end
	table.insert(Runs.Began, function(player)
		local run, it = Runs.Live[player], nap
		if it and run and not run.Lead and not (run.Luck.Shut and run.Luck.Shut.Nap) then
			give(run, it)
		end
	end)
	Tell.on("Nap", function(player)
		if nap then
			Tell.to(player, "Nap", nap)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			local it = nap
			if it and workspace:GetServerTimeNow() > it.Till then
				stop(nil)
			elseif not it and os.clock() > due and not Naps.now() then
				due = os.clock() + 10
			end
		end
	end)
end

return Naps
