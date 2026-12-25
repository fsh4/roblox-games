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
		Sky = { Clock = 14, Expo = 0.08, Ambient = "818181", Outdoor = "8ca0b9", Bright = 1.3, Haze = "50a0eb", Density = 0.2, Tint = "f6faff", Sat = 0.12 },
	},
	{
		Name = "City", Show = "City", From = 3000, Drain = 3.4, Coin = 1.5, Rocks = 0.95, Gravity = 1, Obstacles = { "ObCone", "ObBin", "ObHydrant" }, Color = "ff7a4a", Dust = "c9ced8",
		Sky = { Clock = 13, Expo = 0.06, Ambient = "80828c", Outdoor = "95a2b8", Bright = 1.3, Haze = "7fb8f0", Density = 0.2, Tint = "fbfaff", Sat = 0.12 },
	},
	{
		Name = "Savanna", Show = "Savanna", From = 6500, Drain = 5.8, Coin = 2, Rocks = 1, Gravity = 1, Obstacles = { "ObRed", "ObLog", "ObRed" }, Color = "ffb02e", Dust = "f0c98a",
		Sky = { Clock = 16, Expo = 0.06, Ambient = "8a7f75", Outdoor = "bdaa94", Bright = 1.3, Haze = "ffb45a", Density = 0.2, Tint = "fffaf2", Sat = 0.12 },
	},
	{
		Name = "Jungle", Show = "Jungle", From = 11000, Drain = 32, Coin = 4, Rocks = 1.1, Gravity = 1, Obstacles = { "ObMossLog", "ObStone", "ObMossLog" }, Color = "1fb84a", Dust = "c5a377",
		Sky = { Clock = 12.6, Expo = 0.08, Ambient = "778178", Outdoor = "88bbac", Bright = 1.3, Haze = "4fd6ac", Density = 0.22, Tint = "f6fff8", Sat = 0.12 },
	},
	{
		Name = "Reef", Show = "Coral Reef", From = 16500, Drain = 92, Coin = 6, Rocks = 1.05, Gravity = 0.6, Obstacles = { "ObCoral", "ObClam", "ObAnchor" }, Color = "19c3d8", Dust = "bff4ff",
		Sky = { Clock = 12, Expo = 0.08, Ambient = "64889e", Outdoor = "66b4c8", Bright = 1.25, Haze = "1f9fd0", Density = 0.34, Tint = "eafcff", Sat = 0.14 },
	},
	{
		Name = "Snow", Show = "Snow Peaks", From = 23000, Drain = 260, Coin = 8, Rocks = 1.2, Gravity = 1, Obstacles = { "ObSnow", "ObIce", "ObIce" }, Color = "4fc4ff", Dust = "ffffff",
		Sky = { Clock = 10, Expo = -0.04, Ambient = "848b9b", Outdoor = "8fa7c2", Bright = 1.15, Haze = "8ccaff", Density = 0.2, Tint = "f8fbff", Sat = 0.10 },
	},
	{
		Name = "Dino", Show = "Dino Valley", From = 30500, Drain = 1800, Coin = 15, Rocks = 1.25, Gravity = 1, Obstacles = { "ObBone", "ObLava", "ObLava" }, Color = "a45ae6", Dust = "b99aa0",
		Sky = { Clock = 16.2, Expo = 0.16, Ambient = "7f7797", Outdoor = "ad90cc", Bright = 1.35, Haze = "a45ae6", Density = 0.22, Tint = "fdf6ff", Sat = 0.12 },
	},
	{
		Name = "Toy", Show = "Toy Box", From = 39000, Drain = 5600, Coin = 21, Rocks = 1.15, Gravity = 1, Obstacles = { "ObBlock", "ObDomino", "ObJack" }, Color = "ff5fa2", Dust = "ffd9b0",
		Sky = { Clock = 13.4, Expo = 0.08, Ambient = "8c7f86", Outdoor = "c2a594", Bright = 1.3, Haze = "ffb08a", Density = 0.2, Tint = "fffaf6", Sat = 0.14 },
	},
	{
		Name = "Moon", Show = "The Moon", From = 48500, Drain = 14000, Coin = 30, Rocks = 1.1, Gravity = 0.55, Obstacles = { "ObMoon", "ObAlien", "ObMoon" }, Color = "7a86ff", Dust = "d5daea", Lucky = true, Rebirth = 3,
		Sky = { Clock = 9.6, Expo = 0.13, Ambient = "787ea5", Outdoor = "949bd6", Bright = 1.35, Haze = "352c86", Density = 0.12, Tint = "f8f8ff", Sat = 0.12 },
	},
	{
		Name = "Myth", Show = "Myth Temple", From = 59000, Drain = 130000, Coin = 60, Rocks = 1.2, Gravity = 0.8, Obstacles = { "ObUrn", "ObPillar", "ObIdol" }, Color = "ffb02a", Dust = "ffe3b0", Any = true, Lucky = true, Rebirth = 5,
		Sky = { Clock = 16.4, Expo = 0.1, Ambient = "8f7c78", Outdoor = "c99a86", Bright = 1.35, Haze = "ff8a5a", Density = 0.2, Tint = "fff8f0", Sat = 0.14 },
	},
	{
		Name = "Rift", Show = "Crystal Rift", From = 75000, Drain = 1400000, Coin = 110, Rocks = 1.3, Gravity = 0.85, Obstacles = { "ObShard", "ObGeode", "ObSpire" }, Color = "35e8d0", Dust = "c9f6ff", Rebirth = 6, Long = 25000, Own = true, Grow = 1.75,
		Sky = { Clock = 14.6, Expo = 0.1, Ambient = "7c7cae", Outdoor = "8fc8d6", Bright = 1.35, Haze = "4a5cc8", Density = 0.2, Tint = "f6f8ff", Sat = 0.14 },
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
