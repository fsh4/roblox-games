--!strict
local Intro = {}

local FROM = { Calm = 3, Shop = 2, Train = 2, Goal = 2, Nest = 3, Book = 3, Gift = 3, Pen = 3, Sell = 4, Bar = 4, Quests = 4, Events = 4, Trade = 5 }

function Intro.on(profile: any, key: string): boolean
	return profile ~= nil and profile.Runs >= FROM[key]
end

function Intro.from(key: string): number
	return FROM[key]
end

return Intro
