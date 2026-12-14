--!strict
-- Water and food on the road. The air temperature follows the sun (cold before dawn, hottest after noon), the
-- weather pushes it up or down, and shade pulls it toward mild. Heat dries you out; cold makes you hungry.
local Needs = {}

Needs.WATER_MIN = 14 -- minutes from full water to empty at 25 C, walking
Needs.FOOD_MIN = 22 -- minutes from full food to empty, walking
Needs.SHADE = 26 -- what shade pulls the air toward
Needs.WEATHER_TEMP = { Heat = 9, Sandstorm = 3, Storm = -5, Rain = -10 } :: { [string]: number }

-- the outdoor air at an hour of the day, before weather: 8 C at 2:00, 44 C at 14:00
function Needs.sunTemp(hour: number): number
	return 26 + 18 * math.cos(2 * math.pi * (hour - 14) / 24)
end

function Needs.temperature(hour: number, weather: string?, level: number?, sheltered: boolean?): number
	local t = Needs.sunTemp(hour) + (Needs.WEATHER_TEMP[weather or ""] or 0) * (level or 0)
	if sheltered then
		t += (Needs.SHADE - t) * 0.45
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

-- a word and a colour key for the HUD
function Needs.feel(temp: number): (string, string)
	if temp >= 40 then
		return "SCORCHING", "hot"
	elseif temp >= 32 then
		return "HOT", "warm"
	elseif temp >= 18 then
		return "MILD", "mild"
	elseif temp >= 10 then
		return "COOL", "cool"
	end
	return "COLD", "cold"
end

return Needs
