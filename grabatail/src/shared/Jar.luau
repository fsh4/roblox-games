--!strict
local Jar = {}

Jar.Steps = { 1, 2, 5, 10 }
Jar.Each = 15
Jar.Share = 8
Jar.Back = 1.25
Jar.Least = 0.5
Jar.Luck = 2
Jar.LuckMinutes = 3
Jar.Site = Vector3.new(0, 0, 72)
Jar.Reach = 14

function Jar.goal(players: number): number
	return 10 + 6 * math.clamp(players - 1, 0, 9)
end

function Jar.cost(rate: number, minutes: number): number
	return math.max(math.ceil(math.max(rate, Jar.Least) * 60), 10) * minutes
end

function Jar.pay(rate: number, fill: number, debit: number): number
	return math.floor(Jar.cost(rate, 1) * Jar.Share * math.clamp(fill, 0, 1) + debit * Jar.Back)
end

return Jar
