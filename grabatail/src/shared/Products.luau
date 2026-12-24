--!strict
export type Item = { Key: string, Id: number, Name: string, Price: number, Line: string, Coins: number?, Minutes: number?, Icon: string?, Paint: string? }

return {
	Passes = ({
		{ Key = "Vip", Id = 2130098033, Name = "VIP", Price = 299, Line = "Gold name, +20% coins, 2x Daily Gift and a free jump every day", Icon = "Crown", Paint = "Yellow" },
		{ Key = "Luck", Id = 2129217549, Name = "Lucky Herd", Price = 249, Line = "Twice the luck on every animal you catch, forever", Icon = "PassLuck", Paint = "Teal" },
		{ Key = "Trailer", Id = 2130626227, Name = "Big Trailer", Price = 199, Line = "Bring one more animal home from every ride", Icon = "Trolley", Paint = "Red" },
		{ Key = "Grip", Id = 2129977365, Name = "2x Grip", Price = 199, Line = "Hold on twice as long, forever", Icon = "PassGrip", Paint = "Orange" },
		{ Key = "Coins", Id = 2129549390, Name = "2x Coins", Price = 149, Line = "Every coin counts double, forever", Icon = "PassCoins", Paint = "Lime" },
		{ Key = "Auto", Id = 2133200718, Name = "Auto Train", Price = 129, Line = "Pull ups at full speed, no tapping, as long as you like", Icon = "Dumbbell", Paint = "Blue" },
		{ Key = "Night", Id = 2133360262, Name = "Night Shift", Price = 99, Line = "Your pen earns 2x while you are away, up to 12 hours", Icon = "Clock", Paint = "Purple" },
	} :: any) :: { Item },
	Items = ({
		{ Key = "Chance", Id = 3750318979, Name = "Second Chance", Price = 19, Line = "Jump back into the run you just lost" },
		{ Key = "Coins1", Id = 3750319003, Name = "Coin Bag", Price = 29, Coins = 2500, Minutes = 20, Line = "2,500 coins, or 20 minutes of your pen if that is more" },
		{ Key = "Coins2", Id = 3750319021, Name = "Coin Barrel", Price = 99, Coins = 12000, Minutes = 90, Line = "12,000 coins, or 90 minutes of your pen if that is more" },
		{ Key = "Coins3", Id = 3750319045, Name = "Coin Wagon", Price = 399, Coins = 70000, Minutes = 480, Line = "70,000 coins, or 8 hours of your pen if that is more" },
	} :: any) :: { Item },
}
