--!strict
local Lights = require(script.Parent.Lights)
local Moods = require(script.Parent.Moods)

export type Zone = { Air: { Moods.Air }, Loop: string?, Calls: { string }, Every: { number }, Loud: number, Glow: Lights.Spec? }

local function air(image: string, rate: number, life: { number }, speed: number, size: { number }, fall: { number }, colors: { string }, glow: number, spin: number, spread: number, rise: boolean?): Moods.Air
	return { Image = image, Rate = rate, Life = life, Speed = speed, Size = size, Fall = Vector3.new(fall[1], fall[2], fall[3]), Colors = colors, Glow = glow, Spin = spin, Spread = spread, Rise = rise }
end

local Airs: { [string]: Zone } = {
	Meadow = {
		Air = {
			air("Leaf", 39, { 3, 4.5 }, 3, { 1.16, 1.16 }, { 2.4, -2.2, 0 }, { "ffb0dc", "ff86c4" }, 0, 160, 120),
			air("Puff", 46, { 3, 4.4 }, 1.5, { 0.51, 0.43 }, { 1.6, 0.3, 0 }, { "ffffff", "fff6cc" }, 0.3, 30, 120, true),
		},
		Loop = "AirMeadow", Calls = { "Bird2", "Birds", "Chirp", "Sheep3", "Hen1" }, Every = { 5, 10 }, Loud = 0.4, Glow = { Shaft = { Color = "fff2b8", Clear = 0.86, Wide = 12, Lean = 34 } },
	},
	City = {
		Air = {
			air("Bit", 32, { 3, 4.6 }, 4, { 1.3, 1.3 }, { 5, -1.4, 0 }, { "ffffff", "ffe9b8" }, 0, 260, 90),
			air("Puff", 22, { 2.4, 3.6 }, 4, { 2.03, 6.09 }, { 1, 1, 0 }, { "f4f6fb", "dde3ee" }, 0, 24, 40, true),
		},
		Loop = "AirCity", Calls = { "Honk", "Bell", "Whistle2", "Coo" }, Every = { 6, 11 }, Loud = 0.3,
	},
	Savanna = {
		Air = {
			air("Puff", 39, { 2.4, 3.8 }, 6, { 2.32, 7.54 }, { 7, 0.2, 0 }, { "f6d9a0", "eec88a" }, 0, 26, 60, true),
			air("Leaf", 29, { 2.6, 4 }, 5, { 0.87, 0.87 }, { 8, -0.8, 0 }, { "e8c25a", "c99a3a" }, 0, 240, 100),
		},
		Loop = "AirSavanna", Calls = { "Elephant1", "Bird2", "Lion2", "Bull2" }, Every = { 7, 13 }, Loud = 0.28,
	},
	Jungle = {
		Air = {
			air("Leaf", 58, { 3, 4.6 }, 3, { 1.3, 1.3 }, { 0.8, -3, 0 }, { "6fe04a", "2fae3f" }, 0, 180, 120),
			air("Glow", 58, { 2, 3.4 }, 3, { 0.8, 0.14 }, { 0, 0.6, 0 }, { "f2ff8a", "9dff6a" }, 1, 0, 180, true),
		},
		Loop = "AirJungle", Calls = { "Macaw", "Chimp", "Screech", "Croc" }, Every = { 5, 9 }, Loud = 0.32, Glow = { Shaft = { Color = "e8ff9a", Clear = 0.78, Wide = 12, Lean = 30 } },
	},
	Reef = {
		Air = {
			air("Ring", 83, { 2.4, 3.8 }, 5, { 0.58, 1.38 }, { 0, 4, 0 }, { "eafdff", "a8f0ff" }, 0.4, 0, 30, true),
			air("Glow", 65, { 2.6, 4 }, 1.5, { 0.51, 0.51 }, { 1.4, -0.4, 0 }, { "d8fbff", "8fe8ff" }, 0.8, 0, 180),
		},
		Loop = "AirReef", Calls = { "Bubbles1", "Bubbles2", "Whalesong", "Bubble" }, Every = { 5, 9 }, Loud = 0.32, Glow = { Shaft = { Color = "9af4ff", Clear = 0.76, Wide = 14, Lean = 26 } },
	},
	Snow = {
		Air = {
			air("Bit", 226, { 2.2, 3.4 }, 9, { 0.72, 0.65 }, { -4, -4, 0 }, { "ffffff", "e4f3ff" }, 0.3, 120, 30),
			air("Puff", 26, { 1.6, 2.6 }, 12, { 3.48, 8.7 }, { -12, 0, 0 }, { "ffffff", "eaf6ff" }, 0, 14, 60, true),
		},
		Loop = "AirSnow", Calls = { "Gale", "Wolf", "Sleigh", "Bear" }, Every = { 7, 13 }, Loud = 0.26,
	},
	Dino = {
		Air = {
			air("Glow", 83, { 2, 3.2 }, 7, { 0.94, 0.14 }, { 1, 4, 0 }, { "ffd06a", "ff6a2a" }, 1, 0, 50, true),
			air("Bit", 83, { 2.8, 4 }, 4, { 0.58, 0.58 }, { 2, -3, 0 }, { "8a7a94", "5f5470" }, 0, 90, 60),
		},
		Loop = "AirDino", Calls = { "Growl", "Raptor", "Geyser", "Titan" }, Every = { 7, 12 }, Loud = 0.26,
	},
	Toy = {
		Air = {
			air("Bit", 83, { 3, 4.4 }, 5, { 1.01, 0.87 }, { 1.4, -3.4, 0 }, { "ff5fa2", "ffd84a", "4ab8ff", "7be84a" }, 0, 320, 100),
			air("Ring", 32, { 2.6, 4 }, 3, { 1.16, 2.61 }, { 1, 1.4, 0 }, { "ffd6f0", "c8f0ff" }, 0.4, 0, 90, true),
		},
		Loop = nil, Calls = { "Toy1", "Toy2", "Train", "Winder", "Arcade1", "Whistle1", "Arcade2" }, Every = { 3.5, 7 }, Loud = 0.32,
	},
	Moon = {
		Air = {
			air("Star", 65, { 2.6, 4 }, 2, { 1.01, 0.14 }, { 0, 0.5, 0 }, { "ffffff", "aab8ff" }, 0.9, 60, 180, true),
			air("Glow", 71, { 3, 4.6 }, 1.2, { 0.51, 0.51 }, { 0, 0.3, 0 }, { "d6dcff", "8a9aff" }, 0.9, 0, 180, true),
		},
		Loop = "AirMoon", Calls = { "Beep", "Shine", "Deep", "Ping" }, Every = { 6, 11 }, Loud = 0.26, Glow = { Streak = "8ad4ff" },
	},
	Myth = {
		Air = {
			air("Leaf", 46, { 3, 4.6 }, 3, { 1.16, 1.16 }, { 1.6, -2.2, 0 }, { "ffc0d8", "ffe6a8" }, 0, 150, 120),
			air("Star", 78, { 2.4, 3.8 }, 3, { 0.87, 0.14 }, { 0, 1, 0 }, { "fff0a8", "ffb84a" }, 0.9, 90, 180, true),
		},
		Loop = "AirMyth", Calls = { "Harp", "Chimes", "Shine", "Glory" }, Every = { 7, 12 }, Loud = 0.28, Glow = { Shaft = { Color = "ffe08a", Clear = 0.8, Wide = 12, Lean = -30 }, Streak = "ffc04a" },
	},
	Story = {
		Air = {
			air("Leaf", 46, { 3, 4.6 }, 2.2, { 1.16, 1.16 }, { 1.2, -1.6, 0 }, { "fff6da", "ffe9b8" }, 0, 150, 120),
			air("Star", 70, { 2.6, 4 }, 2, { 0.9, 0.14 }, { 0, 0.5, 0 }, { "ffe08a", "ffb0d4" }, 0.9, 60, 180, true),
		},
		Loop = "AirStory", Calls = { "Chimes", "Harp", "Shine", "Swish" }, Every = { 7, 12 }, Loud = 0.26, Glow = { Shaft = { Color = "ffe0b0", Clear = 0.84, Wide = 12, Lean = -24 }, Streak = "ffc9a0" },
	},
	Rift = {
		Air = {
			air("Glow", 60, { 3, 4.6 }, 1.4, { 0.62, 0.62 }, { 0, 1.1, 0 }, { "8ff7e8", "ff9be0" }, 0.9, 0, 180, true),
			air("Star", 71, { 2.6, 4 }, 2, { 0.9, 0.14 }, { 0, 0.5, 0 }, { "ffffff", "b48aff" }, 0.9, 60, 180, true),
		},
		Loop = "AirRift", Calls = { "Chimes", "Tink", "Shine", "Harp" }, Every = { 6, 11 }, Loud = 0.26, Glow = { Shaft = { Color = "8ff7e8", Clear = 0.86, Wide = 11, Lean = 24 }, Streak = "ff9be0" },
	},
}

return Airs
