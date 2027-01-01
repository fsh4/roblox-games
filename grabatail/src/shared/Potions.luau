--!strict
local Animals = require(script.Parent.Animals)

export type Row = { Look: number, Odds: number }
export type Kind = { Key: string, Name: string, Color: string, Icon: string, Rows: { Row }, Drop: number }

local Potions = {}

Potions.Most, Potions.Need, Potions.Births = 99, 3, 10
Potions.Gap, Potions.First, Potions.Miss = 24000, 350, 1500
Potions.Near, Potions.Flood = 260, 5
Potions.Reach = 21
Potions.Site = CFrame.new(205.5, 0, 64) * CFrame.Angles(0, math.rad(90), 0)

local function rows(list: { { any } }): { Row }
	local out = {}
	for _, item in list do
		local found = 1
		for index, look in Animals.Variants do
			if look.Name == item[1] then
				found = index
			end
		end
		table.insert(out, { Look = found, Odds = item[2] / 100 })
	end
	return out
end

Potions.List = {
	{ Key = "Mutation", Name = "Mutation", Color = "5fe06a", Icon = "PotionMutation", Drop = 0.78, Rows = rows({ { "Golden", 45 }, { "Candy", 25 }, { "Diamond", 15 }, { "Toxic", 8 }, { "Lava", 4.5 }, { "Rainbow", 2 }, { "Shocked", 0.5 } }) },
	{ Key = "Lucky", Name = "Lucky", Color = "ffc928", Icon = "PotionLucky", Drop = 0.175, Rows = rows({ { "Candy", 30 }, { "Diamond", 28 }, { "Toxic", 20 }, { "Lava", 12 }, { "Rainbow", 7.5 }, { "Shocked", 2 }, { "Yin Yang", 0.5 } }) },
	{ Key = "Ultra", Name = "Ultra", Color = "4f9dff", Icon = "PotionUltra", Drop = 0.04, Rows = rows({ { "Toxic", 30 }, { "Lava", 30 }, { "Rainbow", 25 }, { "Shocked", 10 }, { "Yin Yang", 4 }, { "Galaxy", 1 } }) },
	{ Key = "Cosmic", Name = "Cosmic", Color = "c46bff", Icon = "PotionCosmic", Drop = 0.005, Rows = rows({ { "Rainbow", 48 }, { "Shocked", 30 }, { "Yin Yang", 15 }, { "Galaxy", 6 }, { "Void", 1 } }) },
} :: { Kind }

Potions.ByKey = {} :: { [string]: Kind }
Potions.Place = {} :: { [string]: number }
for index, kind in Potions.List do
	Potions.ByKey[kind.Key] = kind
	Potions.Place[kind.Key] = index
end

function Potions.count(profile: any, key: string): number
	return if profile and profile.Potions then profile.Potions[key] or 0 else 0
end

function Potions.total(profile: any): number
	local sum = 0
	for _, kind in Potions.List do
		sum += Potions.count(profile, kind.Key)
	end
	return sum
end

function Potions.up(from: number, to: number): boolean
	return Animals.better(from, to) == to and from ~= to
end

function Potions.chance(kind: Kind, variant: number): number
	local sum = 0
	for _, row in kind.Rows do
		sum += if Potions.up(variant, row.Look) then row.Odds else 0
	end
	return sum
end

function Potions.roll(kind: Kind, dice: number): number
	for _, row in kind.Rows do
		dice -= row.Odds
		if dice < 0 then
			return row.Look
		end
	end
	return kind.Rows[1].Look
end

function Potions.gap(dice: number): number
	return Potions.Gap * (0.4 + 1.2 * dice)
end

function Potions.find(second: number): Kind
	for index = #Potions.List, 2, -1 do
		second -= Potions.List[index].Drop
		if second < 0 then
			return Potions.List[index]
		end
	end
	return Potions.List[1]
end

function Potions.next(key: string): Kind?
	return Potions.List[(Potions.Place[key] or #Potions.List) + 1]
end

return Potions
