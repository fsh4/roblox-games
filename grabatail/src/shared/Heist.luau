--!strict
export type State = "Sleep" | "Stir" | "Look"

local Heist = {}
Heist.Half = 15
Heist.Line, Heist.Nest, Heist.Giant = 112, 172, 187
Heist.Reach = 8
Heist.Most = 3
Heist.Grace, Heist.Budge = 0.55, 1.6
Heist.Calm = 5
Heist.Pay, Heist.Floor, Heist.Minutes = 45, 40, 5
Heist.Pool = { "Dragon", "TRex", "Yeti", "Gorilla", "Lion", "Mammoth", "Tiger", "Elephant" }
Heist.High = 15
local SLEEP, STIR, LOOK = { 1.5, 3.2 }, 0.8, { 1.4, 2.1 }

type Turn = { At: number, Stir: number, Look: number, Till: number }
local seed = -1
local turns: { Turn } = {}
local rng: Random = Random.new(1)

local function plan(id: number, time: number)
	if seed ~= id then
		local fresh = Random.new(id % 1000003 + 5)
		fresh:NextNumber()
		seed, turns, rng = id, {}, fresh
	end
	while #turns == 0 or turns[#turns].Till <= time do
		local last: Turn? = turns[#turns]
		local at = if last then last.Till else 0
		local stir = at + rng:NextNumber(SLEEP[1], SLEEP[2]) + (if at == 0 then Heist.Calm else 0)
		local look = stir + STIR
		local turn: Turn = { At = at, Stir = stir, Look = look, Till = look + rng:NextNumber(LOOK[1], LOOK[2]) }
		table.insert(turns, turn)
	end
end

function Heist.at(id: number, time: number): (State, number, number)
	if time < 0 then
		return "Sleep", 0, 0
	end
	plan(id, time)
	for index = #turns, 1, -1 do
		local turn = turns[index]
		if time >= turn.At then
			if time >= turn.Look then
				return "Look", time - turn.Look, index
			elseif time >= turn.Stir then
				return "Stir", time - turn.Stir, index
			end
			return "Sleep", time - turn.At, index
		end
	end
	return "Sleep", 0, 0
end

function Heist.name(id: number): string
	return Heist.Pool[id % #Heist.Pool + 1]
end

function Heist.inside(at: Vector3): boolean
	return math.abs(at.X) <= Heist.Half and at.Z >= Heist.Line and at.Z <= Heist.Giant + 12
end

function Heist.near(at: Vector3): boolean
	return at.Z >= Heist.Nest - Heist.Reach and at.Z <= Heist.Nest + Heist.Reach and math.abs(at.X) <= Heist.Reach + 2
end

function Heist.home(seat: number): CFrame
	local at = Vector3.new((seat % 5 - 2) * 4, 3.2, Heist.Line - 6)
	return CFrame.lookAlong(at, Vector3.zAxis)
end

function Heist.pay(rate: number): number
	return math.max(Heist.Floor, math.floor(rate * Heist.Pay))
end

return Heist
