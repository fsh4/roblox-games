--!strict
local Worlds = require(script.Parent.Worlds)

export type Step = { Key: string, Rides: number, Lobby: string?, Road: string?, From: number? }

local Intro = {}

Intro.Steps = {
	{ Key = "Shop", Rides = 2 },
	{ Key = "Train", Rides = 2 },
	{ Key = "Goal", Rides = 2 },
	{ Key = "Nest", Rides = 3, Lobby = "Egg Nest" },
	{ Key = "Cube", Rides = 3, Road = "Curiosity Blocks" },
	{ Key = "Sell", Rides = 4, Lobby = "Sell" },
	{ Key = "Pen", Rides = 4 },
	{ Key = "Bar", Rides = 4 },
	{ Key = "Nap", Rides = 4, Road = "Sleeping Animals" },
	{ Key = "Gift", Rides = 5, Lobby = "Daily Gift" },
	{ Key = "Thief", Rides = 5, Road = "Coin Thief" },
	{ Key = "Book", Rides = 6, Lobby = "Index" },
	{ Key = "Trick", Rides = 6, Road = "Animal Powers" },
	{ Key = "Events", Rides = 7, Lobby = "World Events" },
	{ Key = "Storm", Rides = 7 },
	{ Key = "Quests", Rides = 8, Lobby = "Quests" },
	{ Key = "Dust", Rides = 8, Road = "Dust Clouds" },
	{ Key = "Trade", Rides = 9 },
	{ Key = "Chase", Rides = 9, Road = "Chasers" },
	{ Key = "Buck", Rides = 10, Road = "Bucking Animals", From = Worlds.List[Worlds.Index.Savanna].From },
} :: { Step }
Intro.Road = { "Cube", "Nap", "Thief", "Trick", "Storm", "Dust", "Chase", "Buck" }

local steps: { [string]: Step } = {}
for _, step in Intro.Steps do
	steps[step.Key] = step
end

function Intro.on(profile: any, key: string): boolean
	if profile == nil then
		return false
	end
	local step = steps[key]
	return profile.Open == true or profile.Runs >= step.Rides or (step.From ~= nil and profile.Best >= step.From)
end

function Intro.from(key: string): number
	return steps[key].Rides
end

function Intro.shut(profile: any): { [string]: boolean }?
	local list = {}
	for _, key in Intro.Road do
		if not Intro.on(profile, key) then
			list[key] = true
		end
	end
	return if next(list) then list else nil
end

return Intro
