--!strict
export type Kit = { Back: string, Wall: string, Wide: number, Thick: number, Spin: number, Speed: number, Puff: string, Mote: string, Dust: string, Hit: string, Color: string?, Second: string?, Flicker: boolean? }

local Kits: { [string]: Kit } = {
	Fire = { Back = "Gold", Wall = "Fire", Wide = 2.7, Thick = 0.5, Spin = -0.9, Speed = 1.6, Puff = "Flame", Mote = "Ember", Dust = "ffb070", Hit = "Flames", Color = "ff8a2a", Second = "ffd84a" },
	Water = { Back = "Halo", Wall = "Foam", Wide = 2.5, Thick = 0.42, Spin = 0.8, Speed = 1.8, Puff = "Foam", Mote = "Foam", Dust = "dff6ff", Hit = "Plunge" },
	Ice = { Back = "Crown", Wall = "Rain", Wide = 2.7, Thick = 0.5, Spin = 0.25, Speed = 0.7, Puff = "Mist", Mote = "Twinkle", Dust = "f4fbff", Hit = "IceBreak" },
	Moon = { Back = "Disc", Wall = "Aurora", Wide = 1.9, Thick = 0.6, Spin = 0, Speed = 0.3, Puff = "Mist", Mote = "Twinkle", Dust = "c8d0ff", Hit = "Quake" },
	Magic = { Back = "Rune", Wall = "Aurora", Wide = 2.4, Thick = 0.55, Spin = 0.45, Speed = 0.6, Puff = "Glow", Mote = "Twinkle", Dust = "f0d8ff", Hit = "Boomer" },
	Wild = { Back = "Swirl", Wall = "Veil", Wide = 2.6, Thick = 0.55, Spin = -0.9, Speed = 1, Puff = "Leaves", Mote = "Leaf", Dust = "d8e8b8", Hit = "Quake" },
	Storm = { Back = "Storm", Wall = "Arc", Wide = 2.9, Thick = 0.4, Spin = 0.2, Speed = 0, Puff = "Smoke", Mote = "Spark", Dust = "a8c8b8", Hit = "Thunder", Flicker = true },
	Gold = { Back = "Seal", Wall = "Dust", Wide = 2.4, Thick = 0.55, Spin = 0.4, Speed = 1.1, Puff = "Star", Mote = "Coin", Dust = "ffe9a8", Hit = "Jackpot" },
	Venom = { Back = "Vortex", Wall = "Silk", Wide = 2.7, Thick = 0.5, Spin = -1.2, Speed = 0.8, Puff = "Steam", Mote = "Glow", Dust = "a8e0b8", Hit = "Geyser" },
	Space = { Back = "Galaxy", Wall = "Core", Wide = 3.2, Thick = 0.35, Spin = 0.35, Speed = 1.4, Puff = "Comet", Mote = "Twinkle", Dust = "cfe6ff", Hit = "Boomer", Color = "ffffff" },
	Toy = { Back = "Star", Wall = "Rain", Wide = 3.4, Thick = 0.5, Spin = 0.5, Speed = 1.2, Puff = "Confetti", Mote = "Confetti", Dust = "ffd8ea", Hit = "Arcade1" },
	Opal = { Back = "Prism", Wall = "Aurora", Wide = 2.9, Thick = 0.5, Spin = 0.4, Speed = 0.7, Puff = "Star", Mote = "Twinkle", Dust = "d8fff8", Hit = "IceBreak", Second = "ff9be0" },
	Polar = { Back = "Halo", Wall = "Silk", Wide = 2.6, Thick = 0.5, Spin = 0.3, Speed = 0.4, Puff = "Mist", Mote = "Twinkle", Dust = "d8c8ff", Hit = "Boomer", Second = "8ff7e8" },
	Amber = { Back = "Gold", Wall = "Fire", Wide = 2.8, Thick = 0.45, Spin = -0.6, Speed = 1.3, Puff = "Flame", Mote = "Ember", Dust = "ffd8a0", Hit = "Quake", Color = "ffb02e", Second = "ffe27a" },
	Astral = { Back = "Seal", Wall = "Rain", Wide = 2.6, Thick = 0.4, Spin = 0.25, Speed = 0.8, Puff = "Star", Mote = "Twinkle", Dust = "fff3c4", Hit = "Boomer", Second = "8a9cff" },
	Jest = { Back = "Halo", Wall = "Veil", Wide = 2.7, Thick = 0.5, Spin = 0.3, Speed = 0.5, Puff = "Confetti", Mote = "Twinkle", Dust = "e8d8ff", Hit = "Boomer", Color = "b58cff", Second = "ff8fc6" },
	Clock = { Back = "Seal", Wall = "Dust", Wide = 2.8, Thick = 0.5, Spin = 0.25, Speed = 0.9, Puff = "Star", Mote = "Coin", Dust = "ffe2b0", Hit = "Gong", Color = "ffb83a", Second = "ff7a5a" },
	Lamp = { Back = "Halo", Wall = "Aurora", Wide = 2.6, Thick = 0.55, Spin = 0.2, Speed = 0.5, Puff = "Glow", Mote = "Ember", Dust = "ffe9c0", Hit = "Boomer", Color = "ffb04a", Second = "39d6d6" },
	Crayon = { Back = "Spiral", Wall = "Smear", Wide = 2.7, Thick = 0.45, Spin = -0.8, Speed = 0.8, Puff = "Confetti", Mote = "Confetti", Dust = "ffe0f0", Hit = "Arcade1", Color = "ff8fc6", Second = "7ad8ff" },
	Quill = { Back = "Seal", Wall = "Aurora", Wide = 2.8, Thick = 0.5, Spin = 0.25, Speed = 0.7, Puff = "Star", Mote = "Twinkle", Dust = "fff3d2", Hit = "Boomer", Color = "ffe9a8", Second = "ff9be0" },
}

return Kits
