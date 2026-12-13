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
	{ id = 9114057128, volume = 0.38 }, -- desert wind, light gusts
}
Sounds.SFX = {
	grunt = { 9113666460, 9125423413, 9113666159 },
	pop = 9125805579, -- rising whoosh
	buy = 9113728042, -- cash register
	coins = 9113849445,
	no = 15675032796,
	click = 15675059323,
	sparkle = 9126073001,
}

function Sounds.asset(id: number): string
	return "rbxassetid://" .. tostring(id)
end

return Sounds
