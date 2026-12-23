--!strict
export type Item = { Key: string, Id: number, Name: string, Price: number, Line: string, Coins: number?, Minutes: number? }

return {
	Passes = ({
		{ Key = "Grip", Id = 2129977365, Name = "2x Grip", Price = 199, Line = "Hold on twice as long, forever" },
		{ Key = "Coins", Id = 2129549390, Name = "2x Coins", Price = 149, Line = "Every coin counts double, forever" },
		{ Key = "Luck", Id = 2129217549, Name = "Lucky Herd", Price = 249, Line = "Twice the luck on every animal you catch, forever" },
	} :: any) :: { Item },
	Items = ({
		{ Key = "Chance", Id = 3750318979, Name = "Second Chance", Price = 19, Line = "Jump back into the run you just lost" },
		{ Key = "Coins1", Id = 3750319003, Name = "Coin Bag", Price = 29, Coins = 2500, Minutes = 20, Line = "2,500 coins, or 20 minutes of your pen if that is more" },
		{ Key = "Coins2", Id = 3750319021, Name = "Coin Barrel", Price = 99, Coins = 12000, Minutes = 90, Line = "12,000 coins, or 90 minutes of your pen if that is more" },
		{ Key = "Coins3", Id = 3750319045, Name = "Coin Wagon", Price = 399, Coins = 70000, Minutes = 480, Line = "70,000 coins, or 8 hours of your pen if that is more" },
	} :: any) :: { Item },
}
