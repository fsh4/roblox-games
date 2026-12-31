--!strict
export type Rank = { Name: string, Weight: number, Pay: number, Top: string, Low: string, Dark: string }

local list: { Rank } = {
	{ Name = "Common", Weight = 52, Pay = 1, Top = "e6ebf2", Low = "a3adbd", Dark = "4b5262" },
	{ Name = "Uncommon", Weight = 28, Pay = 1.8, Top = "91fc74", Low = "37b836", Dark = "175c1c" },
	{ Name = "Rare", Weight = 13, Pay = 3.5, Top = "73c4fe", Low = "225fe7", Dark = "123478" },
	{ Name = "Epic", Weight = 5, Pay = 8, Top = "d88bff", Low = "8a2fe6", Dark = "461578" },
	{ Name = "Legendary", Weight = 1.5, Pay = 22, Top = "ffe36b", Low = "f29a00", Dark = "7a4300" },
	{ Name = "Mythic", Weight = 0.3, Pay = 70, Top = "ff7fc0", Low = "e0135e", Dark = "75082f" },
	{ Name = "Secret", Weight = 0, Pay = 220, Top = "ffffff", Low = "7ff0ff", Dark = "1d4a66" },
	{ Name = "Eternal", Weight = 0, Pay = 800, Top = "fff3c4", Low = "ff7a3c", Dark = "5a1230" },
}

local Rarity = { List = list, Hidden = { Name = "???", Weight = 0, Pay = 1, Top = "ffb3f2", Low = "6a35d9", Dark = "1f1038" } :: Rank, Index = {} :: { [string]: number } }
for index, rank in list do
	Rarity.Index[rank.Name] = index
end
return Rarity
