--!strict
local Loudness = require(script.Parent.Loudness)
local Recordings = require(script.Parent.Recordings)

local Mix = { Song = { Fair = -26.5, Stampede = -23.5, Chase = -22.5 } :: { [string]: number }, Run = -23.2, Voice = -18 }

local goal: { [string]: number } = {
	Hover = -34, Click = -26, Open = -26.5, Close = -29.5, No = -24.5, Buy = -21.5, Sell = -21.5, Count = -25.5, Hello = -21.5, Coins = -23.5,
	Coin = -25.5, Honey = -20.5, Hitch = -19.5, New = -20.5, Record = -19.5, Lucky = -19.5, World = -19.5, Safe = -19.5, Jackpot = -19.5, Build = -19.5, Burst = -19.5, Knock = -21,
	Grab = -21, Yank = -18.5, Swoosh = -18, Leap = -24, Latch = -19, Land = -22, Chain = -20.5, Perfect = -19.5, Boost = -16, Swing = -22.5, Snore = -22,
	Warn = -22.5, Mad = -19.5, Tumble = -21, Swipe = -20.5, Smash = -20, Bonk = -19, Splat = -19, Cannon = -19,
	Tame = -20, Room = -20, Rush = -19.5, Near = -23, Gate = -20.5, Power = -20.5, Chest = -20.5, Bell = -24, Heart = -21, Step = -22, Rep = -25,
	Bubble = -22, Pop = -19.5, Quest = -20.5, Put = -25, Ask = -22.5, Trade = -20.5,
	Stomp = -17, Growl = -19, BigRoar = -15.5, Thunder = -17, Snap = -17, Quake = -18, Riser = -20, DragonRoar = -15.5, Flames = -18, Sweep = -20, Harp = -20, Shine = -22,
	Yahoo = -21, Thud = -18.5, Bloom = -17, Cube = -19, Reel = -27, Grow = -17.5, Sneak = -21.5, Hoof = -23, Sleigh = -21, Gale = -22, IceCrack = -18, IceBreak = -17, Boomer = -15.5, Trumpet = -16, Avalanche = -18.5, Hunt = -16.5, TigerRoar = -15.5, Slash = -17,
	Geyser = -18.5, Plunge = -16.5, Zap1 = -20, Zap2 = -20, Zap3 = -20, Goo = -21, Gong = -19, Suck = -20, Glory = -18, Whalesong = -16.5, Whip = -20,
	AirMeadow = -30, AirCity = -33, AirSavanna = -32, AirJungle = -30, AirReef = -30, AirSnow = -30, AirDino = -34, AirMoon = -35, AirMyth = -30, AirRift = -33, AirStory = -32, Page = -18, Shard = -21, Tink = -20, Swish = -19, Primal = -16.5, Chimes = -24,
	Rumble = -25, Comet = -20.5, Rainfall = -28, Suds = -33, Duck = -25, Vortex = -31, Hum = -34,
	Gallop = -24, Slide = -31.5, Wind = -26,
}
local cache: { [string]: number } = {}

function Mix.level(name: string): number
	local found = cache[name]
	if not found then
		local record = Recordings.Effects[name]
		local loud = if record then record.Loud else Loudness[name] or -18
		found = math.clamp(10 ^ (((goal[name] or Mix.Voice) - loud) / 20), 0.02, 9)
		cache[name] = found
	end
	return found
end

function Mix.song(name: string, loud: number): number
	return 10 ^ (((Mix.Song[name] or Mix.Run) - loud) / 20)
end

return Mix
