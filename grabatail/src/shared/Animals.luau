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
	Home: string?,
	Arms: boolean?,
	Pole: boolean?,
	Necks: boolean?,
	Kick: boolean?,
	Key: boolean?,
	Called: number?,
	Wag: boolean?,
	Trick: string?,
	Hidden: boolean?,
	Kind: string,
	Tail: { string },
	Line: string,
	Pitch: number?,
	Rarity: number,
	Income: number,
}

local ranks: { [string]: string } = {
	Common = "Chicken Pig Horse Cat Pigeon Zebra Crocodile Lemur Clownfish Turtle Penguin Raptor WindUpMouse RockingHorse MoonBunny AstroMonkey",
	Uncommon = "Duck Sheep Squirrel Dog Ostrich Giraffe Capybara RedPanda Seahorse Lobster ArcticFox Moose Walrus Triceratops EggThief RubberShark ToyTrain SpaceCat MoonRover",
	Rare = "Goat Skunk Raccoon Rhino Cheetah Peacock Pufferfish PolarBear Ankylosaurus Stegosaurus YoYo RoboDog JellyAlien Basilisk LittleImp QuartzHare GemGecko Teapotamus Chapterjaw Blotopus",
	Epic = "Cow Scarecrow SkaterDog Lion Hippo Gorilla Chameleon ThresherShark SnowLeopard Spinosaurus BalloonDog GameConsole Axolotl Nekomata Griffin Manticore JadeLion PrismFox GlowRam Beanstalker Snipbeak CastleSnail",
	Legendary = "GoldenPoodle Elephant Tiger Mermaid Mammoth TRex Brachiosaurus ClawMachine MoonWolf Kitsune Phoenix Hydra OpalPanther MoonJester Clockoo",
	Mythic = "GarbageKing Kraken Yeti Dragon StarWhale CometFox Reindeer AuroraRay LampMoth",
	Secret = "Unicorn WorldSerpent AmberRaptor Oddle",
	Eternal = "StarStag Unwritten",
}
local rankOf: { [string]: number } = {}
for rank, names in ranks do
	for _, name in string.split(names, " ") do
		rankOf[name] = Rarity.Index[rank]
	end
end
local base: { [string]: number } = { Meadow = 1, City = 3, Savanna = 8, Jungle = 45, Reef = 100, Snow = 220, Dino = 1000, Toy = 2200, Moon = 4500, Myth = 20000, Rift = 60000, Story = 200000, Any = 7 }

local function round(value: number): number
	local step = 10 ^ math.max(0, math.floor(math.log10(value)) - 1)
	return math.floor(value / step + 0.5) * step
end

local kindOf: { [string]: string } = {}
for kind, names in {
	Short = "Pig Sheep Capybara PolarBear Rhino MoonBunny Turtle Hippo Pufferfish Duck Goat Penguin QuartzHare GlowRam Blotopus CastleSnail Teapotamus Clockoo",
	Long = "Giraffe Crocodile SnowLeopard Mammoth TRex Brachiosaurus Lemur Tiger Dragon ThresherShark Basilisk WorldSerpent Hydra Axolotl Cat Cheetah GemGecko OpalPanther AuroraRay AmberRaptor Chapterjaw LampMoth Oddle Beanstalker",
	Fan = "Peacock Pigeon Ostrich Chicken Lobster StarWhale EggThief Kitsune Phoenix Mermaid Spinosaurus PrismFox StarStag Snipbeak Unwritten",
} :: { [string]: string } do
	for _, name in string.split(names, " ") do
		kindOf[name] = kind
	end
end

local function a(name: string, show: string, world: string, speed: number, patience: number, pull: number, bonus: number, rope: number, gait: string, tail: { string }, line: string, extra: { [string]: any }?): Info
	local info: any = { Name = name, Show = show, World = world, Speed = speed, Patience = patience, Pull = pull, Bonus = bonus, Rope = rope, Gait = gait, Tail = tail, Line = line, Rarity = rankOf[name], Income = round(base[world] * Rarity.List[rankOf[name]].Pay) }
	for key, value in extra or {} do
		info[key] = value
	end
	info.Kind = kindOf[name] or "Plain"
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
	a("Horse", "Horse", "Meadow", 58, 13, 0.95, 1, 7, "Gallop", { "4a2b1c", "6b4230" }, "The one you should learn on."),
	a("Squirrel", "Squirrel", "Meadow", 60, 8, 0.85, 1, 6, "Bounce", { "d9702a", "fff0dc" }, "It thinks you are an acorn.", { Hop = 2.4, Sway = 6 }),
	a("Skunk", "Skunk", "Meadow", 52, 7, 0.9, 2, 7, "Trot", { "2b2833", "fbf8f2" }, "Do not make it mad. Really.", { Trick = "Stink" }),
	a("Scarecrow", "Scarecrow", "Meadow", 55, 11, 1.0, 3, 7, "Bounce", { "f0c44e", "c98f2e" }, "It was not supposed to move.", { Hop = 2.2, Pole = true }),
	a("Cat", "Cat", "City", 62, 8, 0.85, 2, 7, "Gallop", { "f29b3c", "cf7422" }, "Always lands on its feet. You too, once.", { Sway = 5, Trick = "Land" }),
	a("Dog", "Dog", "City", 60, 13, 0.9, 2, 6, "Gallop", { "e0a668", "fff4e2" }, "Its tail wags. So do you.", { Sway = 5, Wag = true }),
	a("Pigeon", "Pigeon", "City", 56, 10, 0.8, 2, 6, "Biped", { "8d97ad", "2c3040" }, "Runs until it sees bread.", { Hop = 2, Trick = "Bread" }),
	a("Raccoon", "Raccoon", "City", 60, 9, 0.95, 3, 7, "Gallop", { "8b8c9c", "272631" }, "Every bin is a gift.", { Trick = "Bins" }),
	a("SkaterDog", "Skater Dog", "City", 72, 11, 1.0, 4, 7, "Skate", { "c98f58", "ff4f9a" }, "Do not grab the board.", { Drift = 0.4, Trick = "Tricks" }),
	a("GoldenPoodle", "Golden Poodle", "City", 66, 13, 0.9, 6, 7, "Trot", { "ffd45a", "fff0a8" }, "No photos. Many photos.", { Coins = true }),
	a("GarbageKing", "Garbage King", "City", 64, 14, 1.25, 9, 9, "Biped", { "6f8a5c", "26282c" }, "All your trash belongs to it.", { Smash = true, Arms = true, Trick = "Bins" }),
	a("Cheetah", "Cheetah", "Savanna", 86, 8, 1.05, 4, 8, "Gallop", { "ffc24a", "3a2a22" }, "Five great seconds.", { Trick = "Sprint" }),
	a("Hippo", "Hippo", "Savanna", 58, 12, 1.25, 5, 7, "Trot", { "9a86b8", "6d5a8c" }, "The tail is a propeller. Sorry.", { Smash = true, Wag = true }),
	a("Lemur", "Lemur", "Jungle", 68, 10, 0.85, 6, 8, "Bounce", { "f4f2ee", "2b2a33" }, "Jumps over it. All of it.", { Hop = 2.6, Trick = "Hurdle" }),
	a("Chameleon", "Chameleon", "Jungle", 60, 11, 1.05, 8, 7, "Crawl", { "6fd04a", "ffb03a" }, "You are holding nothing. Maybe.", { Trick = "Blend" }),
	a("Clownfish", "Clownfish", "Reef", 68, 11, 0.85, 7, 6, "Swim", { "ff8426", "fffdf6" }, "Lost. Again.", { Sway = 4 }),
	a("Turtle", "Turtle", "Reef", 58, 16, 1.0, 7, 7, "Swim", { "6cc26a", "459a52" }, "Slowest here. Hardest too.", { Smash = true }),
	a("Seahorse", "Seahorse", "Reef", 66, 11, 0.9, 8, 6, "Swim", { "ffb93a", "e88a1c" }, "A horse. Sort of.", { Hop = 2 }),
	a("Lobster", "Lobster", "Reef", 70, 8, 1.1, 8, 7, "Swim", { "b52f24", "ff9a5e" }, "Both claws are busy. Lucky you.", { Kick = true, Sway = 5 }),
	a("Pufferfish", "Pufferfish", "Reef", 64, 7, 1.1, 9, 6, "Swim", { "ffd84a", "ff9a3c" }, "Round one: small. Round two: not.", { Trick = "Puff" }),
	a("ThresherShark", "Thresher Shark", "Reef", 78, 8, 1.25, 10, 10, "Swim", { "4f6a9a", "d9e6ff" }, "The tail does all the work.", { Trick = "Whip" }),
	a("Mermaid", "Mermaid", "Reef", 72, 14, 0.95, 12, 8, "Swim", { "1fc4b2", "ff7ac6" }, "Her song brings the whole reef.", { Kick = true, Arms = true, Coins = true, Trick = "Song" }),
	a("Kraken", "Kraken Jr.", "Reef", 68, 12, 1.4, 15, 11, "Swim", { "4a349c", "ff6fb0" }, "Only eight arms. Still growing.", { Smash = true, Arms = true, Trick = "Ink" }),
	a("Walrus", "Walrus", "Snow", 64, 14, 1.2, 10, 7, "Flop", { "a8735c", "33232a" }, "Give it ice and get out of the way.", { Smash = true, Drift = 0.45 }),
	a("Yeti", "Yeti", "Snow", 70, 11, 1.4, 16, 8, "Biped", { "f4fbff", "6fb7ea" }, "Nobody has a sharp photo of it.", { Smash = true, Arms = true, Hop = 1.8 }),
	a("EggThief", "Egg Thief", "Dino", 88, 9, 1.05, 16, 7, "Biped", { "b45ccf", "ffd84a" }, "Not its egg. Not yours either.", { Trick = "Egg" }),
	a("Spinosaurus", "Spinosaurus", "Dino", 76, 9, 1.45, 19, 11, "Biped", { "2f9e8c", "ff8a3c" }, "Half boat, half problem.", { Smash = true }),
	a("Brachiosaurus", "Brachiosaurus", "Dino", 60, 18, 1.5, 22, 14, "Trot", { "7fb84e", "3f6f2c" }, "The tail arrives a minute later.", { Smash = true }),
	a("WindUpMouse", "Wind Up Mouse", "Toy", 82, 9, 1.0, 21, 7, "Roll", { "ff9ab0", "ffc2d0" }, "Runs until the key stops.", { Sway = 6, Key = true, Trick = "Key" }),
	a("RockingHorse", "Rocking Horse", "Toy", 80, 12, 1.05, 21, 7, "Rock", { "e2453e", "ffd23c" }, "Going nowhere, very fast.", { Hop = 1.8 }),
	a("RubberShark", "Rubber Shark", "Toy", 84, 10, 1.1, 22, 8, "Swim", { "5cc0f0", "2f94d0" }, "Squeaks when you hold on.", { Hop = 2.2, Trick = "Squeak" }),
	a("ToyTrain", "Toy Train", "Toy", 80, 16, 1.2, 23, 9, "Roll", { "c5cfe4", "4fc46a" }, "You are the last wagon.", { Smash = true }),
	a("YoYo", "Yo-Yo", "Toy", 86, 9, 1.15, 24, 10, "Roll", { "fff4fb", "4fd2ff" }, "It goes. It comes back.", { Trick = "Yo" }),
	a("BalloonDog", "Balloon Dog", "Toy", 82, 8, 0.8, 26, 7, "Bounce", { "ff4fa6", "ffd6ec" }, "Do not squeeze.", { Hop = 2.6, Trick = "Float" }),
	a("GameConsole", "Game Console", "Toy", 84, 12, 1.2, 27, 9, "Biped", { "1f2233", "ffd23c" }, "Never pull out the cable.", { Arms = true, Coins = true }),
	a("ClawMachine", "Claw Machine", "Toy", 80, 13, 1.35, 31, 9, "Biped", { "c5cfe4", "ff4fa0" }, "For once, the claw has you.", { Smash = true, Arms = true, Trick = "Claw" }),
	a("AstroMonkey", "Astro Monkey", "Moon", 86, 10, 1.0, 26, 8, "Biped", { "f2f4fb", "ff7a3d" }, "That is its air hose. Easy.", { Hop = 2.8, Arms = true }),
	a("MoonRover", "Moon Rover", "Moon", 82, 999, 1.1, 27, 8, "Roll", { "ffffff", "ff5a4a" }, "Still sending photos home."),
	a("JellyAlien", "Jelly Alien", "Moon", 80, 10, 1.05, 30, 7, "Bounce", { "6df0a4", "b06bff" }, "Pull harder and there are two.", { Hop = 2.2, Trick = "Split" }),
	a("CometFox", "Comet Fox", "Moon", 98, 8, 1.35, 42, 9, "Gallop", { "2c3a86", "4fd2ff" }, "Make a wish. Then hold on.", { Coins = true, Trick = "Comet" }),
	a("LittleImp", "Little Imp", "Myth", 90, 7, 1.1, 46, 8, "Biped", { "ea4438", "ffb03a" }, "Small. Loud. Yours now.", { Sway = 9 }),
	a("Basilisk", "Basilisk", "Myth", 88, 9, 1.35, 46, 11, "Slither", { "5fa04a", "ffe03d" }, "Look at the tail. Only the tail.", { Trick = "Stone", Sway = 6 }),
	a("Nekomata", "Nekomata", "Myth", 96, 8, 1.2, 52, 8, "Gallop", { "35304a", "ff7a3d" }, "Two tails. Pick one.", { Hop = 2.2, Trick = "Land" }),
	a("Griffin", "Griffin", "Myth", 94, 10, 1.4, 54, 9, "Gallop", { "e0a94a", "8a5a30" }, "Runs first. Then it remembers the wings.", { Trick = "Glide" }),
	a("Manticore", "Manticore", "Myth", 92, 7, 1.5, 55, 10, "Gallop", { "8a3fae", "c94fd8" }, "Wrong end. Very wrong end.", { Smash = true }),
	a("JadeLion", "Jade Lion", "Myth", 88, 15, 1.45, 56, 8, "Gallop", { "4fd0a2", "ffcf3a" }, "It stood still for a thousand years.", { Smash = true }),
	a("Kitsune", "Kitsune", "Myth", 100, 10, 1.3, 66, 9, "Gallop", { "fff8f0", "ff8f45" }, "Nine tails. You found the right one.", { Hop = 2, Coins = true }),
	a("Phoenix", "Phoenix", "Myth", 98, 11, 1.4, 70, 11, "Fly", { "f0432e", "ffd83c" }, "Falls once. Gets up burning.", { Fly = 10, Trick = "Rebirth" }),
	a("Hydra", "Hydra", "Myth", 86, 13, 1.65, 72, 12, "Trot", { "45a862", "b8f56a" }, "Three heads. None agree where to go.", { Smash = true, Necks = true, Sway = 7 }),
	a("WorldSerpent", "World Serpent", "Myth", 92, 16, 1.6, 120, 14, "Slither", { "2f8c9c", "ffd23c" }, "It goes around the world. Now so do you.", { Smash = true, Coins = true, Rare = true, Home = "Myth" }),
	a("QuartzHare", "Quartz Hare", "Rift", 98, 9, 1.05, 74, 7, "Bounce", { "ffffff", "ff9be0" }, "Ears made of glass. Feet made of springs.", { Hop = 2.6 }),
	a("GemGecko", "Gem Gecko", "Rift", 94, 11, 1.1, 74, 9, "Crawl", { "2fd0b4", "ffcf4a" }, "It licks its own eyes. Try not to look.", { Sway = 9 }),
	a("PrismFox", "Prism Fox", "Rift", 106, 8, 1.2, 84, 9, "Gallop", { "ff8a4a", "8ff7e8" }, "Turns light into trouble.", { Sway = 6, Coins = true }),
	a("GlowRam", "Glow Ram", "Rift", 92, 13, 1.45, 88, 8, "Gallop", { "f2eefc", "35e8d0" }, "The horns light up right before the bang.", { Smash = true }),
	a("OpalPanther", "Opal Panther", "Rift", 112, 9, 1.4, 110, 10, "Gallop", { "2c2654", "8ff7e8" }, "You only see it when it wants you to.", { Hop = 2.4, Rare = true, Called = 1 / 60, Home = "Rift" }),
	a("AuroraRay", "Aurora Ray", "Rift", 104, 13, 1.45, 135, 12, "Fly", { "4a3fb0", "6ff0c8" }, "It drags the northern lights behind it.", { Fly = 9, Rare = true, Called = 1 / 200, Home = "Rift" }),
	a("AmberRaptor", "Amber Raptor", "Rift", 110, 12, 1.5, 180, 11, "Biped", { "ffb02e", "4a2a5c" }, "It roars once. The road goes back in time.", { Smash = true, Arms = true, Rare = true, Called = 1 / 600, Home = "Rift", Trick = "Roar" }),
	a("StarStag", "Star Stag", "Rift", 108, 18, 1.55, 320, 11, "Gallop", { "3a3c8c", "ffe9a8" }, "Older than the road. It let you hold on.", { Smash = true, Coins = true, Hop = 2.2, Rare = true, Called = 1 / 20000, Home = "Rift" }),
	a("Chapterjaw", "Chapterjaw", "Story", 104, 10, 1.15, 110, 8, "Trot", { "7a3fd0", "f4e6c4" }, "It reads you first.", { Sway = 7 }),
	a("Blotopus", "Blotopus", "Story", 98, 12, 1.15, 110, 8, "Bounce", { "4a2aa8", "1fb6b0" }, "Half octopus, half spilled ink.", { Hop = 2.2 }),
	a("Snipbeak", "Snipbeak", "Story", 112, 8, 1.3, 126, 8, "Gallop", { "1f9f8c", "ffc93a" }, "Cuts corners. And everything else.", { Sway = 6, Coins = true }),
	a("CastleSnail", "Castle Snail", "Story", 92, 16, 1.55, 132, 9, "Crawl", { "a9e07a", "ecd9b0" }, "Everyone on board is moving house.", { Smash = true }),
	a("Teapotamus", "Teapotamus", "Story", 94, 15, 1.4, 128, 9, "Trot", { "fdf6f2", "4a86f0" }, "Half hippo, half teapot. Fully steamed.", { Sway = 5 }),
	a("Beanstalker", "Beanstalker", "Story", 108, 9, 1.5, 120, 8, "Trot", { "46b84a", "ffd23a" }, "Its neck went up for a look and came back with a face.", { Sway = 8 }),
	a("Clockoo", "Clockoo", "Story", 114, 9, 1.5, 160, 9, "Bounce", { "a8603a", "e2483f" }, "Right twice a day. Loud twelve times.", { Hop = 2.2, Rare = true, Called = 1 / 63, Home = "Story" }),
	a("MoonJester", "Moon Jester", "Story", 116, 9, 1.45, 165, 9, "Bounce", { "26328a", "ffc93a" }, "It laughs at night. Only at night.", { Hop = 2.6, Rare = true, Called = 1 / 50, Home = "Story" }),
	a("LampMoth", "Lamp Moth", "Story", 108, 14, 1.5, 200, 11, "Fly", { "1f8f86", "ffd98c" }, "The lamp learned to fly and left.", { Fly = 9, Rare = true, Called = 1 / 84, Home = "Story" }),
	a("Oddle", "Oddle", "Story", 118, 11, 1.6, 270, 9, "Bounce", { "ff8fd0", "5ab8ff" }, "Somebody drew it on a bad day.", { Hop = 2.4, Coins = true, Rare = true, Called = 1 / 500, Home = "Story" }),
	a("Unwritten", "The Unwritten", "Story", 112, 20, 1.65, 480, 12, "Gallop", { "ffffff", "ff9ad0" }, "The last page was never empty. It was waiting.", { Smash = true, Coins = true, Hop = 2, Rare = true, Called = 1 / 60, Home = "Story" }),
}

-- the gift that only an admin can hand out: known by name, never part of the list that rolls, shops and books read
local SECRET = 999
rankOf.Mystery = 1
local secret: Info = a("Mystery", "???", "Any", 90, 10, 1, 0, 8, "Roll", { "3a2466", "ff7fe0" }, "It looks back.", { Hidden = true })
secret.Income = 1

local Animals = { List = list, Secret = secret, ByName = {} :: { [string]: Info }, Index = {} :: { [string]: number } }
for index, info in list do
	Animals.ByName[info.Name] = info
	Animals.Index[info.Name] = index
end
Animals.ByName[secret.Name], Animals.Index[secret.Name] = secret, SECRET

function Animals.at(index: number): Info?
	return if index == SECRET then secret else list[index]
end

function Animals.hidden(name: string): boolean
	return name == secret.Name
end

Animals.Variants = {
	{ Id = "N", Suffix = "", Name = "", Power = 1, Coins = 1, Pay = 1, Odds = 0, Color = "ffffff" },
	{ Id = "G", Suffix = "_G", Name = "Golden", Power = 2, Coins = 5, Pay = 3, Odds = 1 / 25, Color = "ffcf2e" },
	{ Id = "D", Suffix = "_D", Name = "Diamond", Power = 4, Coins = 15, Pay = 8, Odds = 1 / 150, Color = "6fdcff" },
	{ Id = "R", Suffix = "_R", Name = "Rainbow", Power = 8, Coins = 50, Pay = 25, Odds = 1 / 800, Color = "ff7fe0" },
	{ Id = "C", Suffix = "_C", Name = "Candy", Power = 3, Coins = 8, Pay = 5, Odds = 1 / 70, Color = "ff8fc6" },
	{ Id = "L", Suffix = "_L", Name = "Lava", Power = 6, Coins = 25, Pay = 14, Odds = 1 / 400, Color = "ff6a1f" },
	{ Id = "X", Suffix = "_X", Name = "Galaxy", Power = 14, Coins = 120, Pay = 100, Odds = 1 / 8000, Color = "9a6bff" },
	{ Id = "T", Suffix = "_T", Name = "Toxic", Power = 5, Coins = 20, Pay = 11, Odds = 1 / 250, Color = "7dff2a" },
	{ Id = "S", Suffix = "_S", Name = "Shocked", Power = 10, Coins = 65, Pay = 35, Odds = 1 / 1500, Color = "ffd21f" },
	{ Id = "Y", Suffix = "_Y", Name = "Yin Yang", Power = 12, Coins = 85, Pay = 55, Odds = 1 / 4000, Color = "dfe4f2" },
	{ Id = "V", Suffix = "_V", Name = "Void", Power = 20, Coins = 200, Pay = 180, Odds = 1 / 25000, Color = "c04bff" },
}
Animals.Ladder = { 1, 2, 5, 3, 8, 6, 4, 9, 10, 7, 11 }
Animals.Step = {} :: { [number]: number }
for step, variant in Animals.Ladder do
	Animals.Step[variant] = step
end

function Animals.better(a: number, b: number): number
	return if Animals.Step[a] >= Animals.Step[b] then a else b
end

function Animals.rush(variant: number): number
	local step = Animals.Step[variant]
	return if step >= Animals.Step[7] then 2 elseif step >= Animals.Step[4] then 1 else 0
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
