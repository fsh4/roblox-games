--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local EggRules = require(Shared.Eggs)
local Intro = require(Shared.Intro)
local Race = require(Shared.Race)
local Stampede = require(Shared.Stampede)
local Data = require(script.Parent.Data)
local Eggs = require(script.Parent.Eggs)
local Perks = require(script.Parent.Perks)
local Tell = require(script.Parent.Tell)

type Item = { Player: Player, Entry: { Name: string, Variant: number, At: number } }
type Rider = { Player: Player?, Name: string, Variant: number, Seat: number, Trait: number, Racer: Race.Racer, Turns: { Race.Turn }, Root: BasePart?, Moved: number, Fixed: number }
type Event = { Id: string, Seed: number, Go: number, Open: boolean, Entries: { [Player]: { Name: string, Variant: number, At: number } }, Riders: { Rider }, Course: Race.Course }

local PetRace = {}
local BUSY = { "PetThrow", "JarThrow", "Running", "Training", "Tugging", "Racing" }
local KEYS = { "RaceId", "RaceGo" }
local ROOM = 6
local active: Event?
local done: { [string]: boolean } = {}
local dice = Random.new()

local function now(): number
	return workspace:GetServerTimeNow()
end

local function stepOf(event: Event): number
	return math.floor((now() - event.Go) / Race.Step)
end

local function rider(event: Event, player: Player): Rider?
	for _, item in event.Riders do
		if item.Player == player then
			return item
		end
	end
	return nil
end

local function free(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or humanoid.Sit or root.Anchored then
		return nil
	end
	for _, key in BUSY do
		if player:GetAttribute(key) then
			return nil
		end
	end
	return root
end

local function loose(player: Player, root: BasePart?)
	player:SetAttribute("Racing", nil)
	if root and root.Parent and not player:GetAttribute("Running") then
		root.Anchored = false
	end
end

local function tell(event: Event, ...: any)
	for _, item in event.Riders do
		if item.Player and item.Player.Parent == Players then
			Tell.to(item.Player, ...)
		end
	end
end

local function count(event: Event)
	local many = 0
	for player in event.Entries do
		many += if player.Parent == Players then 1 else 0
	end
	workspace:SetAttribute("RaceMany", many)
end

local function enter(player: Player, id: any, pet: any)
	local event = active
	local profile = Data.get(player)
	if not event or not event.Open or id ~= event.Id or not profile or not Data.live(player) or not Intro.on(profile, "Shop") or type(pet) ~= "number" then
		return
	end
	local name, variant = Race.Loaner, 1
	if pet ~= 0 then
		local found: Catch.Pet?
		for _, item in profile.Pets do
			if item.Id == pet and not Animals.hidden(item.Name) then
				found = item
				break
			end
		end
		if not found then
			return
		end
		name, variant = found.Name, found.Variant
	end
	local old = event.Entries[player]
	if not old then
		local many = 0
		for _ in event.Entries do
			many += 1
		end
		if many >= Race.Seats then
			Tell.to(player, "Toast", "This race is full!", true)
			return
		end
	end
	event.Entries[player] = { Name = name, Variant = variant, At = if old then old.At else os.clock() }
	player:SetAttribute("RaceIn", event.Id)
	count(event)
end

local function out(player: Player)
	local event = active
	player:SetAttribute("RaceIn", nil)
	if not event then
		return
	end
	if event.Open then
		event.Entries[player] = nil
		count(event)
		return
	end
	local mine = rider(event, player)
	if mine then
		mine.Player = nil
		loose(player, mine.Root)
		tell(event, "RaceGone", event.Id, mine.Seat)
	end
end

local function turn(player: Player, id: any, code: any, step: any)
	local event = active
	local mine = if event then rider(event, player) else nil
	if not event or event.Open or id ~= event.Id or not mine or mine.Racer.Done then
		return
	end
	local at = stepOf(event)
	if at < 0 or #mine.Turns >= Race.Most then
		return
	end
	local fixed = Race.accept(mine.Turns, code, step, at, mine.Racer.Step + 1)
	if fixed then
		table.insert(mine.Turns, fixed)
		mine.Moved += 1
		tell(event, "RaceTurn", event.Id, mine.Seat, #mine.Turns, fixed.Code, fixed.Step)
	elseif os.clock() - mine.Fixed > 1 then
		mine.Fixed = os.clock()
		Tell.to(player, "RaceFix", event.Id, mine.Seat, mine.Turns)
	end
end

local function grid(event: Event): boolean
	event.Open = false
	local list: { Item } = {}
	for player, entry in event.Entries do
		local item: Item = { Player = player, Entry = entry }
		table.insert(list, item)
	end
	table.sort(list, function(a: Item, b: Item)
		return a.Entry.At < b.Entry.At
	end)
	local seat = 0
	local function add(player: Player?, name: string, variant: number, root: BasePart?)
		seat += 1
		local trait = Race.trait(name)
		event.Riders[seat] = { Player = player, Name = name, Variant = variant, Seat = seat, Trait = trait, Racer = Race.start(seat, trait), Turns = {}, Root = root, Moved = 0, Fixed = 0 }
	end
	for _, item in list do
		local player = item.Player
		player:SetAttribute("RaceIn", nil)
		local root = if player.Parent == Players and Data.live(player) then free(player) else nil
		if root then
			root.Anchored = true
			add(player, item.Entry.Name, item.Entry.Variant, root)
			player:SetAttribute("Racing", seat)
		elseif player.Parent == Players then
			Tell.to(player, "Toast", "You were busy, the race left without you", true)
		end
	end
	if seat == 0 then
		return false
	end
	local rng = Random.new(event.Seed + 3)
	rng:NextNumber()
	while seat < Race.Fill do
		add(nil, Race.Wild[rng:NextInteger(1, #Race.Wild)], 1, nil)
		local bot = event.Riders[seat]
		bot.Turns = Race.bot(event.Seed, seat, event.Course, bot.Trait, Race.skill(event.Seed, seat))
	end
	local rows: { Race.Row } = {}
	for index, item in event.Riders do
		rows[index] = { Id = if item.Player then item.Player.UserId else 0, Name = item.Name, Variant = item.Variant, Seat = item.Seat, Trait = item.Trait }
	end
	event.Go = now() + Race.Ready
	workspace:SetAttribute("RaceGo", event.Go)
	tell(event, "RaceGrid", event.Id, event.Seed, event.Go, rows)
	return true
end

local function tidy(event: Event): number
	local left = 0
	for _, item in event.Riders do
		local player = item.Player
		if player then
			if player.Parent ~= Players or not item.Root or item.Root.Parent == nil or item.Root.Parent ~= player.Character then
				out(player)
			else
				left += 1
			end
		end
	end
	return left
end

local function egg(player: Player, row: EggRules.Egg)
	task.spawn(function()
		for _ = 1, 60 do
			local profile = Data.get(player)
			if player.Parent ~= Players or not profile then
				return
			end
			if Eggs.free(player, profile) then
				local name, world = EggRules.pick(dice, row, profile.Best)
				Eggs.give(player, profile, Catch.open(dice, profile.NextId, name, 1, world, row.Luck, false, row.Skin), row.Key)
				return
			end
			task.wait(1)
		end
	end)
end

local function prizes(event: Event)
	local rows = {}
	for index, item in event.Riders do
		rows[index] = { Seat = item.Seat, Racer = item.Racer }
	end
	local order = Race.order(rows)
	local gifts: { () -> () } = {}
	for place, seat in order do
		local item = event.Riders[seat]
		local player = item.Player
		local profile = if player then Data.get(player) else nil
		if player and profile and Data.live(player) then
			local paid = item.Moved >= Race.Least and item.Racer.Done ~= nil
			local prize = Race.prize(place)
			local track = 0
			if paid then
				local before = profile.Race.Points
				profile.Race.Points += prize.Points
				profile.Race.Runs += 1
				profile.Race.Wins += if place == 1 then 1 else 0
				track = profile.Race.Points // Race.Track - before // Race.Track
				Perks.give(player, prize.Boost, prize.Minutes)
				table.insert(gifts, function()
					if prize.Egg then
						egg(player, EggRules.List[2])
					end
					for _ = 1, track do
						egg(player, EggRules.List[4])
					end
				end)
			end
			Tell.to(player, "RaceEnd", event.Id, order, paid, profile.Race.Points, track > 0)
		end
	end
	task.wait(Race.Show)
	for _, item in event.Riders do
		if item.Player then
			loose(item.Player, item.Root)
		end
	end
	for _, gift in gifts do
		gift()
	end
end

local function clear()
	local event = active
	active = nil
	if event then
		for player in event.Entries do
			player:SetAttribute("RaceIn", nil)
		end
		for _, item in event.Riders do
			if item.Player then
				loose(item.Player, item.Root)
			end
		end
	end
	for _, key in KEYS do
		workspace:SetAttribute(key, nil)
	end
	workspace:SetAttribute("RaceMany", nil)
end

local function live(serial: number): Stampede.Live?
	local found = Stampede.find(now(), Stampede.Race)
	return if found and found.Id == serial then found else nil
end

local function round(serial: number, index: number)
	local seed = (serial * 7 + index * 1009) % 1000003
	local event: Event = { Id = serial .. "." .. index, Seed = seed, Go = now() + Race.Wait + Race.Ready, Open = true, Entries = {}, Riders = {}, Course = Race.course(seed) }
	active = event
	workspace:SetAttribute("RaceMany", 0)
	workspace:SetAttribute("RaceGo", event.Go)
	workspace:SetAttribute("RaceId", event.Id)
	while now() < event.Go - Race.Ready do
		task.wait(0.1)
		if not live(serial) then
			return
		end
	end
	if not grid(event) then
		return
	end
	local last = Race.Limit / Race.Step
	while true do
		task.wait(0.1)
		if tidy(event) == 0 then
			return
		end
		local at = stepOf(event)
		local racing = false
		for _, item in event.Riders do
			Race.run(item.Racer, event.Course, item.Turns, at - Race.Lag)
			racing = racing or (item.Player ~= nil and not item.Racer.Done)
		end
		if not racing or at - Race.Lag > last then
			break
		end
	end
	prizes(event)
end

local function open(found: Stampede.Live)
	done[tostring(found.Id)] = true
	for index = 1, 20 do
		local still = live(found.Id)
		if not still or still.Left < Race.Wait + 20 then
			break
		end
		round(found.Id, index)
		clear()
		task.wait(ROOM)
	end
end

function PetRace.start()
	Tell.on("RaceIn", enter)
	Tell.on("RaceOut", out)
	Tell.on("RaceTurn", turn)
	Players.PlayerRemoving:Connect(function(player)
		out(player)
		if active then
			active.Entries[player] = nil
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			local found = Stampede.find(now(), Stampede.Race)
			if found and not active and not done[tostring(found.Id)] and found.Left > Race.Wait + 20 then
				local ok, problem = pcall(open, found)
				if not ok then
					warn(problem)
					clear()
				end
			end
		end
	end)
end

return PetRace
