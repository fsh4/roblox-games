--!strict
export type Day = { Coins: number, Boosts: { string } }

local BOTH = { "Luck", "Coins" }
local Gifts = { Income = 100, Metres = 2500 }

Gifts.Days = {
	{ Coins = 150, Boosts = { "Coins" } },
	{ Coins = 250, Boosts = { "Luck" } },
	{ Coins = 400, Boosts = { "Coins" } },
	{ Coins = 600, Boosts = { "Luck" } },
	{ Coins = 900, Boosts = { "Coins" } },
	{ Coins = 1300, Boosts = { "Luck" } },
	{ Coins = 2200, Boosts = BOTH },
} :: { Day }

function Gifts.scale(best: number, income: number): number
	return math.max(1, math.floor(1 + best / Gifts.Metres), math.floor(income * Gifts.Income / Gifts.Days[#Gifts.Days].Coins))
end

return Gifts
