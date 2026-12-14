-- Sound ids. All from Roblox-licensed libraries (APM Music, ProSoundEffects, Roblox UI), usable in any experience.
local Sounds = {}

Sounds.MUSIC = {
	{ id = 9039803588, volume = 0.32 }, -- APM "Camel Bells"
	{ id = 1838890667, volume = 0.3 }, -- APM "Desert Mysteries"
}
Sounds.AMBIENCE = {
	{ id = 9114057128, volume = 0.22 }, -- desert wind, light gusts
	{ id = 9112841064, volume = 0.08 }, -- outdoor crowd murmur
}
Sounds.JOURNEY_AMBIENCE = {
	{ id = 9114057128, volume = 0.42, day = true }, -- desert wind, light gusts
	{ id = 9114228832, volume = 0.1, day = true }, -- low constant wind under it
	{ id = 9112764040, volume = 0.32, night = true }, -- crickets in a canyon
	{ id = 9113732233, volume = 0.16, night = true }, -- cold empty gusts
}
-- weather beds (looped, faded in by the WeatherController)
Sounds.WEATHER = {
	storm = { { id = 9113732233, volume = 0.7 }, { id = 9114228832, volume = 0.55 }, { id = 9114057128, volume = 0.6 } },
	rain = { { id = 9112853287, volume = 0.4 } },
	rumble = { { id = 9120018411, volume = 0.35 } },
}
Sounds.SFX = {
	grunt = { 9113666460, 9125423413, 9113666159 },
	pop = 9125805579, -- rising whoosh
	buy = 9113728042, -- cash register
	coins = 9113849445,
	no = 15675032796,
	click = 15675059323,
	sparkle = 9126073001,
	hoof = { 103471868855002, 89882857189910, 92120733658304 },
	gulp = { 9114172109, 9114171855, 9114171960 },
	chew = 9113138343,
	rustle = { 9113837941, 9113837381 },
	screech = { 9125598512, 9125598509 },
	strike = { 9116282791, 9116282544, 9116282875 },
}
Sounds.TORCH = 9120193895

function Sounds.asset(id: number): string
	return "rbxassetid://" .. tostring(id)
end

return Sounds
