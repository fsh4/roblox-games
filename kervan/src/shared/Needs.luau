--!strict
-- Water and food on the road. The air temperature follows the sun (cold before dawn, hottest after noon), the
-- weather pushes it up or down, and shade pulls it toward mild. Heat dries you out; cold makes you hungry, and
-- under Camp.COLD it takes your warmth (Camp.luau).
local Needs = {}

Needs.WATER_MIN = 14 -- minutes from full water to empty at 25 C, walking
Needs.FOOD_MIN = 22 -- minutes from full food to empty, walking
Needs.SHADE = 26 -- what shade pulls the air toward
Needs.WEATHER_TEMP = { Heat = 9, Sandstorm = 3, Storm = -5, Rain = -10 } :: { [string]: number }

Needs.NIGHT_DROP = 1.5 -- the sand loses its heat fast after dark: the cool half of the day is this much colder
Needs.ROOF_NIGHT = 0.6 -- walls and a tent hold more of the day's warmth than shade takes off the noon

-- the outdoor air at an hour of the day, before weather: 44 C at 14:00, about -1 C at 2:00
function Needs.sunTemp(hour: number): number
	local t = 26 + 18 * math.cos(2 * math.pi * (hour - 14) / 24)
	if t < 26 then
		t = 26 - (26 - t) * Needs.NIGHT_DROP
	end
	return t
end

function Needs.temperature(hour: number, weather: string?, level: number?, sheltered: boolean?): number
	local t = Needs.sunTemp(hour) + (Needs.WEATHER_TEMP[weather or ""] or 0) * (level or 0)
	if sheltered then
		t += (Needs.SHADE - t) * (if t < Needs.SHADE then Needs.ROOF_NIGHT else 0.45)
	end
	return t
end

-- how fast you dry out at a temperature (1 = 25 C)
function Needs.heatFactor(temp: number): number
	return math.clamp(0.55 + (temp - 20) / 22, 0.45, 2.2)
end

-- how fast you get hungry at a temperature (the cold burns food)
function Needs.coldFactor(temp: number): number
	return 1 + math.clamp((15 - temp) / 20, 0, 0.6)
end

-- points lost per second: running doubles water and adds half to food, riding saves a little water
function Needs.rates(temp: number, running: boolean?, riding: boolean?): (number, number)
	local water = 100 / (Needs.WATER_MIN * 60) * Needs.heatFactor(temp)
	local food = 100 / (Needs.FOOD_MIN * 60) * Needs.coldFactor(temp)
	if running then
		water *= 2
		food *= 1.5
	elseif riding then
		water *= 0.8
	end
	return water, food
end

-- the camel: feed and water drain with the road it covers (Dead Rails coal). Empty bars slow it to a crawl.
Needs.CAMEL_FEED_KM = 9 -- km of trotting on a full feed bar
Needs.CAMEL_WATER_KM = 7 -- km of trotting on full water at 30 C (cooler air: further)
Needs.CAMEL_LOW = 25 -- below this: no gallop
Needs.CAMEL_CRAWL = 0.55 -- nearly empty: this share of walking speed, no trot
Needs.CAMEL_WEAK = 8 -- below this: crawl
Needs.CAMEL_UP = 15 -- a camel that went down gets up once both bars are back over this
Needs.CAMEL_PROMISE = 20 -- below this the next houses are sure to hold what it needs

function Needs.gaitCost(speed: number, walk: number, gallop: number): number
	if speed > (walk + gallop) / 2 then
		return 1.8
	elseif speed > walk + 1 then
		return 1
	end
	return 0.7
end

-- points lost for `studs` of road at a gait cost and temperature (km = studs per km)
function Needs.camelDrain(studs: number, km: number, cost: number, temp: number): (number, number)
	local feed = studs / (Needs.CAMEL_FEED_KM * km) * 100 * cost
	local water = studs / (Needs.CAMEL_WATER_KM * km) * 100 * cost * Needs.heatFactor(temp)
	return feed, water
end

-- the fastest a camel will go on its bars: "gallop", "trot", "crawl" or "down" (empty: it lies down
-- and will not get up until fed and watered past CAMEL_UP; wasDown keeps it down until then)
function Needs.camelCap(feed: number, water: number, wasDown: boolean?): string
	if feed <= 0 or water <= 0 or (wasDown and (feed < Needs.CAMEL_UP or water < Needs.CAMEL_UP)) then
		return "down"
	elseif feed < Needs.CAMEL_WEAK or water < Needs.CAMEL_WEAK then
		return "crawl"
	elseif feed < Needs.CAMEL_LOW or water < Needs.CAMEL_LOW then
		return "trot"
	end
	return "gallop"
end

-- a word and a colour key for the HUD
function Needs.feel(temp: number): (string, string)
	if temp >= 40 then
		return "SCORCHING", "hot"
	elseif temp >= 32 then
		return "HOT", "warm"
	elseif temp >= 18 then
		return "MILD", "mild"
	elseif temp >= 8 then
		return "COOL", "cool"
	elseif temp >= 0 then
		return "COLD", "cold"
	end
	return "FREEZING", "cold"
end

return Needs
