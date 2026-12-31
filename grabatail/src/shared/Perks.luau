--!strict
local Perks = {
	Pal = 0.1,
	Pals = 5,
	Boost = 2,
	Vip = 1.2,
	Longest = 6 * 3600,
	Kinds = { "Luck", "Coins", "Mega" },
	Mega = 5,
	Welcome = { Coins = 1500, Luck = 15 },
	Thanks = { Coins = 5000, Minutes = 30, Luck = 30, Most = 20, Pet = 3 },
	Most = 100,
}

function Perks.friends(count: number): number
	return 1 + math.clamp(count, 0, Perks.Pals) * Perks.Pal
end

function Perks.on(till: number?, now: number): boolean
	return type(till) == "number" and till > now
end

return Perks
