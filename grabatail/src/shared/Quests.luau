--!strict
export type Kind = { Key: string, Text: string, Icon: string, Goals: { number } }
export type Row = { Key: string, Goal: number, Have: number, Done: boolean }

local Quests = { Count = 3, Coins = 400, Income = 300, Luck = 10 }

Quests.Kinds = {
	{ Key = "Metres", Text = "Ride %s metres", Icon = "Road", Goals = { 1500, 4000, 10000, 20000 } },
	{ Key = "Grabs", Text = "Grab %s tails", Icon = "Hand", Goals = { 20, 35, 60, 90 } },
	{ Key = "Perfects", Text = "Land %s perfect leaps", Icon = "Target", Goals = { 4, 8, 14, 20 } },
	{ Key = "Reps", Text = "Do %s pull ups", Icon = "Dumbbell", Goals = { 60, 90, 130, 180 } },
	{ Key = "Catches", Text = "Bring home %s animals", Icon = "PawHeart", Goals = { 3, 6, 10, 16 } },
	{ Key = "Bubbles", Text = "Pop %s grip bubbles", Icon = "StarGold", Goals = { 3, 5, 7, 9 } },
} :: { Kind }

local byKey: { [string]: Kind } = {}
for _, kind in Quests.Kinds do
	byKey[kind.Key] = kind
end
Quests.ByKey = byKey

function Quests.tier(best: number): number
	return if best >= 23000 then 4 elseif best >= 11000 then 3 elseif best >= 3000 then 2 else 1
end

function Quests.roll(day: number, best: number): { Row }
	local rng = Random.new(day * 97 + 13)
	local pool = table.clone(Quests.Kinds)
	local tier = Quests.tier(best)
	local rows: { Row } = {}
	for index = 1, Quests.Count do
		local kind = table.remove(pool, rng:NextInteger(1, #pool)) :: Kind
		rows[index] = { Key = kind.Key, Goal = kind.Goals[tier], Have = 0, Done = false }
	end
	return rows
end

return Quests
