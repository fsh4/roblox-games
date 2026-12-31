--!strict
local Tug = {}

export type Round = { Beats: number, Pay: number, High: number, Pool: { string } }

Tug.Rounds = {
	{ Beats = 12, Pay = 20, High = 5, Pool = { "Pig", "Cat", "Dog", "RedPanda", "Raccoon", "Squirrel" } },
	{ Beats = 15, Pay = 30, High = 8, Pool = { "Horse", "Lion", "Zebra", "Tiger", "SnowLeopard", "Crocodile" } },
	{ Beats = 20, Pay = 40, High = 13, Pool = { "TRex", "Elephant", "Gorilla", "Yeti", "Dragon", "Brachiosaurus" } },
} :: { Round }
Tug.Joke = { Name = "Chicken", High = 2.2, Odds = 0.25 }
Tug.Beat, Tug.Early, Tug.Late = 1.2, 0.26, 0.42
Tug.Weak, Tug.Slip = 0.5, 0.03
Tug.Least, Tug.Floor = 4, 15
Tug.Seats, Tug.Idle = 8, 12
Tug.Reveal, Tug.Show = 1.4, 6
Tug.Hole = Vector3.new(46, 0, 67)
Tug.Site = Vector3.new(33, 0, 67)
Tug.Reach = 13
local FIRST, STEP, SIDE, TURN = 37, 4, 1.05, 0.62

function Tug.seat(index: number): CFrame
	local side = if index % 2 == 1 then 1 else -1
	local at = Vector3.new(FIRST - (index - 1) // 2 * STEP, 3, Tug.Hole.Z + side * SIDE)
	return CFrame.lookAlong(at, Vector3.xAxis) * CFrame.Angles(0, side * TURN, 0)
end

function Tug.beat(now: number, start: number): (number, number)
	local at = (now - start) / Tug.Beat
	local index = math.floor(at + 0.5)
	return index, (at - index) * Tug.Beat
end

function Tug.good(gap: number): boolean
	return gap >= -Tug.Early and gap <= Tug.Late
end

function Tug.animal(id: number, round: number): (string, number)
	local rng = Random.new(id % 1000003 + round * 7919)
	rng:NextNumber()
	local row = Tug.Rounds[round]
	local joke, pick = rng:NextNumber(), rng:NextInteger(1, #row.Pool)
	if round == #Tug.Rounds and joke < Tug.Joke.Odds then
		return Tug.Joke.Name, Tug.Joke.High
	end
	return row.Pool[pick], row.High
end

function Tug.pay(rate: number, round: number): number
	return math.max(Tug.Floor, math.floor(rate * Tug.Rounds[round].Pay))
end

return Tug
