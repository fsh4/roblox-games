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
	{ id = 9114057128, volume = 0.6, day = true }, -- desert wind, light whistling gusts
	{ id = 9114228832, volume = 0.18, day = true }, -- low constant wind under it
	{ id = 9112750044, volume = 0.07, day = true }, -- a few quiet birds far off
	{ id = 9125485532, volume = 0.38, dusk = true }, -- desert dusk: crickets start, last birds
	{ id = 9112764040, volume = 0.42, night = true }, -- crickets in a canyon
	{ id = 9112764023, volume = 0.18, night = true }, -- more crickets, further off
	{ id = 9113732233, volume = 0.2, night = true }, -- cold empty gusts
}
-- now and then, far off (2D, quiet): a strong gust by day, a coyote at night
Sounds.ACCENTS = {
	day = { { name = "gust", volume = 0.32 } },
	night = { { name = "gust", volume = 0.22 }, { name = "coyote", volume = 0.16 } },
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
	thud = { 9118767941, 9118768256, 9118768193, 9118768199 },
	grab = { 9113248672, 9113482967 },
	land = { 103471868855002, 92120733658304 },
	hoof = { 9114128232, 9114127217, 9114127249, 9114127473, 103471868855002, 89882857189910 },
	gulp = { 9114172109, 9114171855, 9114171960 },
	chew = 9113138343,
	rustle = { 9113837941, 9113837381 },
	screech = { 9118066001, 9118066302, 9118066003 },
	gust = { 9113732197, 9114574159 },
	coyote = { 9113951123 },
	strike = { 9116282791, 9116282544, 9116282875 },
}
Sounds.TORCH = 9120193895

function Sounds.asset(id: number): string
	return "rbxassetid://" .. tostring(id)
end

return Sounds
