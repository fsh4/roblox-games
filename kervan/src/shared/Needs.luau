--!strict
-- Water and the cold on the road. The air temperature follows the sun (cold before dawn, hottest after noon), the
-- weather pushes it up or down, and shade pulls it toward mild. Heat dries you out; under COLD_LINE the cold takes
-- health. The nights get colder the further the caravan goes (chill).
local Needs = {}

Needs.WATER_MIN = 14 -- minutes from full water to empty at 25 C, walking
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

-- how hard the nights bite: mild at the start of the road, full cold near the end (0..1 = share of road done)
Needs.CHILL_START = 0.45
function Needs.chill(done: number): number
	return Needs.CHILL_START + (1 - Needs.CHILL_START) * math.clamp(done, 0, 1)
end

-- chill (Needs.chill) scales how far the night falls under 18 C; nil = full cold
function Needs.temperature(hour: number, weather: string?, level: number?, sheltered: boolean?, chill: number?): number
	local t = Needs.sunTemp(hour)
	if chill and t < 18 then
		t = 18 - (18 - t) * chill
	end
	t += (Needs.WEATHER_TEMP[weather or ""] or 0) * (level or 0)
	if sheltered then
		t += (Needs.SHADE - t) * (if t < Needs.SHADE then Needs.ROOF_NIGHT else 0.45)
	end
	return t
end

-- how fast you dry out at a temperature (1 = 25 C)
function Needs.heatFactor(temp: number): number
	return math.clamp(0.55 + (temp - 20) / 22, 0.45, 2.2)
end

-- water points lost per second: running doubles it, riding saves a little
function Needs.rates(temp: number, running: boolean?, riding: boolean?): number
	local water = 100 / (Needs.WATER_MIN * 60) * Needs.heatFactor(temp)
	if running then
		water *= 2
	elseif riding then
		water *= 0.8
	end
	return water
end

-- health lost per second in the cold (under Camp's COLD line): a little at first, more the deeper it falls
-- v38 the cold bites much harder: a cold night without a fire, a tent or a torch is a real danger
Needs.COLD_LINE = 8
Needs.COLD_HURT = 1.6
function Needs.coldHurt(temp: number): number
	if temp >= Needs.COLD_LINE then
		return 0
	end
	return Needs.COLD_HURT * math.clamp((Needs.COLD_LINE - temp) / 8, 0.5, 2)
end

-- v38 how blue the cold has turned you (0..1): creeps in while freezing, fades faster once warm again
Needs.FROST_IN = 40 -- seconds of freezing to turn fully blue
Needs.FROST_OUT = 15 -- seconds of warmth to lose it all
function Needs.frost(f: number, freezing: boolean, dt: number): number
	if freezing then
		return math.min(1, f + dt / Needs.FROST_IN)
	end
	return math.max(0, f - dt / Needs.FROST_OUT)
end

-- the camel: one bar (food or water fill it) drains with the road it covers, like Dead Rails coal. Empty: it crawls, then lies down.
Needs.CAMEL_KM = 8 -- km of trotting on a full bar at 25 C (food and water both fill the one bar)
Needs.CAMEL_LOW = 25 -- below this: no gallop
Needs.CAMEL_CRAWL = 0.55 -- nearly empty: this share of walking speed, no trot
Needs.CAMEL_WEAK = 8 -- below this: crawl
Needs.CAMEL_UP = 15 -- a camel that went down gets up once its bar is back over this
Needs.CAMEL_PROMISE = 20 -- below this the next houses are sure to hold what it needs

function Needs.gaitCost(speed: number, walk: number, gallop: number): number
	if speed > (walk + gallop) / 2 then
		return 1.8
	elseif speed > walk + 1 then
		return 1
	end
	return 0.7
end

-- points lost for `studs` of road at a gait cost and temperature (km = studs per km); midday heat costs about a third more
function Needs.camelDrain(studs: number, km: number, cost: number, temp: number): number
	return studs / (Needs.CAMEL_KM * km) * 100 * cost * (1 + 0.4 * (Needs.heatFactor(temp) - Needs.heatFactor(25)))
end

-- the fastest a camel will go on its bar: "gallop", "trot", "crawl" or "down" (empty: it lies down and will not
-- get up until fed past CAMEL_UP; wasDown keeps it down until then)
function Needs.camelCap(energy: number, wasDown: boolean?): string
	if energy <= 0 or (wasDown and energy < Needs.CAMEL_UP) then
		return "down"
	elseif energy < Needs.CAMEL_WEAK then
		return "crawl"
	elseif energy < Needs.CAMEL_LOW then
		return "trot"
	end
	return "gallop"
end

-- 8d2 camel wounds (thorn scrub, scorpions), 0..100: from WOUND_SLOW the camel cannot gallop, at WOUND_DOWN it lies
-- down until treated with Camel Medicine; wounds also make it tire and thirst faster
Needs.WOUND_SLOW = 50
Needs.WOUND_DOWN = 100
Needs.WOUND_HEAL = 0.25 -- per second, on its own
Needs.THORN_MAX = 80 -- thorns alone never lay a camel down
function Needs.woundCap(cap: string, wound: number): string
	if wound >= Needs.WOUND_DOWN then
		return "down"
	elseif wound >= Needs.WOUND_SLOW and cap == "gallop" then
		return "trot"
	end
	return cap
end
function Needs.woundDrain(wound: number): number
	return 1 + math.clamp(wound, 0, 100) / 200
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
