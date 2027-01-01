--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local hex = Util.hex

export type Air = { Image: string, Rate: number, Life: number, Speed: number, Size: { number }, Fall: Vector3, Color: string, Glow: number?, Spin: number?, Rise: boolean?, Spread: number? }
export type Theme = {
	Light: { [string]: any },
	Air: { [string]: any },
	Tone: { [string]: any },
	Faces: { [string]: string }?,
	Sky: string?,
	Floor: string,
	Shine: number?,
	Tile: { Image: string, Count: number, Color: string, Clear: number }?,
	Weather: Air?,
	Void: boolean?,
}

local function light(ambient: string, outdoor: string, bright: number, expo: number): { [string]: any }
	return { Ambient = hex(ambient), OutdoorAmbient = hex(outdoor), Brightness = bright, ExposureCompensation = expo }
end

local function air(color: string, decay: string, density: number): { [string]: any }
	return { Density = density, Color = hex(color), Decay = hex(decay), Haze = 0, Glare = 0 }
end

local function tone(tint: string, sat: number): { [string]: any }
	return { TintColor = hex(tint), Saturation = sat }
end

local Themes: { [string]: Theme } = {
	Star = {
		Light = light("9a92d8", "aaa4ea", 2, 0.1), Air = air("3b2a9c", "2a1a78", 0.12), Tone = tone("f4eeff", 0.1), Floor = "120b46", Shine = 0.16,
		Faces = { SkyboxLf = "SkyStar", SkyboxRt = "SkyStar", SkyboxBk = "SkyStar", SkyboxFt = "SkyStarSun", SkyboxUp = "SkyStarUp", SkyboxDn = "SkyStarDn" },
		Tile = { Image = "StarFloor", Count = 9, Color = "ffffff", Clear = 0.15 },
	},
	Storm = {
		Light = light("b0786a", "c48a74", 2, 0.12), Air = air("8a2412", "4a0f0c", 0.13), Tone = tone("ffeee4", 0.12), Sky = "SkyStorm", Floor = "1c070c", Shine = 0,
		Tile = { Image = "LavaFloor", Count = 11, Color = "ffffff", Clear = 0 },
		Weather = { Image = "Glow", Rate = 60, Life = 2, Speed = 34, Size = { 1.5, 0.2 }, Fall = Vector3.new(8, 10, 0), Color = "ff9a3a", Glow = 1, Rise = true, Spread = 30 },
	},
	Dawn = {
		Light = light("b49cc8", "c4aeda", 1.5, 0), Air = air("ffdcf0", "ffc4e4", 0.1), Tone = tone("fff6fc", 0.1), Sky = "SkyDawn", Floor = "ee9fd2", Shine = 0,
		Tile = { Image = "Blocks", Count = 8, Color = "ffffff", Clear = 0 },
		Weather = { Image = "Star", Rate = 36, Life = 2.4, Speed = 5, Size = { 1.1, 0.1 }, Fall = Vector3.new(0, -3, 0), Color = "fff3b0", Glow = 0.8, Spin = 120, Spread = 180 },
	},
	Aurora = {
		Light = light("8fa8d8", "a4bcec", 1.9, 0.1), Air = air("3f7fb0", "1f4a7c", 0.12), Tone = tone("eef8ff", 0.12), Sky = "SkyAurora", Floor = "d8ecfb", Shine = 0,
		Tile = { Image = "Blocks", Count = 8, Color = "8fc0ea", Clear = 0.1 },
		Weather = { Image = "Glow", Rate = 90, Life = 2.6, Speed = 14, Size = { 0.9, 0.7 }, Fall = Vector3.new(-4, -4, 0), Color = "ffffff", Glow = 0.4, Spread = 30 },
	},
	Rain = {
		Light = light("86a8a4", "98bab4", 1.7, 0.08), Air = air("3c6a62", "1f423e", 0.16), Tone = tone("eafff6", 0.02), Sky = "SkyRain", Floor = "2c5238", Shine = 0.08,
		Tile = { Image = "Blocks", Count = 9, Color = "13301f", Clear = 0 },
		Weather = { Image = "Drop", Rate = 200, Life = 0.6, Speed = 120, Size = { 6, 6 }, Fall = Vector3.new(-14, -60, 0), Color = "cfeef2", Glow = 0.2, Spread = 4 },
	},
	Ice = {
		Light = light("8fb0d4", "a4c4e4", 1.7, 0), Air = air("d4e8f8", "a9cdea", 0.2), Tone = tone("f2f9ff", 0.06), Sky = "SkyIce", Floor = "c4def3", Shine = 0.05,
		Tile = { Image = "Blocks", Count = 8, Color = "9cc8ec", Clear = 0.05 },
		Weather = { Image = "Glow", Rate = 170, Life = 1.1, Speed = 40, Size = { 1.1, 0.8 }, Fall = Vector3.new(-120, -8, 30), Color = "ffffff", Glow = 0.4, Spread = 24 },
	},
	Night = {
		Light = light("8c98dc", "9cacec", 1.9, 0.1), Air = air("2c3f96", "17245f", 0.12), Tone = tone("eef2ff", 0.08), Sky = "SkyNight", Floor = "26336e", Shine = 0.04,
		Tile = { Image = "Blocks", Count = 9, Color = "121a48", Clear = 0 },
		Weather = { Image = "Star", Rate = 26, Life = 2.6, Speed = 4, Size = { 0.9, 0.1 }, Fall = Vector3.new(0, 1, 0), Color = "ffe9a0", Glow = 0.8, Spin = 90, Spread = 180 },
	},
	Grove = {
		Light = light("76a886", "88bc96", 1.8, 0.08), Air = air("245c3c", "113824", 0.16), Tone = tone("f0fff0", 0.1), Sky = "SkyGrove", Floor = "1f5a34", Shine = 0,
		Tile = { Image = "Blocks", Count = 10, Color = "0c2e19", Clear = 0 },
		Weather = { Image = "Glow", Rate = 30, Life = 2.8, Speed = 4, Size = { 1, 0.3 }, Fall = Vector3.new(0, 1.2, 0), Color = "e4ff7a", Glow = 1, Spread = 180 },
	},
	Sunset = {
		Light = light("d0a090", "e2b49c", 2.1, 0.08), Air = air("ff9c50", "c4562f", 0.14), Tone = tone("fff2e2", 0.12), Sky = "SkySunset", Floor = "d98a3e", Shine = 0,
		Tile = { Image = "Blocks", Count = 9, Color = "9c4f22", Clear = 0.1 },
		Weather = { Image = "Puff", Rate = 26, Life = 2.4, Speed = 12, Size = { 2, 7 }, Fall = Vector3.new(16, 2, 0), Color = "ffcf8a", Glow = 0.2, Spin = 30, Spread = 60 },
	},
	Dusk = {
		Light = light("a88a9c", "c49cac", 1.9, 0.06), Air = air("c4566a", "7a2f52", 0.13), Tone = tone("fff0ea", 0.12), Sky = "SkySunset", Floor = "5a5468", Shine = 0.04,
		Tile = { Image = "Blocks", Count = 9, Color = "332e42", Clear = 0.05 },
		Weather = { Image = "Bit", Rate = 22, Life = 2.6, Speed = 10, Size = { 1.6, 1.2 }, Fall = Vector3.new(18, 1, 6), Color = "f4e6d0", Glow = 0.1, Spin = 260, Spread = 90 },
	},
	Gala = {
		Light = light("9c86b8", "b49ace", 1.9, 0.08), Air = air("4a2a72", "28164a", 0.1), Tone = tone("fff4ea", 0.12), Sky = "SkyNight", Floor = "3a2858", Shine = 0.1,
		Tile = { Image = "Blocks", Count = 9, Color = "1c1232", Clear = 0.05 },
		Weather = { Image = "Bit", Rate = 46, Life = 3, Speed = 6, Size = { 1.3, 1 }, Fall = Vector3.new(2, -5, 0), Color = "ffd84a", Glow = 0.7, Spin = 320, Spread = 120 },
	},
	Reef = {
		Light = light("8cc0d8", "a4d8ec", 2, 0.06), Air = air("2fa4d8", "1a6cae", 0.2), Tone = tone("e8fbff", 0.14), Floor = "f0d8a2", Shine = 0,
		Faces = { SkyboxLf = "SkyReef", SkyboxRt = "SkyReef", SkyboxBk = "SkyReef", SkyboxFt = "SkyReefSun", SkyboxUp = "SkyReefUp", SkyboxDn = "SkyReefDn" },
		Tile = { Image = "Blocks", Count = 9, Color = "cfae74", Clear = 0.05 },
		Weather = { Image = "Glow", Rate = 60, Life = 3, Speed = 7, Size = { 0.5, 1.3 }, Fall = Vector3.new(0, 5, 0), Color = "e8fdff", Glow = 0.5, Rise = true, Spread = 60 },
	},
	Abyss = {
		Light = light("86a0b0", "9cb8c8", 1.8, 0.1), Air = air("2c5a6c", "16323f", 0.17), Tone = tone("e8faff", 0.06), Sky = "SkyRain", Floor = "14465c", Shine = 0.1,
		Tile = { Image = "WaveFloor", Count = 8, Color = "8fd4e2", Clear = 0.1 },
		Weather = { Image = "Drop", Rate = 220, Life = 0.6, Speed = 130, Size = { 6, 6 }, Fall = Vector3.new(-30, -60, 0), Color = "d6f4ff", Glow = 0.2, Spread = 5 },
	},
	Alps = {
		Light = light("a4bcd8", "bcd2ec", 1.6, -0.02), Air = air("d8ecff", "a8ccf0", 0.14), Tone = tone("f6fbff", 0.1), Floor = "e6f1fc", Shine = 0,
		Faces = { SkyboxLf = "SkySnow", SkyboxRt = "SkySnow", SkyboxBk = "SkySnow", SkyboxFt = "SkySnowSun", SkyboxUp = "SkySnowUp", SkyboxDn = "SkySnowDn" },
		Tile = { Image = "Blocks", Count = 8, Color = "b4d0ec", Clear = 0.15 },
		Weather = { Image = "Glow", Rate = 110, Life = 1.8, Speed = 26, Size = { 1, 0.7 }, Fall = Vector3.new(-20, -10, 40), Color = "ffffff", Glow = 0.4, Spread = 30 },
	},
	Fern = {
		Light = light("b090c4", "c8a4d8", 1.8, 0.02), Air = air("ff9ed0", "b45ac4", 0.16), Tone = tone("fff2fa", 0.12), Floor = "5d9444", Shine = 0,
		Faces = { SkyboxLf = "SkyDino", SkyboxRt = "SkyDino", SkyboxBk = "SkyDino", SkyboxFt = "SkyDinoSun", SkyboxUp = "SkyDinoUp", SkyboxDn = "SkyDinoDn" },
		Tile = { Image = "Blocks", Count = 9, Color = "3a6a2c", Clear = 0.05 },
		Weather = { Image = "Leaf", Rate = 26, Life = 3, Speed = 7, Size = { 1.6, 1.3 }, Fall = Vector3.new(8, -5, 3), Color = "c8f07a", Glow = 0.2, Spin = 160, Spread = 90 },
	},
	Arcade = {
		Light = light("c49ab8", "d8b0cc", 1.7, 0), Air = air("ffb8d8", "f48ac0", 0.1), Tone = tone("fff6f8", 0.14), Floor = "ff8cc0", Shine = 0.05,
		Faces = { SkyboxLf = "SkyToy", SkyboxRt = "SkyToy", SkyboxBk = "SkyToy", SkyboxFt = "SkyToySun", SkyboxUp = "SkyToyUp", SkyboxDn = "SkyToyDn" },
		Tile = { Image = "CheckFloor", Count = 10, Color = "ffe48a", Clear = 0 },
		Weather = { Image = "Bit", Rate = 40, Life = 2.8, Speed = 8, Size = { 1.5, 1.1 }, Fall = Vector3.new(3, -6, 2), Color = "7ae0ff", Glow = 0.4, Spin = 320, Spread = 140 },
	},
	Warp = {
		Light = light("3a3460", "4a4478", 1.1, 0), Air = air("0a0620", "06040f", 0.05), Tone = tone("ffffff", 0.16), Floor = "05030d", Shine = 0.12,
		Faces = { SkyboxLf = "SkyStar", SkyboxRt = "SkyStar", SkyboxBk = "SkyStar", SkyboxFt = "SkyStar", SkyboxUp = "SkyStarUp", SkyboxDn = "SkyStarDn" },
	},
	Dream = {
		Light = light("a486d4", "b698e6", 1.8, 0.08), Air = air("6a2f9c", "431a78", 0.1), Tone = tone("fff0fc", 0.14), Floor = "8a45b8", Shine = 0.05,
		Faces = { SkyboxLf = "SkyStar", SkyboxRt = "SkyStar", SkyboxBk = "SkyStar", SkyboxFt = "SkyStarSun", SkyboxUp = "SkyStarUp", SkyboxDn = "SkyStarDn" },
		Tile = { Image = "Blocks", Count = 8, Color = "c46ad8", Clear = 0.1 },
		Weather = { Image = "Star", Rate = 50, Life = 2.4, Speed = 5, Size = { 1.2, 0.1 }, Fall = Vector3.new(0, -3, 0), Color = "ffd0f4", Glow = 0.9, Spin = 120, Spread = 180 },
	},
	Frost = {
		Light = light("8aa4d8", "9cb8ea", 1.9, 0.1), Air = air("2c5a9c", "1a3a74", 0.12), Tone = tone("eef6ff", 0.1), Sky = "SkyNight", Floor = "b8d8f4", Shine = 0.06,
		Tile = { Image = "Blocks", Count = 8, Color = "7ab0e4", Clear = 0.1 },
		Weather = { Image = "Glow", Rate = 110, Life = 2, Speed = 20, Size = { 1, 0.7 }, Fall = Vector3.new(-14, -8, 0), Color = "ffffff", Glow = 0.4, Spread = 30 },
	},
	Ember = {
		Light = light("a08cc0", "b49cd4", 2, 0.1), Air = air("3a2a78", "221650", 0.1), Tone = tone("fff2ea", 0.12), Sky = "SkyNight", Floor = "1c0b14", Shine = 0,
		Tile = { Image = "LavaFloor", Count = 11, Color = "ffffff", Clear = 0 },
		Weather = { Image = "Glow", Rate = 70, Life = 2.2, Speed = 26, Size = { 1.6, 0.2 }, Fall = Vector3.new(6, 12, 0), Color = "ffb04a", Glow = 1, Rise = true, Spread = 40 },
	},
	Comet = {
		Light = light("948cdc", "a49cf0", 2, 0.1), Air = air("2a1f86", "1a1260", 0.02), Tone = tone("f2f0ff", 0.14), Floor = "3a2c8c", Shine = 0, Void = true,
		Faces = { SkyboxLf = "SkyMoon", SkyboxRt = "SkyMoon", SkyboxBk = "SkyMoon", SkyboxFt = "SkyMoonSun", SkyboxUp = "SkyMoonUp", SkyboxDn = "SkyMoonDn" },
		Weather = { Image = "Star", Rate = 70, Life = 1.2, Speed = 20, Size = { 1.2, 0.2 }, Fall = Vector3.new(0, 0, 160), Color = "cfe6ff", Glow = 1, Spin = 60, Spread = 180 },
	},
	Shrine = {
		Light = light("9a80b8", "b494cc", 1.9, 0.08), Air = air("5a2468", "2f1244", 0.14), Tone = tone("fbeeff", 0.12), Sky = "SkyNight", Floor = "4c2a4e", Shine = 0,
		Tile = { Image = "Blocks", Count = 9, Color = "2a1230", Clear = 0.05 },
		Weather = { Image = "Leaf", Rate = 34, Life = 3, Speed = 6, Size = { 1.7, 1.4 }, Fall = Vector3.new(6, -6, 4), Color = "ff5a4a", Glow = 0.4, Spin = 180, Spread = 120 },
	},
	Ash = {
		Light = light("b88c80", "cca08c", 1.9, 0.04), Air = air("d85a3a", "8a2a2a", 0.15), Tone = tone("fff0e6", 0.12), Floor = "6a4244", Shine = 0,
		Faces = { SkyboxLf = "SkyMyth", SkyboxRt = "SkyMyth", SkyboxBk = "SkyMyth", SkyboxFt = "SkyMythSun", SkyboxUp = "SkyMythUp", SkyboxDn = "SkyMythDn" },
		Tile = { Image = "Blocks", Count = 9, Color = "3c2024", Clear = 0.05 },
		Weather = { Image = "Glow", Rate = 60, Life = 2.4, Speed = 14, Size = { 1.2, 0.2 }, Fall = Vector3.new(4, 8, 0), Color = "ffb84a", Glow = 1, Rise = true, Spread = 60 },
	},
	Swamp = {
		Light = light("7ca48c", "8cb89c", 1.9, 0.1), Air = air("3a7a5a", "1a4a38", 0.2), Tone = tone("eefff2", 0.08), Sky = "SkyGrove", Floor = "24503c", Shine = 0.12,
		Tile = { Image = "WaveFloor", Count = 10, Color = "5fae7a", Clear = 0.35 },
		Weather = { Image = "Puff", Rate = 16, Life = 3, Speed = 6, Size = { 6, 14 }, Fall = Vector3.new(5, 0, 0), Color = "a8e0b8", Glow = 0.1, Spin = 20, Spread = 180 },
	},
	Fjord = {
		Light = light("84a4d0", "98bae4", 1.9, 0.1), Air = air("2f7aa8", "1a4470", 0.13), Tone = tone("ecf8ff", 0.12), Sky = "SkyAurora", Floor = "15486a", Shine = 0.1,
		Tile = { Image = "WaveFloor", Count = 7, Color = "8fd8f0", Clear = 0.1 },
		Weather = { Image = "Glow", Rate = 60, Life = 2.6, Speed = 12, Size = { 0.9, 0.6 }, Fall = Vector3.new(-10, -5, 0), Color = "ffffff", Glow = 0.5, Spread = 40 },
	},
	Opal = {
		Light = light("9690d4", "a8a2e8", 2, 0.08), Air = air("4ab8c0", "2a3a8c", 0.1), Tone = tone("f2fffd", 0.14), Floor = "2c2a66", Shine = 0.05,
		Faces = { SkyboxLf = "SkyRift", SkyboxRt = "SkyRift", SkyboxBk = "SkyRift", SkyboxFt = "SkyRiftSun", SkyboxUp = "SkyRiftUp", SkyboxDn = "SkyRiftDn" },
		Tile = { Image = "Blocks", Count = 8, Color = "4ad8d0", Clear = 0.35 },
		Weather = { Image = "Star", Rate = 50, Life = 2.6, Speed = 5, Size = { 1.3, 0.1 }, Fall = Vector3.new(0, 3, 0), Color = "c9fff6", Glow = 1, Spin = 90, Spread = 180 },
	},
	Echo = {
		Light = light("9690d4", "a8a2e8", 2, 0.08), Air = air("6a5ad8", "3a2a9c", 0.1), Tone = tone("f4f0ff", 0.14), Floor = "2a2470", Shine = 0.05,
		Faces = { SkyboxLf = "SkyNight", SkyboxRt = "SkyNight", SkyboxBk = "SkyNight", SkyboxFt = "SkyNight", SkyboxUp = "SkyNightUp", SkyboxDn = "SkyNight" },
		Tile = { Image = "Blocks", Count = 8, Color = "8f7cff", Clear = 0.35 },
		Weather = { Image = "Glow", Rate = 60, Life = 2.8, Speed = 8, Size = { 1, 0.6 }, Fall = Vector3.new(-5, -3, 0), Color = "d8c8ff", Glow = 0.8, Spread = 60 },
	},
	Amber = {
		Light = light("9690d4", "a8a2e8", 2, 0.08), Air = air("c8862a", "6a2a5c", 0.1), Tone = tone("fff6e6", 0.14), Floor = "4a2a4c", Shine = 0.05,
		Faces = { SkyboxLf = "SkyRift", SkyboxRt = "SkyRift", SkyboxBk = "SkyRift", SkyboxFt = "SkyRiftSun", SkyboxUp = "SkyRiftUp", SkyboxDn = "SkyRiftDn" },
		Tile = { Image = "Blocks", Count = 8, Color = "ffb02e", Clear = 0.35 },
		Weather = { Image = "Glow", Rate = 70, Life = 2.2, Speed = 22, Size = { 1.5, 0.2 }, Fall = Vector3.new(6, 12, 0), Color = "ffc04a", Glow = 1, Rise = true, Spread = 40 },
	},
	Heart = {
		Light = light("9690d4", "a8a2e8", 2, 0.08), Air = air("3a4ab8", "1a1c5c", 0.1), Tone = tone("f6f4ff", 0.14), Floor = "1c1e54", Shine = 0.05,
		Faces = { SkyboxLf = "SkyStar", SkyboxRt = "SkyStar", SkyboxBk = "SkyStar", SkyboxFt = "SkyStar", SkyboxUp = "SkyStarUp", SkyboxDn = "SkyStarDn" },
		Tile = { Image = "Blocks", Count = 8, Color = "ffe9a8", Clear = 0.35 },
		Weather = { Image = "Star", Rate = 70, Life = 3, Speed = 4, Size = { 1.3, 0.1 }, Fall = Vector3.new(0, -3, 0), Color = "ffe9a8", Glow = 1, Spin = 60, Spread = 180 },
	},
	Hush = {
		Light = light("5a5c9c", "6a6cae", 1.5, 0), Air = air("1b2150", "101434", 0.1), Tone = tone("eef0ff", 0.1), Floor = "161b46", Shine = 0,
		Faces = { SkyboxLf = "SkyNight", SkyboxRt = "SkyNight", SkyboxBk = "SkyNight", SkyboxFt = "SkyNight", SkyboxUp = "SkyNightUp", SkyboxDn = "SkyNight" },
	},
	Tale = {
		Light = light("a89aa8", "b8aab8", 2, 0.06), Air = air("e8a0b8", "6a4a9a", 0.06), Tone = tone("fff6ec", 0.14), Floor = "25328a", Shine = 0,
		Faces = { SkyboxLf = "SkyStory", SkyboxRt = "SkyStory", SkyboxBk = "SkyStory", SkyboxFt = "SkyStorySun", SkyboxUp = "SkyStoryUp", SkyboxDn = "SkyStoryDn" },
		Tile = { Image = "Blocks", Count = 9, Color = "ffc93a", Clear = 0.6 },
	},
	Desk = {
		Light = light("a89aa8", "b8aab8", 2, 0.06), Air = air("e8a0b8", "6a4a9a", 0.02), Tone = tone("fff6ec", 0.14), Floor = "25328a", Shine = 0, Void = true,
		Faces = { SkyboxLf = "SkyStory", SkyboxRt = "SkyStory", SkyboxBk = "SkyStory", SkyboxFt = "SkyStorySun", SkyboxUp = "SkyStoryUp", SkyboxDn = "SkyStoryDn" },
	},
	Circus = {
		Light = light("8c84d0", "9c94e0", 2, 0.06), Air = air("4a3ab8", "241a6c", 0.1), Tone = tone("f4f0ff", 0.16), Floor = "241c62", Shine = 0.05,
		Faces = { SkyboxLf = "SkyStar", SkyboxRt = "SkyStar", SkyboxBk = "SkyStar", SkyboxFt = "SkyStar", SkyboxUp = "SkyStarUp", SkyboxDn = "SkyStarDn" },
		Tile = { Image = "Blocks", Count = 8, Color = "ff8fc6", Clear = 0.5 },
		Weather = { Image = "Star", Rate = 40, Life = 3, Speed = 4, Size = { 1.3, 0.1 }, Fall = Vector3.new(0, -3, 0), Color = "ffe9a8", Glow = 1, Spin = 60, Spread = 180 },
	},
	Clockwork = {
		Light = light("b08c98", "c49ca4", 2, 0.06), Air = air("c8702a", "5a2a4c", 0.1), Tone = tone("fff4e6", 0.14), Floor = "4a2436", Shine = 0.04,
		Faces = { SkyboxLf = "SkyStory", SkyboxRt = "SkyStory", SkyboxBk = "SkyStory", SkyboxFt = "SkyStorySun", SkyboxUp = "SkyStoryUp", SkyboxDn = "SkyStoryDn" },
		Tile = { Image = "Blocks", Count = 8, Color = "ffb02e", Clear = 0.35 },
		Weather = { Image = "Glow", Rate = 40, Life = 2.6, Speed = 8, Size = { 1.2, 0.2 }, Fall = Vector3.new(0, 6, 0), Color = "ffd27a", Glow = 1, Rise = true, Spread = 80 },
	},
	Lantern = {
		Light = light("8474a8", "9080b4", 1.7, 0.04), Air = air("5a3a6c", "241a48", 0.12), Tone = tone("fff4e8", 0.14), Floor = "2c2048", Shine = 0.06,
		Faces = { SkyboxLf = "SkyNight", SkyboxRt = "SkyNight", SkyboxBk = "SkyNight", SkyboxFt = "SkyNight", SkyboxUp = "SkyNightUp", SkyboxDn = "SkyNight" },
		Tile = { Image = "Blocks", Count = 8, Color = "ffb04a", Clear = 0.55 },
		Weather = { Image = "Glow", Rate = 50, Life = 3, Speed = 6, Size = { 1.3, 0.2 }, Fall = Vector3.new(0, 4, 0), Color = "ffcf6a", Glow = 1, Rise = true, Spread = 120 },
	},
	Doodle = {
		Light = light("9c90c8", "aca0d8", 2, 0.06), Air = air("7a4ac8", "3a2a8c", 0.08), Tone = tone("fff6fc", 0.16), Floor = "32288a", Shine = 0,
		Faces = { SkyboxLf = "SkyStory", SkyboxRt = "SkyStory", SkyboxBk = "SkyStory", SkyboxFt = "SkyStorySun", SkyboxUp = "SkyStoryUp", SkyboxDn = "SkyStoryDn" },
		Tile = { Image = "Blocks", Count = 8, Color = "7ad8c8", Clear = 0.45 },
	},
	Epilogue = {
		Light = light("a098cc", "b0a8dc", 2.1, 0.08), Air = air("4a3aa8", "1c1a5c", 0.08), Tone = tone("fffaf0", 0.16), Floor = "241c5c", Shine = 0.06,
		Faces = { SkyboxLf = "SkyStar", SkyboxRt = "SkyStar", SkyboxBk = "SkyStar", SkyboxFt = "SkyStar", SkyboxUp = "SkyStarUp", SkyboxDn = "SkyStarDn" },
		Tile = { Image = "Blocks", Count = 8, Color = "ffe9a8", Clear = 0.35 },
		Weather = { Image = "Star", Rate = 60, Life = 3, Speed = 5, Size = { 1.4, 0.1 }, Fall = Vector3.new(0, 4, 0), Color = "fff3c4", Glow = 1, Spin = 60, Rise = true, Spread = 120 },
	},
}

return Themes
