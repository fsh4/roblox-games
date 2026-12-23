--!strict
export type Badge = { Key: string, Id: number, Animal: string, Color: string, Name: string, Line: string }

return {
	{ Key = "Tail", Id = 3879769936688179, Animal = "Pig", Color = "ff5fa2", Name = "First Tail", Line = "Grab a tail and hold on" },
	{ Key = "Savanna", Id = 3367569826882460, Animal = "Elephant", Color = "f0a63c", Name = "Savanna", Line = "Get dragged 2,500 m" },
	{ Key = "Jungle", Id = 3252693440287218, Animal = "Tiger", Color = "2f9a45", Name = "Jungle", Line = "Get dragged 7,000 m" },
	{ Key = "Snow", Id = 279890353111163, Animal = "Penguin", Color = "74c2ec", Name = "Snow Peaks", Line = "Get dragged 13,500 m" },
	{ Key = "Dino", Id = 3202578473447800, Animal = "TRex", Color = "8d5fd0", Name = "Dino Valley", Line = "Get dragged 22,000 m" },
} :: { Badge }
