--!strict
local Config = require(script.Parent.Config)
local Worlds = require(script.Parent.Worlds)

export type Step = { Key: string, Rides: number, Births: number?, Strict: boolean?, Lobby: string?, Road: string?, From: number? }

local Intro = {}

Intro.Steps = {
	{ Key = "Shop", Rides = 2 },
	{ Key = "Train", Rides = 2 },
	{ Key = "Goal", Rides = 2 },
	{ Key = "Cube", Rides = 4, Road = "Curiosity Blocks" },
	{ Key = "Sell", Rides = 5, Lobby = "Sell" },
	{ Key = "Pen", Rides = 3 },
	{ Key = "Bar", Rides = 4 },
	{ Key = "Nap", Rides = 5, Road = "Sleeping Animals" },
	{ Key = "Gift", Rides = 5, Lobby = "Daily Gift" },
	{ Key = "Thief", Rides = 6, Road = "Coin Thief" },
	{ Key = "Book", Rides = 6, Lobby = "Index" },
	{ Key = "Trick", Rides = 7, Road = "Animal Powers" },
	{ Key = "Events", Rides = 7, Lobby = "World Events" },
	{ Key = "Storm", Rides = 7 },
	{ Key = "Quests", Rides = 8, Lobby = "Quests" },
	{ Key = "Dust", Rides = 8, Road = "Dust Clouds" },
	{ Key = "Chase", Rides = 9, Road = "Chasers" },
	{ Key = "Buck", Rides = 10, Road = "Bucking Animals", From = Worlds.List[Worlds.Index.Savanna].From },
	{ Key = "Nest", Rides = 0, Births = 1, Lobby = "Egg Nest" },
	{ Key = "Wear", Rides = 0, Births = 1, Lobby = "Tail Slots" },
	{ Key = "Trade", Rides = 0, Births = 3, Strict = true, Lobby = "Trading" },
	{ Key = "Potion", Rides = 0, Births = 10, Strict = true, Lobby = "Potion Lab" },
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
	local ready = profile.Runs >= step.Rides and (profile.Rebirths or 0) >= (step.Births or 0)
	if step.Strict then
		return ready
	elseif key == "Nest" and profile.Egg and profile.Egg.Hatched > 0 then
		return true
	end
	return profile.Open == true or ready or (step.From ~= nil and profile.Best >= step.From)
end

function Intro.worn(profile: any): { string }
	return if Intro.on(profile, "Wear") then profile.Worn else {}
end

function Intro.from(key: string): number
	return steps[key].Rides
end

function Intro.births(key: string): number
	return steps[key].Births or 0
end

function Intro.ease(profile: any): number?
	if profile.Open == true or profile.Rebirths > 0 then
		return nil
	end
	return Config.Ease[profile.Runs + 1]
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
