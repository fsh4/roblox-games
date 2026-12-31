--!strict
local Animals = require(script.Parent.Animals)

export type Turn = { Step: number, Lane: number }
export type Trait = { Name: string, Line: string, Color: string, Switch: number, Slow: number, Fast: number }
export type Kind = "Slime" | "Block" | "Boost" | "Blob"
export type Item = { Row: number, Kind: Kind, Lane: number, At: number, Phase: number }
export type Course = { Items: { Item }, Rows: { { Item } }, At: { number } }
export type Racer = { Lane: number, U: number, S: number, V: number, Slow: number, Hard: number, Fast: number, Step: number, Next: number, Turn: number, Done: number?, Hits: number, Boosts: number, Last: string, LastAt: number, Trait: Trait }
export type Row = { Id: number, Name: string, Variant: number, Seat: number, Trait: number }
export type Prize = { Points: number, Boost: string, Minutes: number, Egg: boolean }

local Race = {}
Race.Lanes, Race.Wide, Race.Long = 5, 8, 2400
Race.Step = 1 / 30
Race.Speed = 56
Race.Wait, Race.Ready, Race.Limit, Race.Show = 25, 3.4, 60, 7
Race.Seats, Race.Fill = 6, 4
Race.Lag, Race.Early = 15, 8
Race.Least = 3
Race.Track = 10
Race.Loaner = "Pig"
local FIRST, GAP, END = 150, { 62, 80 }, 130
local PUSH, DRAG = 90, 150
local SLOW, HARD, FAST = 1.1, 0.9, 1.25
local SWITCH = 5.4
local SHAKE = 0.8

Race.Traits = {
	{ Name = "Quick", Line = "Changes lanes faster", Color = "5fd0ff", Switch = 1.5, Slow = 0.92, Fast = 1.03 },
	{ Name = "Steady", Line = "Slime slows it less", Color = "8dff5a", Switch = 1, Slow = 0.72, Fast = 1 },
	{ Name = "Springy", Line = "Boosts last longer", Color = "ffb52e", Switch = 1, Slow = 1, Fast = 1.12 },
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

function Race.side(lane: number): number
	return (lane - (Race.Lanes + 1) / 2) * Race.Wide
end

function Race.blob(item: Item, step: number): number
	return 2 * math.sin(step * Race.Step * 1.7 + item.Phase) + (Race.Lanes + 1) / 2
end

local LAYOUTS = {
	{ "Slime", "", "Boost", "Slime", "" },
	{ "Block", "Boost", "Slime", "", "Slime" },
	{ "", "Slime", "Block", "Boost", "Block" },
	{ "Slime", "Slime", "", "Slime", "Boost" },
	{ "Boost", "Block", "Slime", "Slime", "" },
	{ "Block", "", "Slime", "Boost", "Slime" },
	{ "", "Boost", "Block", "", "Slime" },
	{ "Blob", "", "", "", "" },
}

function Race.course(seed: number): Course
	local rng = Random.new(seed % 1000003 + 77)
	rng:NextNumber()
	local course: Course = { Items = {}, Rows = {}, At = {} }
	local at, last = FIRST, 0
	while at < Race.Long - END do
		local row = #course.Rows + 1
		local pick = rng:NextInteger(1, #LAYOUTS)
		if pick == last or (row <= 2 and pick == #LAYOUTS) then
			pick = pick % (#LAYOUTS - 1) + 1
		end
		last = pick
		local flip = rng:NextNumber() < 0.5
		local list: { Item } = {}
		for lane = 1, Race.Lanes do
			local kind = LAYOUTS[pick][if flip then Race.Lanes + 1 - lane else lane]
			if kind ~= "" then
				local item: Item = { Row = row, Kind = kind :: Kind, Lane = lane, At = at, Phase = rng:NextNumber() * 6 }
				table.insert(list, item)
				table.insert(course.Items, item)
			end
		end
		course.Rows[row], course.At[row] = list, at
		at += rng:NextInteger(GAP[1], GAP[2])
	end
	return course
end

function Race.start(seat: number, trait: number): Racer
	local lane = (seat - 1) % Race.Lanes + 1
	return { Lane = lane, U = lane, S = 0, V = 0, Slow = 0, Hard = 0, Fast = 0, Step = 0, Next = 1, Turn = 1, Done = nil, Hits = 0, Boosts = 0, Last = "", LastAt = 0, Trait = Race.Traits[trait] }
end

local function touch(racer: Racer, list: { Item })
	for _, item in list do
		local lane = if item.Kind == "Blob" then Race.blob(item, racer.Step) else item.Lane
		if math.abs(racer.U - lane) < (if item.Kind == "Blob" then 0.72 else 0.55) then
			racer.Last, racer.LastAt = item.Kind, racer.Step
			if item.Kind == "Boost" then
				racer.Fast = FAST * racer.Trait.Fast
				racer.Slow, racer.Hard = 0, 0
				racer.Boosts += 1
			else
				racer.Fast = 0
				racer.Hits += 1
				if item.Kind == "Block" then
					racer.Hard = HARD * racer.Trait.Slow
				else
					racer.Slow = SLOW * racer.Trait.Slow
				end
			end
			return
		end
	end
end

function Race.tick(racer: Racer, course: Course, turns: { Turn })
	racer.Step += 1
	local dt = Race.Step
	while turns[racer.Turn] and turns[racer.Turn].Step <= racer.Step do
		racer.Lane = turns[racer.Turn].Lane
		racer.Turn += 1
	end
	local reach = SWITCH * racer.Trait.Switch * dt
	racer.U += math.clamp(racer.Lane - racer.U, -reach, reach)
	local goal = Race.Speed * (if racer.Hard > 0 then 0.3 elseif racer.Slow > 0 then 0.5 elseif racer.Fast > 0 then 1.42 else 1)
	racer.V += math.clamp(goal - racer.V, -DRAG * dt, PUSH * dt)
	local held = racer.Slow > 0 or racer.Hard > 0
	racer.Slow, racer.Hard, racer.Fast = math.max(0, racer.Slow - dt), math.max(0, racer.Hard - dt), math.max(0, racer.Fast - dt)
	if held and racer.Slow == 0 and racer.Hard == 0 then
		racer.Fast = math.max(racer.Fast, SHAKE)
	end
	racer.S += racer.V * dt
	local at = course.At[racer.Next]
	if at and racer.S >= at then
		touch(racer, course.Rows[racer.Next])
		racer.Next += 1
	end
	if not racer.Done and racer.S >= Race.Long then
		racer.Done = racer.Step - (racer.S - Race.Long) / math.max(racer.V * dt, 0.01)
	end
end

function Race.run(racer: Racer, course: Course, turns: { Turn }, step: number)
	local last = math.min(step, Race.Limit / Race.Step + 60)
	while racer.Step < last do
		Race.tick(racer, course, turns)
	end
end

function Race.accept(turns: { Turn }, first: number, lane: any, step: any, now: number, least: number): Turn?
	if type(lane) ~= "number" or type(step) ~= "number" or lane ~= math.floor(lane) or step ~= math.floor(step) or lane < 1 or lane > Race.Lanes then
		return nil
	end
	local last = turns[#turns]
	if math.abs(lane - (if last then last.Lane else first)) ~= 1 or step > now + Race.Early then
		return nil
	end
	return { Step = math.max(step, least, if last then last.Step + 1 else 1), Lane = lane }
end

local function worth(list: { Item }, lane: number, step: number): number
	for _, item in list do
		local at = if item.Kind == "Blob" then Race.blob(item, step) else item.Lane
		if math.abs(at - lane) < 0.75 then
			return if item.Kind == "Boost" then 2 elseif item.Kind == "Block" then -3 else -2
		end
	end
	return 0
end

function Race.bot(seed: number, seat: number, course: Course, trait: number, skill: number): { Turn }
	local rng = Random.new(seed % 1000003 + seat * 911)
	rng:NextNumber()
	local turns: { Turn } = {}
	local racer = Race.start(seat, trait)
	local row, goal, free = 0, racer.Lane, 0
	while not racer.Done and racer.Step < Race.Limit / Race.Step do
		Race.tick(racer, course, turns)
		if racer.Next ~= row then
			row = racer.Next
			goal, free = racer.Lane, racer.Step + rng:NextInteger(4, 12)
			local list = course.Rows[row]
			if list and rng:NextNumber() < skill then
				local due = racer.Step + math.floor((course.At[row] - racer.S) / Race.Speed / Race.Step)
				local best = -math.huge
				for lane = math.max(1, racer.Lane - 2), math.min(Race.Lanes, racer.Lane + 2) do
					local value = worth(list, lane, due) - math.abs(lane - racer.Lane) * 0.1
					if value > best then
						best, goal = value, lane
					end
				end
			elseif list and rng:NextNumber() < 0.5 then
				goal = math.clamp(racer.Lane + (if rng:NextNumber() < 0.5 then -1 else 1), 1, Race.Lanes)
			end
		end
		if racer.Lane ~= goal and racer.Step >= free then
			free = racer.Step + 6
			table.insert(turns, { Step = racer.Step + 1, Lane = racer.Lane + math.sign(goal - racer.Lane) })
		end
	end
	return turns
end

function Race.skill(seed: number, seat: number): number
	local rng = Random.new(seed % 1000003 + seat * 377)
	rng:NextNumber()
	return rng:NextNumber(0.4, 0.8)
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
