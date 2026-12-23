--!strict
export type Song = { Id: number, Loud: number, From: number, Till: number, Back: number? }
export type Effect = { Id: number, From: number, To: number, Loud: number }

local Recordings = {}

Recordings.Songs = {
	Fair = {
		{ Id = 9039987814, Loud = -14.2, From = 0.2, Till = 123 },
		{ Id = 9039990196, Loud = -17.6, From = 0.15, Till = 136.5 },
		{ Id = 9039993970, Loud = -16.2, From = 7.95, Till = 126 },
	},
	Stampede = { { Id = 1841463768, Loud = -10.8, From = 0, Till = 116.95, Back = 44.49 } },
	Meadow = {
		{ Id = 9039987815, Loud = -13.2, From = 44.6, Till = 122 },
		{ Id = 9039541555, Loud = -15.7, From = 0.35, Till = 129.5 },
	},
	Savanna = {
		{ Id = 1845522694, Loud = -11.4, From = 0.38, Till = 148.5 },
		{ Id = 9045673111, Loud = -12.7, From = 0.25, Till = 87 },
	},
	Jungle = { { Id = 9043054071, Loud = -15.4, From = 46.55, Till = 135.25, Back = 76.07 } },
	Snow = {
		{ Id = 9046270977, Loud = -15.3, From = 0.1, Till = 103.5 },
		{ Id = 9046273838, Loud = -15.6, From = 0.1, Till = 94.5 },
	},
	Dino = {
		{ Id = 1847645755, Loud = -12.3, From = 4.92, Till = 110 },
		{ Id = 1839444520, Loud = -10.4, From = 0, Till = 120 },
	},
	Moon = { { Id = 9046277134, Loud = -15.4, From = 0.1, Till = 97.45, Back = 51.11 } },
} :: { [string]: { Song } }

Recordings.Effects = {
	Quack = { Id = 1840105521, From = 1.16, To = 1.6, Loud = -19.8 },
	Burst = { Id = 9126242455, From = 0.26, To = 1.47, Loud = -15.9 },
	Knock = { Id = 9120885460, From = 0, To = 0.8, Loud = -25.8 },
	Build = { Id = 9114756156, From = 0, To = 1.25, Loud = -20.9 },
	Jackpot = { Id = 9045807588, From = 0, To = 1.95, Loud = -9.4 },
	Coins = { Id = 127645268874265, From = 0, To = 1.6, Loud = -20.4 },
	Pig1 = { Id = 9117344600, From = 0.02, To = 1.5, Loud = -14.1 },
	Pig2 = { Id = 9117351896, From = 0.05, To = 0.75, Loud = -20.6 },
	Pig3 = { Id = 9117351084, From = 0.05, To = 0.74, Loud = -23.7 },
	Sheep1 = { Id = 9119066036, From = 0.08, To = 0.95, Loud = -13.5 },
	Sheep2 = { Id = 9119065845, From = 1.48, To = 3, Loud = -11.7 },
	Sheep3 = { Id = 9119066777, From = 0.12, To = 1, Loud = -19.9 },
	Goat1 = { Id = 9113443288, From = 0.02, To = 0.7, Loud = -26.2 },
	Goat2 = { Id = 9113442862, From = 0.28, To = 1.05, Loud = -24.9 },
	Hen1 = { Id = 9112824481, From = 0.38, To = 1.2, Loud = -29.3 },
	Hen2 = { Id = 9112824481, From = 2.98, To = 4.3, Loud = -25.3 },
	Elephant1 = { Id = 9114300941, From = 0.7, To = 1.85, Loud = -16.9 },
	Elephant2 = { Id = 9114300947, From = 1.42, To = 3.85, Loud = -12.9 },
	Lion1 = { Id = 9116302511, From = 0.05, To = 1.1, Loud = -12.8 },
	Lion2 = { Id = 9116302323, From = 0.02, To = 1, Loud = -15.6 },
	Tiger1 = { Id = 9120038606, From = 0.12, To = 1.9, Loud = -14.2 },
	Tiger2 = { Id = 9120038597, From = 0.12, To = 2.4, Loud = -18.4 },
	Cub = { Id = 9116288510, From = 0.85, To = 1.75, Loud = -12.5 },
	Bear = { Id = 9117733732, From = 0.24, To = 1, Loud = -12.8 },
	Penguin1 = { Id = 9117282528, From = 0.02, To = 0.55, Loud = -22.4 },
	Penguin2 = { Id = 9117282431, From = 0.34, To = 2.7, Loud = -16.4 },
	Peacock1 = { Id = 9117257446, From = 0.08, To = 0.6, Loud = -18.8 },
	Peacock2 = { Id = 9117257074, From = 0.46, To = 1.15, Loud = -15.5 },
	Guinea1 = { Id = 9114684783, From = 0.14, To = 0.75, Loud = -19.6 },
	Guinea2 = { Id = 9114684818, From = 1.1, To = 1.5, Loud = -18.4 },
	Croc = { Id = 9113985466, From = 0.1, To = 1.9, Loud = -13.9 },
	Bull1 = { Id = 9113636868, From = 0, To = 0.5, Loud = -30.1 },
	Bull2 = { Id = 9113636729, From = 0, To = 0.6, Loud = -31.6 },
	Titan = { Id = 9113985604, From = 0.02, To = 2.9, Loud = -15.2 },
	Bird2 = { Id = 9117890291, From = 0.38, To = 1.65, Loud = -19.3 },
	Wolf = { Id = 9120790529, From = 0.22, To = 2.7, Loud = -8.1 },
	Deep = { Id = 9126210261, From = 4.28, To = 5.7, Loud = -26.1 },
	Yelp = { Id = 9113951583, From = 0.02, To = 1, Loud = -25.1 },
} :: { [string]: Effect }

return Recordings
