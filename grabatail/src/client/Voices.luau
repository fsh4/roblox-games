--!strict
export type Voice = { Takes: { string }, Pitch: number }

local function v(takes: string, pitch: number?): Voice
	return { Takes = string.split(takes, " "), Pitch = pitch or 1 }
end

return {
	Chicken = v("Hen2 Hen1 Cluck", 1.05),
	Duck = v("Quack"),
	Pig = v("Pig1 Pig2 Pig3", 1.12),
	Sheep = v("Sheep1 Sheep3 Sheep2"),
	Goat = v("Goat1 Goat2"),
	Cow = v("Moo"),
	Ostrich = v("Honk", 0.8),
	Zebra = v("Bray", 1.08),
	Giraffe = v("Yak", 1.15),
	Lion = v("Lion1 Lion2"),
	Rhino = v("Bull1 Bull2", 0.82),
	Elephant = v("Elephant2 Elephant1", 1.05),
	Capybara = v("Guinea1 Guinea2", 0.92),
	Peacock = v("Peacock1 Peacock2"),
	RedPanda = v("Yelp Yip", 1.2),
	Crocodile = v("Croc", 1.05),
	Gorilla = v("Hoots", 0.95),
	Tiger = v("Tiger1 Tiger2", 1.05),
	Penguin = v("Penguin1 Penguin2", 1.08),
	ArcticFox = v("Yip Yelp", 1.25),
	Moose = v("Yak Moo", 0.8),
	SnowLeopard = v("Cub", 1.05),
	PolarBear = v("Bear", 0.92),
	Mammoth = v("Elephant2 Elephant1", 0.78),
	Raptor = v("Raptor Bird2", 1.05),
	Ankylosaurus = v("Bull2 Grunt", 0.7),
	Stegosaurus = v("Croc", 0.8),
	Triceratops = v("Bull1 Titan", 0.9),
	TRex = v("Rex Titan", 0.95),
	Dragon = v("Titan Lion1", 0.8),
	Unicorn = v("Neigh", 1.18),
	MoonBunny = v("Coo Squeak", 1.15),
	SpaceCat = v("Kitty Meow", 1.05),
	RoboDog = v("Beep"),
	Axolotl = v("Coo", 0.88),
	MoonWolf = v("Wolf Howl"),
	StarWhale = v("Whale Deep"),
	Reindeer = v("Yak Bray", 1.12),
} :: { [string]: Voice }
