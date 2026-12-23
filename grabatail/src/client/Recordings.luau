--!strict
export type Song = { Id: number, Loud: number }
export type Effect = { Id: number, From: number }

local Recordings = {}

Recordings.Songs = {
	Fair = { { Id = 9038555993, Loud = -21.7 }, { Id = 9038555715, Loud = -18.3 } },
	Meadow = { { Id = 9038555238, Loud = -17.2 }, { Id = 9038554357, Loud = -16.1 } },
	Savanna = { { Id = 1847430117, Loud = -17.3 } },
	Jungle = { { Id = 9042947779, Loud = -11.6 } },
	Snow = { { Id = 9042950083, Loud = -14 } },
	Dino = { { Id = 9039542396, Loud = -14.7 } },
	Moon = { { Id = 9044770193, Loud = -19.7 } },
} :: { [string]: { Song } }

Recordings.Effects = {
	Quack = { Id = 1840105521, From = 1.16 },
	Burst = { Id = 9126242455, From = 0.26 },
	Knock = { Id = 9120885460, From = 0 },
	Build = { Id = 9114756156, From = 0 },
	Jackpot = { Id = 9045807588, From = 0 },
} :: { [string]: Effect }

function Recordings.list(): { [string]: string }
	local list = {}
	for name, effect in Recordings.Effects do
		list[name] = "rbxassetid://" .. effect.Id
	end
	for name, songs in Recordings.Songs do
		for index, song in songs do
			list[name .. index] = "rbxassetid://" .. song.Id
		end
	end
	return list
end

return Recordings
