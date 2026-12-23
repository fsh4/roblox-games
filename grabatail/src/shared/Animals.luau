--!strict
local Rarity = require(script.Parent.Rarity)

export type Info = {
	Name: string,
	Show: string,
	World: string,
	Speed: number,
	Patience: number,
	Pull: number,
	Bonus: number,
	Rope: number,
	Gait: string,
	Sway: number?,
	Hop: number?,
	Smash: boolean?,
	Fly: number?,
	Drift: number?,
	Coins: boolean?,
	Rare: boolean?,
	Season: boolean?,
	Tail: { string },
	Line: string,
	Pitch: number?,
	Rarity: number,
	Income: number,
}

local ranks: { [string]: string } = {
	Common = "Chicken Pig Zebra Crocodile Penguin Raptor MoonBunny",
	Uncommon = "Duck Sheep Ostrich Giraffe Capybara RedPanda ArcticFox Moose Triceratops SpaceCat",
	Rare = "Goat Rhino Peacock PolarBear Ankylosaurus Stegosaurus RoboDog",
	Epic = "Cow Lion Gorilla SnowLeopard Axolotl",
	Legendary = "Elephant Tiger Mammoth TRex MoonWolf",
	Mythic = "Dragon StarWhale Reindeer",
	Secret = "Unicorn",
}
local rankOf: { [string]: number } = {}
for rank, names in ranks do
	for _, name in string.split(names, " ") do
		rankOf[name] = Rarity.Index[rank]
	end
end
local base: { [string]: number } = { Meadow = 1, Savanna = 8, Jungle = 45, Snow = 220, Dino = 1000, Moon = 4500, Any = 7 }

local function round(value: number): number
	local step = 10 ^ math.max(0, math.floor(math.log10(value)) - 1)
	return math.floor(value / step + 0.5) * step
end

local function a(name: string, show: string, world: string, speed: number, patience: number, pull: number, bonus: number, rope: number, gait: string, tail: { string }, line: string, extra: { [string]: any }?): Info
	local info: any = { Name = name, Show = show, World = world, Speed = speed, Patience = patience, Pull = pull, Bonus = bonus, Rope = rope, Gait = gait, Tail = tail, Line = line, Rarity = rankOf[name], Income = round(base[world] * Rarity.List[rankOf[name]].Pay) }
	for key, value in extra or {} do
		info[key] = value
	end
	return info
end

local list: { Info } = {
	a("Chicken", "Chicken", "Meadow", 50, 9, 0.8, 1, 6, "Biped", { "f4f4f8", "ff5f5f" }, "Flaps a lot. Goes nowhere.", { Hop = 2.6 }),
	a("Duck", "Duck", "Meadow", 51, 10, 0.75, 1, 6, "Biped", { "ffd23c", "ff8a2a" }, "Waddles at full speed.", { Sway = 4 }),
	a("Pig", "Pig", "Meadow", 53, 10, 0.95, 1, 6, "Trot", { "ff9db5", "f27f9d" }, "Zigzags for no reason.", { Sway = 7 }),
	a("Sheep", "Sheep", "Meadow", 51, 11, 0.9, 1, 6, "Bounce", { "fff8ec", "e8dcc8" }, "Basically a trampoline.", { Hop = 1.6 }),
	a("Goat", "Goat", "Meadow", 57, 8, 1.1, 2, 6, "Gallop", { "e9e2d6", "8a6a4c" }, "Breaks everything in its way.", { Smash = true }),
	a("Cow", "Cow", "Meadow", 50, 14, 1.0, 2, 7, "Trot", { "fdf6ec", "3b3440" }, "Takes a long time to get mad."),
	a("Ostrich", "Ostrich", "Savanna", 72, 7, 1.0, 3, 6, "Biped", { "f4f0f0", "3c3644" }, "Fast legs, short temper."),
	a("Zebra", "Zebra", "Savanna", 66, 9, 1.0, 3, 7, "Gallop", { "f7f4ee", "2c2834" }, "Runs in curves.", { Sway = 6 }),
	a("Giraffe", "Giraffe", "Savanna", 60, 12, 1.1, 4, 9, "Lope", { "f2b84b", "6b4030" }, "Very long. Very calm.", { Sway = 4 }),
	a("Lion", "Lion", "Savanna", 70, 7, 1.25, 5, 7, "Gallop", { "f0b04a", "8a4a26" }, "Do not pull too hard."),
	a("Rhino", "Rhino", "Savanna", 62, 10, 1.2, 5, 7, "Trot", { "9aa3b2", "6c7486" }, "A tank with a tail.", { Smash = true }),
	a("Elephant", "Elephant", "Savanna", 56, 15, 1.3, 6, 9, "Lope", { "93a7c4", "5d6f8c" }, "Nothing stops it.", { Smash = true }),
	a("Capybara", "Capybara", "Jungle", 58, 999, 0.75, 6, 6, "Trot", { "b07a4c", "8a5a36" }, "Never gets mad. Ever."),
	a("Peacock", "Peacock", "Jungle", 62, 9, 0.9, 7, 7, "Biped", { "2fae6e", "ffcf3a" }, "You grabbed the pretty part."),
	a("RedPanda", "Red Panda", "Jungle", 66, 10, 0.9, 7, 6, "Gallop", { "d9622b", "f3d9b8" }, "Fluffy. Furious.", { Sway = 5 }),
	a("Crocodile", "Crocodile", "Jungle", 64, 8, 1.3, 7, 8, "Crawl", { "5fae5a", "3f7f46" }, "The tail fights back.", { Sway = 9 }),
	a("Gorilla", "Gorilla", "Jungle", 66, 9, 1.25, 8, 7, "Bounce", { "4b4a5c", "7c7b90" }, "Yes, this one has a tail.", { Smash = true, Hop = 1.8 }),
	a("Tiger", "Tiger", "Jungle", 78, 7, 1.3, 9, 7, "Gallop", { "ff9a3c", "2f2830" }, "One long jump after another.", { Hop = 2.2 }),
	a("Penguin", "Penguin", "Snow", 64, 11, 0.85, 9, 6, "Slide", { "2f3650", "f6f8ff" }, "Slides on its belly.", { Drift = 0.45 }),
	a("ArcticFox", "Arctic Fox", "Snow", 80, 8, 0.95, 10, 6, "Gallop", { "ffffff", "cfe4f7" }, "Small, quick, fluffy.", { Sway = 5 }),
	a("Moose", "Moose", "Snow", 70, 10, 1.25, 11, 8, "Lope", { "7a5238", "e9d6b8" }, "Antlers first.", { Smash = true }),
	a("SnowLeopard", "Snow Leopard", "Snow", 84, 7, 1.2, 12, 7, "Gallop", { "e4e8ee", "4b5262" }, "Longest tail in the snow.", { Hop = 2.4 }),
	a("PolarBear", "Polar Bear", "Snow", 68, 9, 1.35, 12, 8, "Gallop", { "ffffff", "dfe9f5" }, "Looks soft. Is not."),
	a("Mammoth", "Mammoth", "Snow", 60, 15, 1.45, 14, 10, "Lope", { "8a5434", "6a3d26" }, "The road moves for it.", { Smash = true }),
	a("Raptor", "Raptor", "Dino", 88, 7, 1.2, 15, 7, "Biped", { "4fb7a4", "ff8a3c" }, "Faster than your plan.", { Hop = 1.4 }),
	a("Ankylosaurus", "Ankylosaurus", "Dino", 62, 14, 1.45, 16, 9, "Trot", { "c98f4e", "7f8f4c" }, "That is a hammer, not a tail.", { Smash = true }),
	a("Stegosaurus", "Stegosaurus", "Dino", 66, 13, 1.35, 17, 9, "Lope", { "7fb84a", "ff8a3c" }, "Mind the spikes.", { Smash = true }),
	a("Triceratops", "Triceratops", "Dino", 68, 12, 1.4, 17, 9, "Trot", { "8a72d8", "5d46a8" }, "Three horns, no brakes.", { Smash = true }),
	a("TRex", "T-Rex", "Dino", 78, 7, 1.6, 20, 11, "Biped", { "d9583f", "8a2f25" }, "Tiny arms. It cannot reach you.", { Smash = true }),
	a("Dragon", "Dragon", "Dino", 84, 9, 1.5, 25, 11, "Fly", { "3f6bff", "ffc53a" }, "It flies. You fly too.", { Fly = 10 }),
	a("Unicorn", "Unicorn", "Any", 82, 14, 0.7, 40, 7, "Gallop", { "ff8fd0", "8fd8ff" }, "Nobody will believe you.", { Coins = true, Rare = true }),
	a("MoonBunny", "Moon Bunny", "Moon", 84, 9, 1.0, 26, 7, "Bounce", { "ffffff", "ffd257" }, "One hop, half a mile.", { Hop = 2.6 }),
	a("SpaceCat", "Space Cat", "Moon", 88, 8, 1.1, 27, 7, "Gallop", { "f9a343", "d6722a" }, "Lands on its feet. Eventually.", { Sway = 6 }),
	a("RoboDog", "Robo Dog", "Moon", 82, 12, 1.2, 29, 7, "Trot", { "d3dceb", "4a5672" }, "Good boy. Version 2.0.", { Smash = true }),
	a("Axolotl", "Axolotl", "Moon", 80, 11, 1.2, 31, 8, "Crawl", { "ffa8c6", "d1489a" }, "Always smiling. Never slowing.", { Sway = 8 }),
	a("MoonWolf", "Moon Wolf", "Moon", 94, 7, 1.4, 34, 8, "Gallop", { "56619c", "ffe27a" }, "The moon howls back.", { Hop = 2 }),
	a("StarWhale", "Star Whale", "Moon", 86, 12, 1.5, 40, 12, "Fly", { "5a55de", "ffe27a" }, "It swims through the stars.", { Fly = 10 }),
	a("Reindeer", "Reindeer", "Any", 76, 12, 0.85, 22, 7, "Lope", { "a9713f", "f6e6cb" }, "Late for work. Take the sleigh.", { Hop = 1.6, Rare = true, Season = true }),
}

local Animals = { List = list, ByName = {} :: { [string]: Info }, Index = {} :: { [string]: number } }
for index, info in list do
	Animals.ByName[info.Name] = info
	Animals.Index[info.Name] = index
end

Animals.Variants = {
	{ Id = "N", Suffix = "", Name = "", Power = 1, Coins = 1, Pay = 1, Odds = 0, Color = "ffffff" },
	{ Id = "G", Suffix = "_G", Name = "Golden", Power = 2, Coins = 5, Pay = 3, Odds = 1 / 25, Color = "ffcf2e" },
	{ Id = "D", Suffix = "_D", Name = "Diamond", Power = 4, Coins = 15, Pay = 8, Odds = 1 / 120, Color = "6fdcff" },
	{ Id = "R", Suffix = "_R", Name = "Rainbow", Power = 8, Coins = 50, Pay = 25, Odds = 1 / 600, Color = "ff7fe0" },
	{ Id = "C", Suffix = "_C", Name = "Candy", Power = 3, Coins = 8, Pay = 5, Odds = 1 / 60, Color = "ff8fc6" },
	{ Id = "L", Suffix = "_L", Name = "Lava", Power = 6, Coins = 25, Pay = 14, Odds = 1 / 300, Color = "ff6a1f" },
	{ Id = "X", Suffix = "_X", Name = "Galaxy", Power = 14, Coins = 120, Pay = 100, Odds = 1 / 6000, Color = "9a6bff" },
}
Animals.Ladder = { 1, 2, 5, 3, 6, 4, 7 }
Animals.Step = {} :: { [number]: number }
for step, variant in Animals.Ladder do
	Animals.Step[variant] = step
end

function Animals.better(a: number, b: number): number
	return if Animals.Step[a] >= Animals.Step[b] then a else b
end

function Animals.rush(name: string, variant: number): number
	local step = Animals.Step[variant]
	return if step >= Animals.Step[4] then 2 elseif step >= Animals.Step[3] or Animals.ByName[name].Rarity >= 6 then 1 else 0
end

function Animals.title(name: string, variant: number): string
	local info = Animals.ByName[name]
	local kind = Animals.Variants[variant]
	return if variant > 1 then kind.Name .. " " .. info.Show else info.Show
end

function Animals.bonus(name: string, variant: number): number
	return Animals.ByName[name].Bonus * Animals.Variants[variant].Power
end

return Animals
