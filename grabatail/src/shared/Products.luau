--!strict
export type Item = { Key: string, Id: number, Name: string, Price: number, Line: string, Coins: number? }

return {
	Passes = ({
		{ Key = "Grip", Id = 0, Name = "2x Grip", Price = 199, Line = "Hold on twice as long, forever" },
		{ Key = "Coins", Id = 0, Name = "2x Coins", Price = 149, Line = "Every coin counts double, forever" },
		{ Key = "Luck", Id = 0, Name = "Lucky Herd", Price = 249, Line = "Twice as many golden, diamond and rainbow animals" },
	} :: any) :: { Item },
	Items = ({
		{ Key = "Chance", Id = 0, Name = "Second Chance", Price = 19, Line = "Jump back into the run you just lost" },
		{ Key = "Coins1", Id = 0, Name = "Coin Bag", Price = 29, Coins = 2500, Line = "2,500 coins" },
		{ Key = "Coins2", Id = 0, Name = "Coin Barrel", Price = 99, Coins = 12000, Line = "12,000 coins" },
		{ Key = "Coins3", Id = 0, Name = "Coin Wagon", Price = 399, Coins = 70000, Line = "70,000 coins" },
	} :: any) :: { Item },
}
