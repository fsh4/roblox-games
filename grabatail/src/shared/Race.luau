--!strict
local Animals = require(script.Parent.Animals)
local Map = require(script.Parent.Data.RaceMap)

export type Turn = { Step: number, Code: number }
export type Trait = { Name: string, Line: string, Color: string, Turn: number, Slow: number, Fast: number }
export type Kind = "Slime" | "Block" | "Boost" | "Blob" | "Ramp"
export type Item = { Kind: Kind, U: number, At: number, Half: number, Phase: number }
export type Course = { Items: { Item } }
export type Racer = {
	S: number, U: number, W: number, V: number, Y: number, VY: number, Air: number, Trick: boolean, Way: number, Held: boolean, Drift: number, Charge: number,
	Slow: number, Hard: number, Fast: number, Step: number, Next: number, Turn: number, Done: number?, Boosts: number, Hits: number, Tricks: number, Last: string, LastAt: number, Trait: Trait,
}
export type Row = { Id: number, Name: string, Variant: number, Seat: number, Trait: number }
export type Prize = { Points: number, Boost: string, Minutes: number, Egg: boolean }

local Race = {}
Race.Step = 1 / 30
Race.Speed, Race.Top, Race.Slowest = 74, 98, 64
Race.From, Race.Long, Race.Rest = 60, Map.Long - 190, 96
Race.Half, Race.Wall = 17, 20
Race.Wait, Race.Ready, Race.Limit, Race.Show = 25, 3.4, 75, 7
Race.Seats, Race.Fill = 6, 4
Race.Lag, Race.Early = 15, 8
Race.Least, Race.Most = 3, 900
Race.Track = 10
Race.Loaner = "Pig"
Race.Charges = { 0.65, 1.5 }
Race.Ramp = { Long = 12, High = 3 }
Race.Gaps = Map.Gaps
Race.Looks = Map.Looks

local G = 60
local LEAN, SLIDE, ANSWER = 0.4, 0.52, 11
local PULL, PULLED = 0.16, 0.1
local PUSH, DRAG = 70, 90
local HOP, KICK = 15.5, 27
local SLIME, CRASH, GRASS = 0.68, 0.45, 0.8
local SLOW, HARD, FAST = 0.8, 0.45, 1.15
local MINI = { 0.7, 1.35 }
local LAUNCH = 34
local HOPPING, FLYING = 1, 2

Race.Traits = {
	{ Name = "Quick", Line = "Turns sharper", Color = "5fd0ff", Turn = 1.12, Slow = 0.94, Fast = 1.02 },
	{ Name = "Steady", Line = "Slime slows it less", Color = "8dff5a", Turn = 1, Slow = 0.6, Fast = 1.04 },
	{ Name = "Springy", Line = "Boosts last longer", Color = "ffb52e", Turn = 1, Slow = 1, Fast = 1.08 },
} :: { Trait }
Race.Prizes = {
	{ Points = 5, Boost = "Luck", Minutes = 8, Egg = true },
	{ Points = 3, Boost = "Luck", Minutes = 5, Egg = false },
	{ Points = 2, Boost = "Coins", Minutes = 3, Egg = false },
	{ Points = 1, Boost = "Coins", Minutes = 2, Egg = false },
} :: { Prize }
Race.Wild = { "Chicken", "Dog", "Ostrich", "Raccoon", "Zebra", "RedPanda", "Penguin", "Horse", "Goat", "Cheetah", "Capybara", "Moose" }

function Race.trait(name: string): number
	return ((Animals.Index[name] or 1) - 1) % #Race.Traits + 1
end

function Race.prize(place: number): Prize
	return Race.Prizes[math.min(place, #Race.Prizes)]
end

local function read(list: { number }, s: number): number
	local at = math.clamp(s / Map.Step, 0, #list - 1.001)
	local low = at // 1
	local a = list[low + 1]
	return a + (list[low + 2] - a) * (at - low)
end

function Race.gap(s: number): { number }?
	for _, gap in Map.Gaps do
		if s > gap[1] and s < gap[2] then
			return gap
		end
	end
	return nil
end

function Race.height(s: number): number
	for _, gap in Map.Gaps do
		if s > gap[1] - Map.Step and s <= gap[1] then
			local from = gap[1] - Map.Step
			local a, b = read(Map.Y, from - Map.Step), read(Map.Y, from)
			return b + (b - a) * (s - from) / Map.Step
		elseif s >= gap[2] and s < gap[2] + Map.Step then
			return read(Map.Y, gap[2] + Map.Step)
		end
	end
	return read(Map.Y, s)
end

function Race.bend(s: number): number
	return read(Map.K, s)
end

function Race.place(s: number, u: number): (number, number, number, number)
	local a = read(Map.A, s)
	return read(Map.X, s) + math.cos(a) * u, read(Map.Y, s), read(Map.Z, s) + math.sin(a) * u, a
end

function Race.look(s: number): string
	for _, look in Map.Looks do
		if s < look[3] then
			return look[1]
		end
	end
	return "Final"
end

local function wave(t: number): number
	local x = t % 2
	return if x < 1 then 4 * x * (1 - x) else -4 * (x - 1) * (2 - x)
end

function Race.across(item: Item, step: number): number
	return if item.Kind == "Blob" then 10 * wave(step * Race.Step * 0.55 + item.Phase) else item.U
end

local SPOTS = { -12, -6, 0, 6, 12 }
local LAYOUTS = {
	{ "Slime", "", "Boost", "", "Slime" },
	{ "Block", "", "Slime", "", "Boost" },
	{ "", "Block", "Block", "", "Boost" },
	{ "Block", "Block", "", "Boost", "" },
	{ "", "Ramp", "", "Slime", "Slime" },
	{ "Boost", "", "Block", "", "Slime" },
	{ "Block", "", "Ramp", "", "Block" },
	{ "Blob", "", "", "", "" },
	{ "Block", "Block", "Block", "Block", "Block" },
	{ "Slime", "Slime", "", "Slime", "Boost" },
}
local WIDE: { [string]: number } = { Slime = 3.6, Block = 3, Boost = 3.8, Blob = 4, Ramp = 5 }
local FIRST, GAP, END = 260, { 100, 128 }, 40
local CLEAR = { 70, 60 }

function Race.course(seed: number): Course
	local rng = Random.new(seed % 1000003 + 77)
	rng:NextNumber()
	local course: Course = { Items = {} }
	local at, last, row = FIRST, 0, 0
	while at < Race.Long - END do
		for _, gap in Map.Gaps do
			if at > gap[1] - CLEAR[1] and at < gap[2] + CLEAR[2] then
				at = gap[2] + CLEAR[2]
			end
		end
		row += 1
		local pick = rng:NextInteger(1, #LAYOUTS)
		if pick == last or (row <= 2 and pick >= 8) then
			pick = pick % 7 + 1
		end
		local bend = math.abs(Race.bend(at)) + math.abs(Race.bend(at + 40))
		if bend > 0.012 and (pick == 5 or pick == 7 or pick == 9) then
			pick = 1
		end
		last = pick
		local flip = rng:NextNumber() < 0.5
		for index, u in SPOTS do
			local kind = LAYOUTS[pick][if flip then #SPOTS + 1 - index else index]
			if kind ~= "" then
				table.insert(course.Items, { Kind = kind :: Kind, U = u, At = at, Half = WIDE[kind], Phase = rng:NextNumber() * 2 })
			end
		end
		at += rng:NextInteger(GAP[1], GAP[2])
	end
	return course
end

function Race.code(way: number, held: boolean): number
	return way + 2 + (if held then 5 else 0)
end

function Race.start(seat: number, trait: number): Racer
	return {
		S = Race.From, U = (seat - 3.5) * 5.8, W = 0, V = 0, Y = Race.height(Race.From), VY = 0, Air = 0, Trick = false, Way = 0, Held = false, Drift = 0, Charge = 0,
		Slow = 0, Hard = 0, Fast = 0, Step = 0, Next = 1, Turn = 1, Done = nil, Boosts = 0, Hits = 0, Tricks = 0, Last = "", LastAt = 0, Trait = Race.Traits[trait],
	}
end

local function say(racer: Racer, what: string)
	racer.Last, racer.LastAt = what, racer.Step
end

local function boost(racer: Racer, time: number)
	racer.Fast = math.max(racer.Fast, time * racer.Trait.Fast)
	racer.Slow, racer.Hard = 0, 0
	racer.Boosts += 1
end

local function touch(racer: Racer, item: Item, over: number)
	if math.abs(racer.U - Race.across(item, racer.Step)) > item.Half + (if item.Kind == "Block" or item.Kind == "Slime" then 0.5 elseif item.Kind == "Ramp" then 0 else 1.2) then
		return
	end
	if item.Kind == "Boost" then
		if over < 1.6 then
			boost(racer, FAST)
			say(racer, "Boost")
		end
	elseif item.Kind == "Block" then
		if over < 1.1 then
			racer.Hard, racer.Fast, racer.Charge = HARD * racer.Trait.Slow, 0, 0
			racer.Hits += 1
			say(racer, "Block")
		end
	elseif item.Kind == "Ramp" then
		if over < Race.Ramp.High + 0.6 then
			racer.Y = Race.height(racer.S) + Race.Ramp.High
			racer.VY = KICK + (Race.height(racer.S + 4) - Race.height(racer.S)) / 4 * racer.V
			racer.Air, racer.Trick = FLYING, false
			say(racer, "Ramp")
		end
	elseif over < 1.1 and racer.Fast < FAST * 0.6 then
		racer.Slow, racer.Charge = SLOW * racer.Trait.Slow, 0
		racer.Hits += 1
		say(racer, "Slime")
	end
end

local function press(racer: Racer)
	if racer.Air == 0 then
		racer.Air, racer.VY, racer.Trick = HOPPING, racer.VY + HOP, false
		say(racer, "Hop")
	elseif racer.Air == FLYING and not racer.Trick then
		racer.Trick = true
		racer.Tricks += 1
		say(racer, "Trick")
	end
end

local function release(racer: Racer)
	local level = if racer.Charge >= Race.Charges[2] then 2 elseif racer.Charge >= Race.Charges[1] then 1 else 0
	if racer.Drift ~= 0 and level > 0 then
		boost(racer, MINI[level])
		say(racer, if level == 2 then "Turbo" else "Mini")
	end
	racer.Drift, racer.Charge = 0, 0
end

local function steer(racer: Racer, bend: number, dt: number)
	local way = racer.Way / 2
	local goal = way * LEAN * racer.Trait.Turn
	if racer.Drift ~= 0 then
		goal = racer.Drift * SLIDE * racer.Trait.Turn * (0.5 + 0.5 * way * racer.Drift)
		racer.Charge += dt * (1 + 0.35 * math.max(0, way * racer.Drift))
	end
	if racer.Air ~= FLYING then
		goal -= math.clamp(bend * racer.V * PULL, -PULLED, PULLED)
	end
	racer.W += (goal - racer.W) * math.min(1, ANSWER * (if racer.Air == FLYING then 0.4 else 1) * dt)
end

local function walls(racer: Racer)
	if math.abs(racer.U) > Race.Wall then
		local side = if racer.U > 0 then 1 else -1
		racer.U = side * Race.Wall
		if racer.W * side > 0.22 then
			racer.V *= 0.82
			racer.Charge = 0
			say(racer, "Wall")
		end
		racer.W = -side * 0.09
	end
end

local function fly(racer: Racer, dt: number)
	local gap = Race.gap(racer.S)
	local floor = if gap then -1000 else Race.height(racer.S)
	if gap and racer.S > gap[2] - 26 then
		racer.Y = math.max(racer.Y, Race.height(gap[2] + Map.Step) + 0.2)
	end
	if racer.Air == 0 then
		if gap then
			racer.Air, racer.Trick = FLYING, false
			say(racer, "Jump")
		else
			racer.VY = math.clamp((floor - racer.Y) / dt, -30, 30)
			racer.Y = floor
			return
		end
	end
	racer.VY -= G * dt
	racer.Y += racer.VY * dt
	if racer.Y <= floor then
		racer.Y = floor
		if racer.Trick then
			boost(racer, FAST)
		end
		say(racer, if racer.Air == FLYING then (if racer.Trick then "Star" else "Land") else "Down")
		racer.Air, racer.Trick, racer.VY = 0, false, 0
	end
end

function Race.cruise(s: number): number
	return Race.Slowest + (Race.Speed - Race.Slowest) * math.clamp(s / Race.Long, 0, 1)
end

function Race.tick(racer: Racer, course: Course, turns: { Turn })
	racer.Step += 1
	local dt = Race.Step
	while turns[racer.Turn] and turns[racer.Turn].Step <= racer.Step do
		local code = turns[racer.Turn].Code
		local held = code >= 5
		racer.Way = code % 5 - 2
		if held and not racer.Held then
			press(racer)
		elseif racer.Held and not held then
			release(racer)
		end
		racer.Held = held
		racer.Turn += 1
	end
	if racer.Held and not racer.Done and racer.Air == 0 and racer.Drift == 0 and racer.Way ~= 0 and racer.V > 45 then
		racer.Drift, racer.Charge = (if racer.Way > 0 then 1 else -1), 0
	end
	local bend = Race.bend(racer.S)
	steer(racer, bend, dt)
	local gap = Race.gap(racer.S)
	local grass = math.abs(racer.U) > Race.Half and racer.Air == 0 and racer.Fast == 0
	local cruise = Race.cruise(racer.S)
	local goal = if racer.Hard > 0 then Race.Speed * CRASH elseif racer.Slow > 0 then Race.Speed * SLIME elseif racer.Fast > 0 then Race.Top else cruise * (if grass then GRASS else 1)
	if racer.Done then
		goal = math.min(goal, math.max(0, Race.Long + Race.Rest - racer.S) * 1.3)
	end
	if gap then
		goal = Race.Top
		racer.V = math.max(racer.V, Race.Top * 0.96)
	end
	racer.V += math.clamp(goal - racer.V, -DRAG * dt * (if racer.Hard > 0 then 3 else 1), PUSH * dt)
	racer.Slow, racer.Hard, racer.Fast = math.max(0, racer.Slow - dt), math.max(0, racer.Hard - dt), math.max(0, racer.Fast - dt)
	local w = racer.W
	local before = racer.S
	racer.S += racer.V * (1 - w * w / 2) * dt / math.clamp(1 - racer.U * bend, 0.72, 1.35)
	racer.U += racer.V * (w - w * w * w / 6) * dt
	walls(racer)
	for _, edge in Map.Gaps do
		local at = edge[1] - LAUNCH
		if before < at and racer.S >= at then
			boost(racer, FAST)
			say(racer, "Boost")
		end
	end
	fly(racer, dt)
	local item = course.Items[racer.Next]
	while item and racer.S >= item.At do
		touch(racer, item, racer.Y - Race.height(racer.S))
		racer.Next += 1
		item = course.Items[racer.Next]
	end
	if racer.Done then
		return
	end
	if racer.S >= Race.Long then
		racer.Done = racer.Step - (racer.S - Race.Long) / math.max(racer.V * dt, 0.01)
	end
end

function Race.run(racer: Racer, course: Course, turns: { Turn }, step: number)
	local last = math.min(step, Race.Limit / Race.Step + 60)
	while racer.Step < last and not (racer.Done and racer.V < 1) do
		Race.tick(racer, course, turns)
	end
	if racer.Done and racer.V < 1 then
		racer.V, racer.W = 0, 0
		racer.Step = math.max(racer.Step, last)
	end
end

function Race.accept(turns: { Turn }, code: any, step: any, now: number, least: number): Turn?
	if type(code) ~= "number" or type(step) ~= "number" or code ~= math.floor(code) or step ~= math.floor(step) or code < 0 or code > 9 then
		return nil
	end
	local last = turns[#turns]
	if code == (if last then last.Code else 2) or step > now + Race.Early then
		return nil
	end
	return { Step = math.max(step, least, if last then last.Step + 1 else 1), Code = code }
end

local function aim(course: Course, racer: Racer, from: number): (number, boolean)
	local best, hop, value = 0, false, -math.huge
	local at: number?
	local row: { Item } = {}
	for index = from, math.min(from + 5, #course.Items) do
		local item = course.Items[index]
		if at and item.At ~= at then
			break
		end
		at = item.At
		table.insert(row, item)
	end
	if not at or at - racer.S > 85 then
		return -math.sign(Race.bend(racer.S + 40)) * -8, false
	end
	for _, u in { -14, -9, -3, 3, 9, 14, -12, -6, 0, 6, 12 } do
		local good, block = -math.abs(u - racer.U) * 0.06, false
		for _, item in row do
			local far = math.abs(u - Race.across(item, racer.Step + 25))
			if far < item.Half + 1.8 then
				good += if item.Kind == "Boost" then 3 elseif item.Kind == "Ramp" then 2 elseif item.Kind == "Block" then -2 else -3
				block = block or item.Kind == "Block"
			end
		end
		if good > value then
			best, hop, value = u, block, good
		end
	end
	return best, hop
end

function Race.brain(seed: number, seat: number, skill: number): (Racer, Course) -> number
	local rng = Random.new(seed % 1000003 + seat * 911)
	rng:NextNumber()
	local goal, hop, row, free, held, blind = (seat - 3.5) * 5.8, false, 0, 0, 0, false
	return function(racer: Racer, course: Course): number
		if racer.Next ~= row then
			row = racer.Next
			blind = rng:NextNumber() > skill
			free = racer.Step + rng:NextInteger(3, 14)
		end
		if racer.Step >= free then
			goal, hop = aim(course, racer, racer.Next)
			goal = if blind then goal + (if goal > 0 then -7 else 7) else goal
		end
		local bend = Race.bend(racer.S + 14)
		local want = math.clamp((goal - racer.U) * 0.045, -0.5, 0.5)
		local push = (want + math.clamp(bend * racer.V * PULL, -PULLED, PULLED)) / LEAN
		local way = math.clamp(math.round(push * 2), -2, 2)
		local item = course.Items[racer.Next]
		if held > 0 then
			held -= 1
		elseif hop and not blind and item and item.At - racer.S < racer.V * 0.27 and item.At > racer.S and racer.Air == 0 then
			held = 2
		elseif racer.Air == FLYING and not racer.Trick and rng:NextNumber() < skill * 0.25 then
			held = 2
		end
		return Race.code(way, held > 0)
	end
end

function Race.bot(seed: number, seat: number, course: Course, trait: number, skill: number): { Turn }
	local turns: { Turn } = {}
	local racer = Race.start(seat, trait)
	local think, code = Race.brain(seed, seat, skill), 2
	while not racer.Done and racer.Step < Race.Limit / Race.Step do
		Race.tick(racer, course, turns)
		if racer.Step % 5 == seat % 5 then
			local new = think(racer, course)
			if new ~= code then
				code = new
				table.insert(turns, { Step = racer.Step + 1, Code = code })
			end
		end
	end
	return turns
end

function Race.skill(seed: number, seat: number): number
	local rng = Random.new(seed % 1000003 + seat * 377)
	rng:NextNumber()
	return rng:NextNumber(0.15, 0.6)
end

function Race.order(rows: { { Seat: number, Racer: Racer } }): { number }
	local list = table.clone(rows)
	table.sort(list, function(a: { Seat: number, Racer: Racer }, b: { Seat: number, Racer: Racer })
		local x, y = a.Racer.Done, b.Racer.Done
		if x and y and x ~= y then
			return x < y
		elseif (x ~= nil) ~= (y ~= nil) then
			return x ~= nil
		elseif not x and a.Racer.S ~= b.Racer.S then
			return a.Racer.S > b.Racer.S
		end
		return a.Seat < b.Seat
	end)
	local out = {}
	for index, row in list do
		out[index] = row.Seat
	end
	return out
end

return Race
