--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Intro = require(Shared.Intro)
local Rules = require(Shared.Potions)
local Stampede = require(Shared.Stampede)
local Worlds = require(Shared.Worlds)
local Data = require(script.Parent.Data)
local Eggs = require(script.Parent.Eggs)
local Money = require(script.Parent.Money)
local News = require(script.Parent.News)
local Pens = require(script.Parent.Pens)
local Runs = require(script.Parent.Runs)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

local Potions = {}
local COOL = 0.8
local dice = Random.new()
type Bottle = { S: number, Mark: number, Rate: number, Left: number, Key: string, Run: Runs.Run? }
local bottles: { [Player]: Bottle } = setmetatable({}, { __mode = "k" }) :: any
local acted: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any

function Potions.add(profile: Data.Profile, key: string, count: number): boolean
	local after = Rules.count(profile, key) + count
	if not Rules.ByKey[key] or after < 0 or after > Rules.Most then
		return false
	end
	profile.Potions[key] = if after > 0 then after else nil
	return true
end

function Potions.send(player: Player)
	local profile = Data.get(player)
	if profile then
		Tell.to(player, "Patch", { Potions = profile.Potions })
	end
end

local function able(player: Player, key: any): Data.Profile?
	local profile = Data.get(player)
	local now = os.clock()
	if not profile or type(key) ~= "string" or not Rules.ByKey[key] or now - (acted[player] or -COOL) < COOL or not Intro.on(profile, "Potion") or not Eggs.free(player, profile) then
		return nil
	end
	acted[player] = now
	return profile
end

local function use(player: Player, key: any, id: any)
	local profile = able(player, key)
	if not profile or type(id) ~= "number" then
		return
	end
	local pet: Catch.Pet?
	for _, item in profile.Pets do
		if item.Id == id then
			pet = item
		end
	end
	local kind = Rules.ByKey[key]
	if not pet or Animals.hidden(pet.Name) or Rules.chance(kind, pet.Variant) <= 0 or not Potions.add(profile, key, -1) then
		return
	end
	local look = Rules.roll(kind, dice:NextNumber())
	local good = Rules.up(pet.Variant, look)
	if good then
		Money.settle(player)
		pet.Id = profile.NextId
		profile.NextId += 1
		pet.Variant = look
		pet.Odds = Catch.odds(pet.Name, look, pet.Size, Worlds.Index[Animals.ByName[pet.Name].World] or 1)
		profile.Luckiest = math.max(profile.Luckiest, pet.Odds)
	end
	Tell.to(player, "Potion", { Key = key, Look = look, Good = good, Id = pet.Id })
	Potions.send(player)
	if good then
		Runs.own(player, pet.Name, look)
		Pens.changed(player)
		Runs.stats(player)
		News.catch(player, pet, 6)
	end
	Track.event(player, "Potion", Rules.Place[key])
end

local function brew(player: Player, key: any)
	local profile = able(player, key)
	local better = if profile then Rules.next(key) else nil
	if not profile or not better or Rules.count(profile, key) < Rules.Need or not Potions.add(profile, better.Key, 1) then
		return
	end
	Potions.add(profile, key, -Rules.Need)
	Tell.to(player, "Brewed", better.Key)
	Potions.send(player)
	Track.event(player, "Brew", Rules.Place[better.Key])
end

local function lay(player: Player, bottle: Bottle, from: number)
	local rate = if Stampede.find(Workspace:GetServerTimeNow(), Stampede.Bath) then Rules.Flood else 1
	bottle.Mark, bottle.Rate = from, rate
	bottle.S = from + math.max(bottle.Left / rate, Rules.First)
	Tell.to(player, "Flask", bottle.S, bottle.Key)
end

local function fill(bottle: Bottle, left: number)
	bottle.Left, bottle.Key = left, Rules.find(dice:NextNumber()).Key
end

local function begin(player: Player)
	local run, profile = Runs.Live[player], Data.get(player)
	if not run or run.Lead or not profile or profile.Held or not Intro.on(profile, "Potion") then
		return
	end
	local bottle = bottles[player]
	if not bottle then
		local fresh: Bottle = { S = 0, Mark = 0, Rate = 1, Left = 0, Key = "", Run = nil }
		fill(fresh, Rules.Gap * dice:NextNumber())
		bottles[player] = fresh
		bottle = fresh
	end
	local mine = bottle :: Bottle
	mine.Run = run
	lay(player, mine, run.Start)
end

local function sip(player: Player, got: any)
	local run, bottle, profile = Runs.Live[player], bottles[player], Data.get(player)
	if not run or not bottle or bottle.Run ~= run or run.Over or not profile or type(got) ~= "boolean" or run.S < bottle.S - (if got then Rules.Near else 0) then
		return
	end
	local key = bottle.Key
	local late = run.S > bottle.S + Rules.Near
	fill(bottle, if got and not late then Rules.gap(dice:NextNumber()) else Rules.Miss)
	if got and not late and not profile.Held and Potions.add(profile, key, 1) then
		Potions.send(player)
		Tell.to(player, "Bottle", key)
		Track.event(player, "Bottle", Rules.Place[key])
	end
	lay(player, bottle, math.max(run.S, bottle.S))
end

local function done(player: Player, _: Data.Profile, run: Runs.Run)
	local bottle = bottles[player]
	if bottle and bottle.Run == run then
		bottle.Run = nil
		bottle.Left = math.max(bottle.Left - math.max(run.Top - bottle.Mark, 0) * bottle.Rate, 0)
	end
end

local function wall()
	local part = Instance.new("Part")
	part.Name = "LabWalk"
	part.Anchored, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(14, 16, 12)
	part.CFrame = Rules.Site * CFrame.new(0, 8, 0)
	part.Parent = Workspace
end

function Potions.start()
	wall()
	Tell.on("Potion", use)
	Tell.on("Brew", brew)
	Tell.on("Sip", sip)
	table.insert(Runs.Began, begin)
	table.insert(Runs.Ended, done)
end

return Potions
