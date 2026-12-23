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
}

local list: { World } = {
	{
		Name = "Meadow", Show = "MEADOW", From = 0, Drain = 1, Coin = 1, Rocks = 0.8, Gravity = 1, Obstacles = { "ObLog", "ObCrate", "ObStone" }, Color = "5cc443", Dust = "e9cf9a",
		Sky = { Clock = 14.2, Ambient = "b9bfcc", Outdoor = "8f98ad", Bright = 2.6, Haze = "bfe6ff", Decay = "7fc0ff", Density = 0.27, Glare = 0.1, Tint = "ffffff", Sat = 0.14 },
	},
	{
		Name = "Savanna", Show = "SAVANNA", From = 2500, Drain = 4.5, Coin = 2, Rocks = 1, Gravity = 1, Obstacles = { "ObRed", "ObLog", "ObRed" }, Color = "f0a63c", Dust = "f0c98a",
		Sky = { Clock = 16.4, Ambient = "c9b9ae", Outdoor = "b09a8c", Bright = 2.7, Haze = "ffdca6", Decay = "ffb871", Density = 0.3, Glare = 0.35, Tint = "fff3e0", Sat = 0.14 },
	},
	{
		Name = "Jungle", Show = "JUNGLE", From = 7000, Drain = 18, Coin = 4, Rocks = 1.1, Gravity = 1, Obstacles = { "ObMossLog", "ObStone", "ObMossLog" }, Color = "2f9a45", Dust = "c5a377",
		Sky = { Clock = 13.2, Ambient = "a9bdb0", Outdoor = "85a093", Bright = 2.3, Haze = "b7f0d0", Decay = "6fd0a8", Density = 0.33, Glare = 0.1, Tint = "f3fff4", Sat = 0.16 },
	},
	{
		Name = "Snow", Show = "SNOW PEAKS", From = 13500, Drain = 65, Coin = 8, Rocks = 1.2, Gravity = 1, Obstacles = { "ObSnow", "ObIce", "ObIce" }, Color = "74c2ec", Dust = "ffffff",
		Sky = { Clock = 10.4, Ambient = "b9c6da", Outdoor = "93a6c4", Bright = 2.2, Haze = "dff1ff", Decay = "9fcfff", Density = 0.34, Glare = 0.2, Tint = "f3f8ff", Sat = 0.1 },
	},
	{
		Name = "Dino", Show = "DINO VALLEY", From = 22000, Drain = 230, Coin = 15, Rocks = 1.25, Gravity = 1, Obstacles = { "ObBone", "ObLava", "ObLava" }, Color = "8d5fd0", Dust = "b99aa0",
		Sky = { Clock = 17.7, Ambient = "a79bc4", Outdoor = "8d7fb4", Bright = 2.2, Haze = "c79bf0", Decay = "8f5fd0", Density = 0.31, Glare = 0.5, Tint = "fbefff", Sat = 0.18 },
	},
	{
		Name = "Moon", Show = "THE MOON", From = 33000, Drain = 800, Coin = 30, Rocks = 1.1, Gravity = 0.55, Obstacles = { "ObMoon", "ObAlien", "ObMoon" }, Color = "5b6aa8", Dust = "d5daea", Any = true,
		Sky = { Clock = 0, Ambient = "9ea6cf", Outdoor = "8d95c4", Bright = 2.4, Haze = "2a2560", Decay = "17143a", Density = 0.22, Glare = 0, Tint = "f4f3ff", Sat = 0.16 },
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

function Worlds.drain(s: number): number
	local index = Worlds.at(s)
	local world, after = list[index], list[index + 1]
	if not after then
		return world.Drain * 2.3 ^ ((s - world.From) / 9000)
	end
	local t = (s - world.From) / (after.From - world.From)
	return world.Drain * (after.Drain / world.Drain) ^ t
end

return Worlds
