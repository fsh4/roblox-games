--!strict
local Crew = {
	Open = false,
	Most = 5,
	Wait = 4.5,
	Bonus = 0.1,
	Fly = 0.8,
	Hop = 0.5,
	Boom = 1.05,
	Gone = 1.75,
	Drop = 2.25,
	Land = 3.15,
	Items = { "Honey", "Magnet", "Honey", "Purse", "Honey", "Helmet" },
}

function Crew.item(seat: number, count: number): string
	return Crew.Items[(seat - 1 + count) % #Crew.Items + 1]
end

function Crew.snack(size: number): number
	return 0.2 / (1 + 0.45 * math.max(size - 1, 0))
end

function Crew.bonus(size: number): number
	return 1 + Crew.Bonus * math.clamp(size, 0, Crew.Most)
end

return Crew
