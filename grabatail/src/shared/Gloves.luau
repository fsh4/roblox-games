--!strict
export type Glove = { Id: string, Name: string, Price: number, Save: number, Reach: number, Coins: number, Soft: number, Luck: number, Line: string }

local list: { Glove } = {
	{ Id = "Bare", Name = "Bare Hands", Price = 0, Save = 0, Reach = 0, Coins = 1, Soft = 1, Luck = 0, Line = "Free. Sweaty." },
	{ Id = "Garden", Name = "Garden Gloves", Price = 500, Save = 0.1, Reach = 0, Coins = 1, Soft = 1, Luck = 0.15, Line = "Smell like tomatoes" },
	{ Id = "Cowboy", Name = "Cowboy Gloves", Price = 10000, Save = 0.18, Reach = 0.5, Coins = 1, Soft = 1, Luck = 0.3, Line = "Made for this" },
	{ Id = "Boxing", Name = "Boxing Gloves", Price = 100000, Save = 0.25, Reach = 0.5, Coins = 1, Soft = 0.4, Luck = 0.5, Line = "Rocks hurt less" },
	{ Id = "Goo", Name = "Goo Gloves", Price = 1200000, Save = 0.32, Reach = 2, Coins = 1, Soft = 0.8, Luck = 0.75, Line = "Grab from further away" },
	{ Id = "Claw", Name = "Crane Claws", Price = 16000000, Save = 0.4, Reach = 2, Coins = 1.1, Soft = 0.6, Luck = 1.1, Line = "Never drops a prize" },
	{ Id = "King", Name = "Royal Gloves", Price = 200000000, Save = 0.46, Reach = 1.5, Coins = 1.5, Soft = 0.6, Luck = 1.6, Line = "More coins, more class" },
	{ Id = "Rainbow", Name = "Rainbow Gloves", Price = 3200000000, Save = 0.52, Reach = 2.5, Coins = 2, Soft = 0.4, Luck = 2.5, Line = "The end of the rainbow" },
}

local Gloves = { List = list, ByName = {} :: { [string]: Glove }, Index = {} :: { [string]: number } }
for index, glove in list do
	Gloves.ByName[glove.Id] = glove
	Gloves.Index[glove.Id] = index
end
return Gloves
