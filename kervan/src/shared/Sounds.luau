-- Sound ids. All from Roblox-licensed libraries (APM Music, ProSoundEffects, Roblox UI), usable in any experience.
local Sounds = {}

-- the lobby loops one track (owner's pick: "Desert Mysteries" is gone from the game)
Sounds.MUSIC = {
	{ id = 9039803588, volume = 0.32 }, -- APM "Camel Bells"
}
Sounds.AMBIENCE = {
	{ id = 9114057128, volume = 0.8, low = -4, mid = -5, high = -8 }, -- desert wind, light gusts
	{ id = 9112841064, volume = 0.08 }, -- outdoor crowd murmur
}
-- v52 mix, set from the measured level of each recording: air, birds and crickets around -42 dB, under everything
-- else. The old constant bed (9114228832, a choral "keening groan") was 20 dB over the real wind and is gone.
-- low / mid / high: an equalizer on that layer, in dB.
Sounds.JOURNEY_AMBIENCE = {
	{ id = 9114057128, volume = 1.3, day = true, low = -4, mid = -5, high = -8 }, -- desert wind, its whistle softened
	{ id = 9113286969, volume = 0.8, day = true, low = -3, mid = 0, high = -4 }, -- soft breathing gusts under it
	{ id = 9112750044, volume = 0.9, day = true, low = -24, mid = 0, high = 0 }, -- a few quiet birds far off
	{ id = 9125485532, volume = 0.55, dusk = true }, -- desert dusk: crickets start, last birds
	{ id = 9112764040, volume = 1.8, night = true, low = -20, mid = 0, high = -2 }, -- crickets in a canyon
	{ id = 9112764023, volume = 0.9, night = true, low = -20, mid = 0, high = -4 }, -- more crickets, further off
	{ id = 9113732233, volume = 0.13, night = true, low = -4, mid = -3, high = -8 }, -- cold empty gusts
	{ id = 9113287001, volume = 0.4, night = true }, -- low howl
}
-- on the move: rushing air, the camel's harness bells and the creak of the ropes (rise with the camel's speed)
Sounds.RIDE = {
	air = { id = 9125742262, volume = 0.13, low = 0, mid = -3, high = -6 },
	bells = { id = 9114826222, volume = 0.16 },
	ropes = { id = 9118714210, volume = 0.16 },
}
-- music on the road comes in moments and stays under the game: the start of a run and each
-- morning a soft swell with no beat, just over the wind (owner's call: hardly noticed), each evening soft night bowls, an oasis
-- and the city
Sounds.CUES = {
	dawn = { id = 1846452922, volume = 0.1, hold = 78 }, -- APM "Desert Sunrise": slow strings and pads
	dusk = { id = 1838822672, volume = 0.27, hold = 92 }, -- APM "Hyacinth" (Night Sky Ambient): soft bowls, slow pads
	oasis = { id = 9039803588, volume = 0.13, hold = 60 }, -- APM "Camel Bells"
}
-- the evening music starts at this hour, before the night warning and its howl
Sounds.DUSK_HOUR = 17.6
-- now and then, far off (2D, quiet): a strong gust by day, a coyote at night
Sounds.ACCENTS = {
	day = { { name = "gust", volume = 0.26, swell = true } },
	night = { { name = "gust", volume = 0.18, swell = true }, { name = "coyote", volume = 0.28 } },
}
-- weather beds (looped, faded in by the WeatherController)
Sounds.WEATHER = {
	storm = { { id = 140722422545813, volume = 0.6 }, { id = 9113732233, volume = 0.3 } },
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
	sandstep = { 9118768545, 9118768535, 9118768537, 9118768193, 9118768199 },
	land = { 9114127217, 9118768545 },
	-- camels walk on soft pads: muffled sand thuds, not horse clops
	hoof = { 9118768545, 9118768535, 9118768537, 9114128232, 9114127217 },
	gulp = { 9114172109, 9114171855, 9114171960 },
	-- v27 water: the engine's own water sounds (shipped with every client, no upload)
	splash = "rbxasset://sounds/impact_water.mp3",
	wade = "rbxasset://sounds/action_swim.mp3",
	chew = 9113138343,
	fountain = 9120557577,
	rustle = { 9113837941, 9113837381 },
	screech = { 9118066001, 9118066302, 9118066003 },
	gust = 9113732197,
	coyote = { 9113951123 },
	strike = { 9116282791, 9116282544, 9116282875 },
	ignite = { 9114446277, 9114446852 },
	cloth = { 9113819190, 9113819689, 9113820124 },
	jackal = { 9113956516, 9113951307, 9113951414, 9113950972 },
	swing = { 9120972321, 9120972444, 9120972323, 9120972724 },
	hit = { 9117969687, 9117969717 },
	punch = { 9113520892, 9113520887 },
	zip = { 9113259885, 9113668290 },
	buckle = 9113243990,
	howl = { 9120789596, 9120790529, 9120789309 },
	clang = { 9119072660, 9119072674 },
	shot = 9112912106,
	snarl = { 9120790555, 9120790847 },
	bark = { 9113955372 },
	yell = { 9125653559, 9125651619, 9125651613 },
	achieve = 1848016523,
	death = 9114630316,
	rankup = 1844189939,
}
Sounds.TORCH = 9120193895
-- 8c camp: the fire's loop, sleep and the jackals out in the dark (the fire catching and the tent cloth are SFX)
Sounds.FIRE = 9112780193
Sounds.SNORE = 9113587030
-- v28: fear up close (own recordings, ElevenLabs): a pounding heart and short scared breaths
Sounds.PANIC = { heart = 112114150119047, volume = 0.14 }
-- v39 (own recordings, ElevenLabs): the darbuka's low doum and high tek, the whip's crack, the wandering
-- merchant's cart and the chime when he shows up
Sounds.DRUM = { doum = { 100918831903754, 119066963948727 }, tek = { 127856910937248, 101001172614430 } }
Sounds.WHIP = { 89042880747281, 126026255164559 }
Sounds.CART = 107280647624164
Sounds.CHIME = 111096001787169
Sounds.SFX.doum = Sounds.DRUM.doum
Sounds.SFX.tek = Sounds.DRUM.tek
Sounds.SFX.crack = Sounds.WHIP
Sounds.SFX.chime = Sounds.CHIME
-- v43 (own recordings, ElevenLabs): a friend's cartoon yelp when the whip catches them
Sounds.YELP = { 75942376609797, 121275926534329, 91185139088280 }
Sounds.SFX.yelp = Sounds.YELP
-- v22: the low dread bed under a night with enemies close
Sounds.DREAD = { { id = 9112795571, volume = 0.2 } } -- hollow rumble

function Sounds.asset(id: number | string): string
	if type(id) == "string" then
		return id
	end
	return "rbxassetid://" .. tostring(id)
end

return Sounds
