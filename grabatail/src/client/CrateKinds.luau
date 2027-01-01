--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Worlds = require(Shared.Worlds)

export type Move = "Hop" | "Rattle" | "Sway" | "Spin" | "Swell"
export type Kind = {
	Body: string, Move: Move, Knock: string, Pitch: number, Crack: string, Burst: string, Tone: string, Light: string, Bits: { string }, Count: number, Up: number, Lid: Vector3, Turn: Vector3,
}

local kinds: { [string]: Kind } = {
	Meadow = { Body = "CrateMeadow", Move = "Hop", Knock = "Knock", Pitch = 0.9, Crack = "Burst", Burst = "Leaf", Tone = "ffd84a", Light = "8fe05a", Bits = { "f4c542", "ffde70", "d8342c", "ffffff" }, Count = 30, Up = 10, Lid = Vector3.new(4, 52, 18), Turn = Vector3.new(6, 0, 2) },
	City = { Body = "CrateCity", Move = "Rattle", Knock = "Bonk", Pitch = 1.5, Crack = "Smash", Burst = "Steam", Tone = "9fe07a", Light = "9fb4d8", Bits = { "a9b6cc", "f4efe2", "2fae5b", "ffd84a", "ff6b5e" }, Count = 30, Up = 14, Lid = Vector3.new(-10, 58, 6), Turn = Vector3.new(11, 2, 5) },
	Savanna = { Body = "CrateSavanna", Move = "Sway", Knock = "Stomp", Pitch = 1.3, Crack = "Burst", Burst = "Dust", Tone = "ffb04a", Light = "ffb35a", Bits = { "d59a4a", "e8b765", "ff5a2e", "ffd84a" }, Count = 26, Up = 9, Lid = Vector3.new(7, 50, 14), Turn = Vector3.new(4, 6, 3) },
	Jungle = { Body = "CrateJungle", Move = "Hop", Knock = "Stomp", Pitch = 0.85, Crack = "Quake", Burst = "Leaf", Tone = "5dff9a", Light = "4fd87a", Bits = { "8f9a86", "667060", "4fae3c", "e8b52a" }, Count = 28, Up = 7, Lid = Vector3.new(3, 40, 20), Turn = Vector3.new(5, 0, 1) },
	Reef = { Body = "CrateReef", Move = "Swell", Knock = "Bubbles1", Pitch = 1.1, Crack = "Water", Burst = "Glow", Tone = "8ff0ff", Light = "4fd8e8", Bits = { "b970ff", "8340d6", "4fe0e8", "ffb4dc", "fff6ff" }, Count = 24, Up = 8, Lid = Vector3.new(0, 44, 26), Turn = Vector3.new(6, 0, 0) },
	Snow = { Body = "CrateSnow", Move = "Hop", Knock = "IceCrack", Pitch = 1.1, Crack = "IceBreak", Burst = "Mist", Tone = "e6f8ff", Light = "9fdcff", Bits = { "d8f0ff", "eef9ff", "8cc4ee", "ffffff" }, Count = 34, Up = 11, Lid = Vector3.new(-5, 50, 14), Turn = Vector3.new(5, 3, 2) },
	Dino = { Body = "CrateDino", Move = "Sway", Knock = "Snap", Pitch = 1.1, Crack = "Snap", Burst = "Star", Tone = "c9a8ff", Light = "b48aff", Bits = { "f7ecd2", "e9d6ae", "7b4fd8", "a8713a" }, Count = 30, Up = 9, Lid = Vector3.new(6, 56, 10), Turn = Vector3.new(4, 5, 6) },
	Toy = { Body = "CrateToy", Move = "Hop", Knock = "Winder", Pitch = 1, Crack = "Toy1", Burst = "Confetti", Tone = "ff8fc4", Light = "ff9fd8", Bits = { "35c3ff", "ff4f9a", "ffd23a", "ffffff", "8ee53f" }, Count = 36, Up = 15, Lid = Vector3.new(5, 62, 8), Turn = Vector3.new(8, 8, 2) },
	Moon = { Body = "CrateMoon", Move = "Rattle", Knock = "Bonk", Pitch = 1.2, Crack = "Hiss", Burst = "Steam", Tone = "58f0ff", Light = "8a7bff", Bits = { "e9eef8", "55608a", "58f0ff", "7a5cff" }, Count = 22, Up = 10, Lid = Vector3.new(0, 74, 2), Turn = Vector3.new(0, 9, 0) },
	Myth = { Body = "CrateMyth", Move = "Spin", Knock = "Shine", Pitch = 0.9, Crack = "Glory", Burst = "Twinkle", Tone = "ffd95e", Light = "ffd27a", Bits = { "ee7c34", "2a2036", "ffc83a", "ffd98a", "49b8ff" }, Count = 30, Up = 11, Lid = Vector3.new(-4, 58, 10), Turn = Vector3.new(3, 9, 1) },
	Rift = { Body = "CrateRift", Move = "Swell", Knock = "Tink", Pitch = 1, Crack = "IceBreak", Burst = "Twinkle", Tone = "8ff7e8", Light = "b48aff", Bits = { "35e8d0", "8ff7e8", "ff6fd0", "7a5cff", "ffffff" }, Count = 38, Up = 13, Lid = Vector3.new(0, 60, 8), Turn = Vector3.new(5, 4, 6) },
	Story = { Body = "CrateStory", Move = "Swell", Knock = "Knock", Pitch = 1, Crack = "Harp", Burst = "Twinkle", Tone = "ffe08a", Light = "ff8fc6", Bits = { "ffc93a", "ff8fc6", "f4e6c4" }, Count = 38, Up = 13, Lid = Vector3.new(0, 60, 8), Turn = Vector3.new(5, 4, 6) },
}
local GOLD: Kind = { Body = "GoldCrate", Move = "Hop", Knock = "Knock", Pitch = 1, Crack = "Burst", Burst = "Coin", Tone = "ffe25a", Light = "ffe27a", Bits = { "ffd84a", "f2a21c", "fff0a8" }, Count = 24, Up = 9, Lid = Vector3.new(6, 50, 16), Turn = Vector3.new(7, 0, 4) }
local PLAIN: Kind = { Body = "Crate", Move = "Hop", Knock = "Knock", Pitch = 1, Crack = "Burst", Burst = "Dust", Tone = "ffe7bd", Light = "9fd4ff", Bits = { "d99a55", "a9683a", "e8b878" }, Count = 20, Up = 8, Lid = Vector3.new(6, 50, 16), Turn = Vector3.new(7, 0, 4) }

local function egg(body: string, tone: string, light: string, burst: string, bits: { string }): Kind
	return { Body = body, Move = "Sway", Knock = "Snap", Pitch = 1.25, Crack = "Snap", Burst = burst, Tone = tone, Light = light, Bits = bits, Count = 34, Up = 12, Lid = Vector3.new(5, 60, 10), Turn = Vector3.new(5, 5, 6) }
end
local packs: { [string]: Kind } = {
	EggLucky = egg("EggLucky", "ff8fc4", "ffb0d6", "Heart", { "fff8ea", "ff5fa8", "ffffff", "ffb0d2" }),
	EggSpotty = egg("EggSpotty", "ffb35a", "ffc27a", "Star", { "fff6e2", "ff8a2c", "ffffff" }),
	EggStripe = egg("EggStripe", "7ff0ff", "4fd8e8", "Star", { "e6fdff", "22b8c8", "0f8ea6" }),
	EggCandy = egg("EggCandy", "ff9ccb", "ff9fd8", "Confetti", { "fff4fa", "ff6fae", "ffc4de" }),
	EggGolden = egg("EggGolden", "ffe25a", "ffe27a", "Coin", { "ffcf2e", "e89c12", "ff4a5e", "fff0a8" }),
	EggCrystal = egg("EggCrystal", "bff4ff", "9fe8ff", "Twinkle", { "b8f2ff", "7fe0ff", "e8fbff" }),
	EggCosmic = egg("EggCosmic", "b48aff", "8a6bff", "Twinkle", { "2c1f78", "5b2fb8", "b04fe0", "ffcf5a" }),
	EggRainbow = egg("EggRainbow", "fff3a0", "ffd0f0", "Confetti", { "ff5a5a", "ffe04a", "63d94f", "45b8ff", "9a6bff" }),
	EggDream = egg("EggDream", "b9a8ff", "7a7cff", "Star", { "33429e", "7a5cff", "ffffff", "ffe98a" }),
	CrateMix = { Body = "CrateMix", Move = "Rattle", Knock = "Bubbles1", Pitch = 0.9, Crack = "Geyser", Burst = "Steam", Tone = "9dffc4", Light = "b48aff", Bits = { "7dffb0", "ff7fc8", "58f0ff", "ffc83a" }, Count = 34, Up = 14, Lid = Vector3.new(0, 72, 3), Turn = Vector3.new(1, 10, 0) },
}

local Kinds = {}

function Kinds.of(name: string, gold: boolean, pack: string?): Kind
	if pack and packs[pack] then
		return packs[pack]
	elseif gold then
		return GOLD
	end
	local world = Animals.ByName[name].World
	return if Worlds.Index[world] then kinds[world] else PLAIN
end

return Kinds
