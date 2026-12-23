--!strict
export type Kind = { Times: number, Odds: number, Life: number, Color: string, Deep: string, Name: string }

local Bubbles = { First = { 4, 7 }, Wait = { 9, 17 }, Last = 10, Grace = 0.6, Spots = 6 }

Bubbles.Kinds = {
	{ Times = 2, Odds = 0.5, Life = 5, Color = "8dff5a", Deep = "2f9e2a", Name = "Common" },
	{ Times = 3, Odds = 0.27, Life = 4.6, Color = "5ad1ff", Deep = "1f6fd0", Name = "Rare" },
	{ Times = 4, Odds = 0.14, Life = 4.2, Color = "c58bff", Deep = "6c2fd0", Name = "Epic" },
	{ Times = 5, Odds = 0.065, Life = 3.8, Color = "ffd23c", Deep = "d97a00", Name = "Legendary" },
	{ Times = 6, Odds = 0.025, Life = 3.6, Color = "ff7fd0", Deep = "d01f6f", Name = "Mythic" },
} :: { Kind }

function Bubbles.roll(dice: number): number
	local at = dice
	for index = #Bubbles.Kinds, 2, -1 do
		at -= Bubbles.Kinds[index].Odds
		if at < 0 then
			return index
		end
	end
	return 1
end

return Bubbles
