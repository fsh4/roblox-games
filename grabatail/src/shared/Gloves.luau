--!strict
export type Glove = { Id: string, Name: string, Price: number, Save: number, Reach: number, Coins: number, Soft: number, Luck: number, Line: string }

local list: { Glove } = {
	{ Id = "Bare", Name = "Bare Hands", Price = 0, Save = 0, Reach = 0, Coins = 1, Soft = 1, Luck = 0, Line = "Free. Sweaty." },
	{ Id = "Garden", Name = "Garden Gloves", Price = 500, Save = 0.1, Reach = 0, Coins = 1, Soft = 1, Luck = 0.15, Line = "Smell like tomatoes" },
	{ Id = "Oven", Name = "Oven Mitts", Price = 6000, Save = 0.14, Reach = 0, Coins = 1, Soft = 0.85, Luck = 0.22, Line = "Hot tails coming through" },
	{ Id = "Cowboy", Name = "Cowboy Gloves", Price = 30000, Save = 0.18, Reach = 0.5, Coins = 1, Soft = 1, Luck = 0.3, Line = "Made for this" },
	{ Id = "Boxing", Name = "Boxing Gloves", Price = 220000, Save = 0.24, Reach = 0.5, Coins = 1, Soft = 0.4, Luck = 0.45, Line = "Rocks hurt less" },
	{ Id = "Goo", Name = "Goo Gloves", Price = 1600000, Save = 0.3, Reach = 2, Coins = 1, Soft = 0.8, Luck = 0.65, Line = "Grab from further away" },
	{ Id = "Diver", Name = "Diver Gloves", Price = 10000000, Save = 0.34, Reach = 2, Coins = 1.05, Soft = 0.7, Luck = 0.8, Line = "Good grip, even on wet tails" },
	{ Id = "Claw", Name = "Crane Claws", Price = 55000000, Save = 0.37, Reach = 2, Coins = 1.1, Soft = 0.6, Luck = 0.95, Line = "Never drops a prize" },
	{ Id = "Puppet", Name = "Hand Puppet", Price = 320000000, Save = 0.4, Reach = 2, Coins = 1.2, Soft = 0.6, Luck = 1.15, Line = "It does the biting for you" },
	{ Id = "King", Name = "Royal Gloves", Price = 1600000000, Save = 0.43, Reach = 2, Coins = 1.35, Soft = 0.6, Luck = 1.35, Line = "More coins, more class" },
	{ Id = "Robot", Name = "Robot Hands", Price = 8000000000, Save = 0.46, Reach = 2.5, Coins = 1.5, Soft = 0.45, Luck = 1.6, Line = "Beep. Holding. Beep." },
	{ Id = "Rainbow", Name = "Rainbow Gloves", Price = 40000000000, Save = 0.49, Reach = 2.5, Coins = 1.7, Soft = 0.4, Luck = 1.9, Line = "The end of the rainbow" },
	{ Id = "Astro", Name = "Space Gloves", Price = 320000000000, Save = 0.52, Reach = 3, Coins = 2, Soft = 0.4, Luck = 2.3, Line = "One small grab for you" },
	{ Id = "Dragon", Name = "Dragon Claws", Price = 3000000000000, Save = 0.55, Reach = 3, Coins = 2.3, Soft = 0.3, Luck = 2.7, Line = "Tails fear these" },
	{ Id = "Phoenix", Name = "Phoenix Gloves", Price = 35000000000000, Save = 0.58, Reach = 3.5, Coins = 2.6, Soft = 0.25, Luck = 3.2, Line = "Still warm from last time" },
	{ Id = "Octopus", Name = "Octopus Gloves", Price = 420000000000000, Save = 0.6, Reach = 3.5, Coins = 2.9, Soft = 0.25, Luck = 3.6, Line = "Eight arms. No slipping." },
}

local Gloves = { List = list, ByName = {} :: { [string]: Glove }, Index = {} :: { [string]: number } }
for index, glove in list do
	Gloves.ByName[glove.Id] = glove
	Gloves.Index[glove.Id] = index
end

function Gloves.before(id: string): Glove?
	return list[(Gloves.Index[id] or 0) - 1]
end

function Gloves.reached(owned: { [string]: boolean }): number
	local top = 1
	for index, glove in list do
		if owned[glove.Id] then
			top = index
		end
	end
	return top
end

function Gloves.next(owned: { [string]: boolean }): Glove?
	return list[Gloves.reached(owned) + 1]
end

function Gloves.open(owned: { [string]: boolean }, id: string): boolean
	local index = Gloves.Index[id]
	return index ~= nil and (owned[id] == true or index <= Gloves.reached(owned) + 1)
end

return Gloves
