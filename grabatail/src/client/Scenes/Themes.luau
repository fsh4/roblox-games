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
}

return Themes
