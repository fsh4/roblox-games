--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Util = require(ReplicatedStorage:WaitForChild("Shared").Util)
local hex = Util.hex

export type Air = { Image: string, Rate: number, Life: { number }, Speed: number, Size: { number }, Fall: Vector3, Colors: { string }, Glow: number, Spin: number, Spread: number, Rise: boolean? }
export type Mood = {
	Mix: number,
	Faces: { [string]: string }?,
	Light: { [string]: any },
	Fog: { [string]: any },
	Grade: { [string]: any },
	Air: Air?,
	Loop: string?,
}

local function faces(side: string, front: string?): { [string]: string }
	return { SkyboxLf = side, SkyboxRt = side, SkyboxBk = side, SkyboxFt = front or side, SkyboxUp = side .. "Up", SkyboxDn = "SkyStarDn" }
end

local function light(ambient: string, outdoor: string, bright: number, expo: number): { [string]: any }
	return { Ambient = hex(ambient), OutdoorAmbient = hex(outdoor), Brightness = bright, ExposureCompensation = expo }
end

local function fog(color: string, decay: string, density: number): { [string]: any }
	return { Color = hex(color), Decay = hex(decay), Density = density }
end

local function grade(tint: string, sat: number): { [string]: any }
	return { TintColor = hex(tint), Saturation = sat }
end

local plain = light("868686", "93a4b8", 1.3, 0.08)

local Moods: { [number]: Mood } = {
	{
		Mix = 0.55, Light = plain, Fog = fog("8fe86a", "8fe86a", 0.2), Grade = grade("f0ffe6", 0.18),
		Air = { Image = "Star", Rate = 26, Life = { 2.4, 3.6 }, Speed = 5, Size = { 0.9, 0.2 }, Fall = Vector3.new(0, 1.4, 0), Colors = { "d8ff8a", "7be84a" }, Glow = 0.7, Spin = 120, Spread = 60, Rise = true },
	},
	{
		Mix = 0.6, Light = plain, Fog = fog("ffd26a", "ffb84a", 0.2), Grade = grade("fff3d6", 0.16),
		Air = { Image = "Star", Rate = 40, Life = { 2.6, 3.8 }, Speed = 9, Size = { 0.9, 0.5 }, Fall = Vector3.new(1, -5, 0), Colors = { "fff0a8", "ffc62e" }, Glow = 0.8, Spin = 200, Spread = 40 },
	},
	{
		Mix = 0.55, Light = plain, Fog = fog("ff9ec4", "ff86b4", 0.2), Grade = grade("fff0f6", 0.16),
		Air = { Image = "Puff", Rate = 9, Life = { 2.8, 4 }, Speed = 5, Size = { 1.6, 4.4 }, Fall = Vector3.new(6, 1, 0), Colors = { "ffd6e6", "ffb4d2" }, Glow = 0.1, Spin = 30, Spread = 60, Rise = true },
	},
	{
		Mix = 1, Faces = faces("SkyNight"), Light = light("7560a0", "8a70bc", 0.95, 0.06), Fog = fog("b0588c", "5a3aa0", 0.18), Grade = grade("ffe8ec", 0.18),
		Air = { Image = "Glow", Rate = 30, Life = { 2.4, 3.8 }, Speed = 8, Size = { 0.7, 0.1 }, Fall = Vector3.new(-5, -4, 2), Colors = { "ffe0a0", "ff7a3a" }, Glow = 1, Spin = 0, Spread = 70 },
		Loop = "Hum",
	},
	{
		Mix = 0.5, Light = plain, Fog = fog("ffb06a", "ff8fc0", 0.18), Grade = grade("fff6ec", 0.2),
		Air = { Image = "Bit", Rate = 44, Life = { 3, 4.4 }, Speed = 7, Size = { 0.8, 0.7 }, Fall = Vector3.new(2, -4, 0), Colors = { "ff5fa2", "ffd84a", "4ab8ff", "7be84a" }, Glow = 0.1, Spin = 340, Spread = 100 },
	},
	{
		Mix = 0.9, Faces = faces("SkyRain"), Light = light("6c7c94", "7d90aa", 0.6, 0.02), Fog = fog("6d86a4", "3f5670", 0.28), Grade = grade("e6f0ff", 0.05),
		Air = { Image = "Drop", Rate = 460, Life = { 0.42, 0.6 }, Speed = 100, Size = { 5.6, 5.6 }, Fall = Vector3.new(-16, -50, 0), Colors = { "f0f8ff", "c4e0ff" }, Glow = 0.4, Spin = 0, Spread = 4 },
		Loop = "Rainfall",
	},
	{
		Mix = 1, Faces = faces("SkyStar"), Light = light("6c54a4", "8060c4", 0.85, 0.06), Fog = fog("5a2c9a", "2a1460", 0.13), Grade = grade("f2e6ff", 0.18),
		Air = { Image = "Bit", Rate = 34, Life = { 2.6, 3.8 }, Speed = 4, Size = { 0.35, 0.9 }, Fall = Vector3.zero, Colors = { "e6b4ff", "8a4aff" }, Glow = 0.5, Spin = 260, Spread = 40, Rise = true },
		Loop = "Vortex",
	},
}

return Moods
