--!strict
export type Kind = { Times: number, Odds: number, Life: number, Color: string, Deep: string, Name: string }

local Bubbles = { First = { 4, 7 }, Wait = { 9, 17 }, Last = 10, Grace = 0.6, Spots = 6 }

Bubbles.Kinds = {
	{ Times = 2, Odds = 1, Life = 5, Color = "8dff5a", Deep = "2f9e2a", Name = "Common" },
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
