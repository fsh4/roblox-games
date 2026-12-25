--!strict
local Comet = require(script.Parent.Comet)
local D = require(script.Parent.Director)
local Pull = require(script.Parent.Pull)

local function ring(names: { string }, count: number, near: number, far: number, small: number, big: number, seed: number, lane: number?): D.Scatter
	return { Names = names, Count = count, Near = near, Far = far, Size = { small, big }, Seed = seed, Lane = lane, Rear = true }
end

local rows: { Pull.Hero } = {
	{ Name = "TRex", Theme = "Rain", Kit = "Storm", Size = 6, Tone = "a8ffb8", Colors = { "7be84a", "ffffff", "ffe27a", "b8ffcf" }, Enter = "Jump", Voice = "BigRoar", Call = "Stomp",
		Scatter = { ring({ "FernTree", "JungleTree" }, 26, 300, 560, 2.4, 4, 5, 110) } },
	{ Name = "Dragon", Theme = "Storm", Kit = "Fire", Size = 5, Tone = "ffb24a", Colors = { "ff7a1f", "ffd84a", "ffffff", "ff4a2a" }, Enter = "Fly", Voice = "DragonRoar", Call = "Flames",
		Scatter = { ring({ "DarkRock", "RedRock" }, 24, 280, 560, 5, 10, 7, 120) } },
	{ Name = "Unicorn", Theme = "Dream", Kit = "Magic", Size = 5.2, Tone = "ff9fe0", Colors = { "ff9fd8", "a9dcff", "ffffff", "ffe27a", "c79bff" }, Enter = "Jump", Voice = "Hoof", Call = "Shine",
		Scatter = { ring({ "Crystal", "Mushroom", "Bush" }, 26, 220, 480, 3, 6, 31, 100) } },
	{ Name = "Mammoth", Theme = "Frost", Kit = "Ice", Size = 5.4, Tone = "bfe6ff", Colors = { "bfe6ff", "ffffff", "8fd0ff", "eaf8ff" }, Enter = "Jump", Voice = "Trumpet", Call = "IceCrack", Pitch = 0.85,
		Scatter = { ring({ "SnowPine", "SnowRock", "IceSpike" }, 30, 290, 600, 2.4, 5, 15, 120) } },
	{ Name = "MoonWolf", Theme = "Night", Kit = "Moon", Size = 6.6, Tone = "ffe9a0", Colors = { "ffe9a0", "9fb6ff", "ffffff", "c7a8ff" }, Enter = "Jump", Voice = "Howl", Call = "Shine",
		Scatter = { ring({ "Pine" }, 30, 300, 600, 2.4, 4, 18, 120) } },
	{ Name = "Tiger", Theme = "Grove", Kit = "Wild", Size = 8.4, Tone = "ffc65a", Colors = { "ffc65a", "ffffff", "6fd05a", "ff8a2e" }, Enter = "Jump", Voice = "TigerRoar", Call = "Growl",
		Scatter = { ring({ "JungleTree", "Palm", "FernTree" }, 30, 260, 560, 2, 3.4, 22, 120) } },
	{ Name = "Elephant", Theme = "Sunset", Kit = "Water", Size = 5.4, Tone = "ffd27a", Colors = { "ffd27a", "ffffff", "8fdcff", "ff9f43" }, Enter = "Jump", Voice = "Trumpet", Call = "Geyser",
		Scatter = { ring({ "Acacia", "Baobab" }, 24, 290, 600, 2, 3.4, 25, 120) } },
	{ Name = "GarbageKing", Theme = "Dusk", Kit = "Gold", Size = 6, Tone = "ffd84a", Colors = { "ffd84a", "ffffff", "ff9a3a", "8fd4f0" }, Enter = "Jump", Voice = "BigRoar", Call = "Jackpot", Pitch = 1.15,
		Scatter = { ring({ "TowerA", "TowerB", "TowerC", "GlassTower" }, 26, 330, 600, 2.4, 4, 5) } },
	{ Name = "Mermaid", Theme = "Reef", Kit = "Water", Size = 6, Tone = "8af0ff", Colors = { "ff8ac8", "8af0ff", "ffffff", "ffd84a" }, Enter = "Rise", Voice = "Harp", Call = "Bubbles1",
		Scatter = { ring({ "SeaRock", "CoralPink", "CoralGold", "TubeCoral", "Kelp" }, 34, 230, 520, 3, 6, 31, 100) } },
	{ Name = "Kraken", Theme = "Abyss", Kit = "Water", Size = 4.6, Tone = "b48aff", Colors = { "8a4ae8", "ffffff", "ff7ac0", "8fd8f0" }, Enter = "Rise", Voice = "BigRoar", Call = "Plunge", Pitch = 0.7,
		Scatter = { ring({ "SeaRock", "DarkRock" }, 18, 380, 620, 5, 10, 12) } },
	{ Name = "Yeti", Theme = "Aurora", Kit = "Ice", Size = 4.6, Tone = "7ad8ff", Colors = { "7ad8ff", "ffffff", "4a9ae0", "dcecfb" }, Enter = "Jump", Voice = "BigRoar", Call = "IceBreak", Pitch = 0.9,
		Scatter = { ring({ "SnowPine", "SnowRock" }, 34, 300, 620, 2.4, 4.4, 8, 120) } },
	{ Name = "Brachiosaurus", Theme = "Fern", Kit = "Wild", Size = 6, Tone = "b8f07a", Colors = { "b8f07a", "ffffff", "ffd84a", "ff9ad0" }, Enter = "Jump", Voice = "Whalesong", Call = "Quake",
		Scatter = { ring({ "FernTree", "JungleTree", "DarkRock" }, 30, 380, 620, 4, 7, 41) } },
	{ Name = "ClawMachine", Theme = "Arcade", Kit = "Toy", Size = 5, Tone = "ff6ab0", Colors = { "ff6ab0", "ffd84a", "ffffff", "6ae0ff" }, Enter = "Jump", Voice = "Jackpot", Call = "Arcade2",
		Scatter = { ring({ "ToyBlocks", "Dice", "StackRings", "ToyDuck" }, 24, 300, 580, 3, 6, 21) } },
	{ Name = "CometFox", Theme = "Comet", Kit = "Space", Size = 7, Tone = "8ae0ff", Colors = { "8ae0ff", "ffffff", "c08aff", "ffd84a" }, Enter = "Jump", Voice = "Howl", Call = "Shine", Pitch = 1.35 },
	{ Name = "Kitsune", Theme = "Shrine", Kit = "Magic", Size = 6, Tone = "8ae0ff", Colors = { "8ae0ff", "ffffff", "ff8a4a", "ffd84a" }, Enter = "Jump", Voice = "Harp", Call = "Flames",
		Scatter = { ring({ "MapleRed", "MapleGold", "StoneLantern" }, 32, 300, 600, 3, 6, 17, 120) } },
	{ Name = "Phoenix", Theme = "Ember", Kit = "Fire", Size = 6, Tone = "ffb04a", Colors = { "ff7a1f", "ffd84a", "ffffff", "ff4a2a" }, Enter = "Fly", Voice = "Screech", Call = "Flames", Pitch = 0.8,
		Scatter = { ring({ "MythPillar", "DarkRock", "RedRock" }, 26, 290, 600, 4, 8, 23, 110) } },
	{ Name = "Hydra", Theme = "Swamp", Kit = "Venom", Size = 5, Tone = "8aff5a", Colors = { "8aff5a", "ffffff", "2aa06a", "d8ff6a" }, Enter = "Jump", Voice = "BigRoar", Call = "Hiss",
		Scatter = { ring({ "GiantTree", "JungleTree", "FernTree" }, 26, 340, 620, 2, 3.4, 31, 150) } },
	{ Name = "WorldSerpent", Theme = "Fjord", Kit = "Storm", Size = 4, Tone = "4ae0d0", Colors = { "4ae0d0", "ffd84a", "ffffff", "2a8ab0" }, Enter = "Rise", Voice = "BigRoar", Call = "Plunge", Pitch = 0.75,
		Scatter = { ring({ "SnowRock", "IceSpike", "SeaRock" }, 20, 460, 660, 6, 12, 9) } },
	{ Name = "OpalPanther", Theme = "Opal", Kit = "Opal", Size = 5, Tone = "8ff7e8", Colors = { "8ff7e8", "ff9be0", "ffffff", "ffe9a8", "b79bff" }, Enter = "Jump", Voice = "TigerRoar", Call = "Growl", Pitch = 0.9,
		Trip = { Pool = "35e8d0", Dark = "12182c", Ash = "4a6a80", First = "ff9be0", Drift = { "RiftTeal", "RiftViolet", "RiftTeal", "RiftViolet", "RiftTeal", "RiftViolet" } },
		Scatter = { ring({ "RiftTeal", "RiftViolet", "RiftSpire", "RiftFern" }, 26, 300, 580, 3, 6, 41, 120) } },
	{ Name = "AuroraRay", Theme = "Echo", Kit = "Polar", Size = 5, Tone = "a98bff", Colors = { "8ff7e8", "b79bff", "ffffff", "6ff0c8" }, Enter = "Fly", Voice = "Whalesong", Call = "Shine", Pitch = 1.1,
		Trip = { Pool = "7a6cff", Dark = "14122e", Ash = "56508c", First = "5ad4ff" },
		Scatter = { ring({ "RiftViolet", "RiftSpire", "RiftShroom" }, 24, 320, 600, 3, 6, 43, 130) } },
	{ Name = "AmberRaptor", Theme = "Amber", Kit = "Amber", Size = 4.6, Tone = "ffb02e", Colors = { "ffb02e", "ffffff", "ffe27a", "8a4ac8" }, Enter = "Jump", Voice = "BigRoar", Call = "Stomp", Pitch = 1.1,
		Trip = { Pool = "ffa83a", Dark = "1c1222", Ash = "6a4c60", First = "b06bff", Drift = { "RiftGold", "RiftRock", "RiftGold", "RiftRock", "RiftGold", "RiftRock" } },
		Scatter = { ring({ "RiftGold", "RiftRock", "RiftFern", "RiftArch" }, 26, 310, 600, 3, 6, 47, 130) } },
	{ Name = "StarStag", Theme = "Heart", Kit = "Astral", Size = 4.6, Tone = "ffe9a8", Colors = { "ffe9a8", "ffffff", "8a9cff", "c79bff" }, Enter = "Jump", Voice = "Harp", Call = "Hoof", Pitch = 0.8,
		Trip = { Calm = 0.14, Pool = "8a9cff", Dark = "0e1028", Ash = "4a4e84", First = "b79bff" },
		Scatter = { ring({ "RiftSpire", "RiftTeal", "RiftViolet", "RiftGold" }, 26, 330, 620, 3, 6, 53, 130) } },
}

local Heroes: { [string]: D.Film } = {}
for _, row in rows do
	Heroes[row.Name] = if row.Trip then Comet.film(row) else Pull.film(row)
end

return Heroes
