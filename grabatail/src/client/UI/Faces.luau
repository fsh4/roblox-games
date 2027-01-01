--!strict
export type Face = { Pet: string, Paint: string }

local Faces: { [string]: Face } = {
	Meadow = { Pet = "Pig", Paint = "Lime" },
	Savanna = { Pet = "Lion", Paint = "Orange" },
	Jungle = { Pet = "Tiger", Paint = "Teal" },
	Snow = { Pet = "Penguin", Paint = "Blue" },
	Dino = { Pet = "TRex", Paint = "Purple" },
	City = { Pet = "SkaterDog", Paint = "Grey" },
	Reef = { Pet = "Clownfish", Paint = "Teal" },
	Toy = { Pet = "YoYo", Paint = "Pink" },
	Moon = { Pet = "StarWhale", Paint = "Dark" },
	Myth = { Pet = "Phoenix", Paint = "Red" },
	Rift = { Pet = "PrismFox", Paint = "Teal" },
	Story = { Pet = "Oddle", Paint = "Pink" },
}

return Faces
