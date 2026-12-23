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
		Name = "Meadow", Show = "Meadow", From = 0, Drain = 1, Coin = 1, Rocks = 0.8, Gravity = 1, Obstacles = { "ObLog", "ObCrate", "ObStone" }, Color = "5cd62a", Dust = "e9cf9a",
		Sky = { Clock = 14, Expo = 0.5, Ambient = "969696", Outdoor = "b8d2f4", Bright = 1.8, Haze = "50a0eb", Density = 0.2, Tint = "f6faff", Sat = 0.1 },
	},
	{
		Name = "Savanna", Show = "Savanna", From = 3000, Drain = 4.5, Coin = 2, Rocks = 1, Gravity = 1, Obstacles = { "ObRed", "ObLog", "ObRed" }, Color = "ffb02e", Dust = "f0c98a",
		Sky = { Clock = 14, Expo = 0.45, Ambient = "a09488", Outdoor = "ffe6c8", Bright = 1.8, Haze = "ffb45a", Density = 0.2, Tint = "fffaf2", Sat = 0.1 },
	},
	{
		Name = "Jungle", Show = "Jungle", From = 8500, Drain = 18, Coin = 4, Rocks = 1.1, Gravity = 1, Obstacles = { "ObMossLog", "ObStone", "ObMossLog" }, Color = "1fb84a", Dust = "c5a377",
		Sky = { Clock = 14, Expo = 0.45, Ambient = "8a968c", Outdoor = "aef0dc", Bright = 1.7, Haze = "4fd6ac", Density = 0.22, Tint = "f6fff8", Sat = 0.1 },
	},
	{
		Name = "Snow", Show = "Snow Peaks", From = 16500, Drain = 65, Coin = 8, Rocks = 1.2, Gravity = 1, Obstacles = { "ObSnow", "ObIce", "ObIce" }, Color = "4fc4ff", Dust = "ffffff",
		Sky = { Clock = 14, Expo = 0.3, Ambient = "9aa2b4", Outdoor = "bcdcff", Bright = 1.6, Haze = "8ccaff", Density = 0.2, Tint = "f8fbff", Sat = 0.08 },
	},
	{
		Name = "Dino", Show = "Dino Valley", From = 27000, Drain = 230, Coin = 15, Rocks = 1.25, Gravity = 1, Obstacles = { "ObBone", "ObLava", "ObLava" }, Color = "a45ae6", Dust = "b99aa0",
		Sky = { Clock = 14, Expo = 0.55, Ambient = "948ab0", Outdoor = "d8b4ff", Bright = 1.8, Haze = "a45ae6", Density = 0.22, Tint = "fdf6ff", Sat = 0.1 },
	},
	{
		Name = "Moon", Show = "The Moon", From = 40000, Drain = 800, Coin = 30, Rocks = 1.1, Gravity = 0.55, Obstacles = { "ObMoon", "ObAlien", "ObMoon" }, Color = "7a86ff", Dust = "d5daea", Any = true,
		Sky = { Clock = 14, Expo = 0.45, Ambient = "8c92c0", Outdoor = "b0b8ff", Bright = 1.7, Haze = "352c86", Density = 0.12, Tint = "f8f8ff", Sat = 0.1 },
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
	return math.clamp((s - world.From) / (if after then after.From - world.From else 12000), 0, 1)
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
