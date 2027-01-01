--!strict
export type World = {
	Name: string,
	Show: string,
	From: number,
	Drain: number,
	Coin: number,
	Rocks: number,
	Gravity: number,
	Obstacles: { string },
	Color: string,
	Sky: { [string]: any },
	Dust: string,
	Any: boolean?,
	Lucky: boolean?,
	Rebirth: number?,
	Long: number?,
	Own: boolean?,
	Grow: number?,
}

local list: { World } = {
	{
		Name = "Meadow", Show = "Meadow", From = 0, Drain = 1, Coin = 1, Rocks = 0.8, Gravity = 1, Obstacles = { "ObLog", "ObCrate", "ObStone" }, Color = "5cd62a", Dust = "e9cf9a",
		Sky = { Clock = 14, Expo = 0.06, Ambient = "818181", Outdoor = "8ca0b9", Bright = 1.69, Haze = "50a0eb", Density = 0.2, Tint = "fefcf9", Sat = 0.12 },
	},
	{
		Name = "City", Show = "City", From = 3000, Drain = 3.4, Coin = 1.5, Rocks = 0.95, Gravity = 1, Obstacles = { "ObCone", "ObBin", "ObHydrant" }, Color = "ff7a4a", Dust = "c9ced8",
		Sky = { Clock = 13, Expo = 0.04, Ambient = "80828c", Outdoor = "95a2b8", Bright = 1.69, Haze = "7fb8f0", Density = 0.2, Tint = "fffcf9", Sat = 0.12 },
	},
	{
		Name = "Savanna", Show = "Savanna", From = 6500, Drain = 5.8, Coin = 2, Rocks = 1, Gravity = 1, Obstacles = { "ObRed", "ObLog", "ObRed" }, Color = "ffb02e", Dust = "f0c98a",
		Sky = { Clock = 16, Expo = 0.04, Ambient = "8a7f75", Outdoor = "bdaa94", Bright = 1.69, Haze = "ffb45a", Density = 0.2, Tint = "fffcec", Sat = 0.12 },
	},
	{
		Name = "Jungle", Show = "Jungle", From = 11000, Rebirth = 1, Drain = 32, Coin = 4, Rocks = 1.1, Gravity = 1, Obstacles = { "ObMossLog", "ObStone", "ObMossLog" }, Color = "1fb84a", Dust = "c5a377",
		Sky = { Clock = 12.6, Expo = 0.06, Ambient = "778178", Outdoor = "88bbac", Bright = 1.69, Haze = "4fd6ac", Density = 0.22, Tint = "fefff2", Sat = 0.12 },
	},
	{
		Name = "Reef", Show = "Coral Reef", From = 16500, Rebirth = 2, Drain = 92, Coin = 6, Rocks = 1.05, Gravity = 0.6, Obstacles = { "ObCoral", "ObClam", "ObAnchor" }, Color = "19c3d8", Dust = "bff4ff",
		Sky = { Clock = 12, Expo = 0.06, Ambient = "64889e", Outdoor = "66b4c8", Bright = 1.62, Haze = "1f9fd0", Density = 0.34, Tint = "f2fef9", Sat = 0.14 },
	},
	{
		Name = "Snow", Show = "Snow Peaks", From = 23000, Rebirth = 3, Drain = 320, Coin = 8, Rocks = 1.2, Gravity = 1, Obstacles = { "ObSnow", "ObIce", "ObIce" }, Color = "4fc4ff", Dust = "ffffff",
		Sky = { Clock = 10, Expo = -0.06, Ambient = "848b9b", Outdoor = "8fa7c2", Bright = 1.49, Haze = "8ccaff", Density = 0.2, Tint = "fffdf9", Sat = 0.10 },
	},
	{
		Name = "Dino", Show = "Dino Valley", From = 30500, Rebirth = 4, Drain = 2000, Coin = 15, Rocks = 1.25, Gravity = 1, Obstacles = { "ObBone", "ObLava", "ObLava" }, Color = "a45ae6", Dust = "b99aa0",
		Sky = { Clock = 16.2, Expo = 0.14, Ambient = "7f7797", Outdoor = "ad90cc", Bright = 1.76, Haze = "a45ae6", Density = 0.22, Tint = "fff8f9", Sat = 0.12 },
	},
	{
		Name = "Toy", Show = "Toy Box", From = 39000, Drain = 8000, Coin = 21, Rocks = 1.15, Gravity = 1, Obstacles = { "ObBlock", "ObDomino", "ObJack" }, Color = "ff5fa2", Dust = "ffd9b0",
		Sky = { Clock = 13.4, Expo = 0.06, Ambient = "8c7f86", Outdoor = "c2a594", Bright = 1.69, Haze = "ffb08a", Density = 0.2, Tint = "fffcf0", Sat = 0.14 },
	},
	{
		Name = "Moon", Show = "The Moon", From = 48500, Drain = 30000, Coin = 30, Rocks = 1.1, Gravity = 0.55, Obstacles = { "ObMoon", "ObAlien", "ObMoon" }, Color = "7a86ff", Dust = "d5daea", Lucky = true, Rebirth = 5,
		Sky = { Clock = 9.6, Expo = 0.11, Ambient = "787ea5", Outdoor = "949bd6", Bright = 1.76, Haze = "352c86", Density = 0.12, Tint = "fffaf9", Sat = 0.12 },
	},
	{
		Name = "Myth", Show = "Myth Temple", From = 59000, Drain = 270000, Coin = 60, Rocks = 1.2, Gravity = 0.8, Obstacles = { "ObUrn", "ObPillar", "ObIdol" }, Color = "ffb02a", Dust = "ffe3b0", Any = true, Lucky = true, Rebirth = 6,
		Sky = { Clock = 16.4, Expo = 0.08, Ambient = "8f7c78", Outdoor = "c99a86", Bright = 1.76, Haze = "ff8a5a", Density = 0.2, Tint = "fffaea", Sat = 0.14 },
	},
	{
		Name = "Rift", Show = "Crystal Rift", From = 75000, Drain = 3200000, Coin = 110, Rocks = 1.3, Gravity = 0.85, Obstacles = { "ObShard", "ObGeode", "ObSpire" }, Color = "35e8d0", Dust = "c9f6ff", Rebirth = 7, Long = 25000, Own = true, Grow = 2.1,
		Sky = { Clock = 14.6, Expo = 0.08, Ambient = "7c7cae", Outdoor = "8fc8d6", Bright = 1.76, Haze = "4a5cc8", Density = 0.2, Tint = "fefaf9", Sat = 0.14 },
	},
	{
		Name = "Story", Show = "Storybook", From = 100000, Drain = 20400000, Coin = 180, Rocks = 1.35, Gravity = 0.9, Obstacles = { "ObRubber", "ObPin", "ObBlot" }, Color = "ff8a7a", Dust = "f4e6c4", Rebirth = 8, Long = 30000, Own = true, Grow = 2.2,
		Sky = { Clock = 16.2, Expo = 0.1, Ambient = "a79cae", Outdoor = "ffdcc8", Bright = 1.7, Haze = "ff9f8a", Density = 0.16, Tint = "fffaf4", Sat = 0.14 },
	},
}

local Worlds = { List = list, ByName = {} :: { [string]: World }, Index = {} :: { [string]: number } }
for index, world in list do
	Worlds.ByName[world.Name] = world
	Worlds.Index[world.Name] = index
end

function Worlds.at(s: number): number
	local found = 1
	for index, world in list do
		if s >= world.From then
			found = index
		end
	end
	return found
end

function Worlds.part(s: number): number
	local index = Worlds.at(s)
	local world, after = list[index], list[index + 1]
	return math.clamp((s - world.From) / (if after then after.From - world.From else world.Long or 14000), 0, 1)
end

function Worlds.drain(s: number): number
	local index = Worlds.at(s)
	local world, after = list[index], list[index + 1]
	if not after then
		return world.Drain * (world.Grow or 2.4) ^ ((s - world.From) / 10000)
	end
	local t = (s - world.From) / (after.From - world.From)
	return world.Drain * (after.Drain / world.Drain) ^ t
end

return Worlds
