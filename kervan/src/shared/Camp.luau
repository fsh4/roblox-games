--!strict
-- 8c camp and night. A fire burns what you feed it and warms whoever stands near; a pitched tent is a roof and a
-- bed. The desert night is cold: under COLD a body loses health (Needs.coldHurt). Sleeping
-- in a tent makes the night pass faster for the whole caravan (more sleepers, faster), heals a little and slows
-- thirst and hunger.
local Camp = {}

Camp.FUEL = { Firewood = 150, Brushwood = 45, DryGrass = 20 } :: { [string]: number } -- seconds of fire
Camp.FIRE_MAX = 360
Camp.FIRE_RADIUS = 18 -- studs of warmth around the stones
Camp.FIRE_HEAT = 26 -- degrees the fire adds at the stones
Camp.FIRE_REACH = 10 -- this close to a fire you feed it instead of lighting a new one
Camp.FIRE_GAP = 6 -- a new fire needs this much room from another
Camp.EMBERS = 20 -- the last seconds glow at half heat
Camp.CARRY_HEAT = { Torch = 5, FirePot = 9 } :: { [string]: number }
Camp.RIDE_HEAT = 0 -- riding is no shelter: the night wind gets you on a camel too (breeds may add a little)

Camp.COLD = 8 -- under this a body loses warmth
Camp.WARM = 14 -- over this it gets warmth back
Camp.CHILL_TIME = 80 -- seconds from warm to frozen, 8 degrees under COLD
Camp.THAW_TIME = 30 -- seconds from frozen to warm by a good fire

Camp.SLEEP_FROM, Camp.SLEEP_TO = 19, 5 -- hours you can sleep
Camp.SLEEP_SPEED = 6 -- how much faster the night runs with the whole caravan asleep
Camp.SLEEP_DRAIN = 0.35 -- thirst and hunger drain at this share while asleep
Camp.SLEEP_HEAL = 0.6 -- health a second while asleep
Camp.BEDS = 2 -- sleepers a tent holds

-- degrees a fire adds `dist` studs away with `fuel` seconds left
function Camp.heat(dist: number, fuel: number): number
	if fuel <= 0 or dist >= Camp.FIRE_RADIUS then
		return 0
	end
	local h = Camp.FIRE_HEAT * (1 - dist / Camp.FIRE_RADIUS) ^ 0.6
	if fuel < Camp.EMBERS then
		h *= 0.5
	end
	return h
end

-- warmth points (of 100) gained or lost a second at a felt temperature
function Camp.warmthRate(temp: number): number
	if temp < Camp.COLD then
		return -100 / Camp.CHILL_TIME * math.clamp((Camp.COLD - temp) / 8, 0.35, 2)
	elseif temp >= Camp.WARM then
		return 100 / Camp.THAW_TIME * math.clamp(0.5 + (temp - Camp.WARM) / 12, 0.5, 1.5)
	end
	return 0
end

-- how fast the clock runs with `sleepers` of `total` players asleep
function Camp.timeScale(sleepers: number, total: number): number
	if sleepers <= 0 or total <= 0 then
		return 1
	end
	return 1 + (Camp.SLEEP_SPEED - 1) * math.min(sleepers / total, 1)
end

function Camp.canSleep(hour: number): boolean
	return hour >= Camp.SLEEP_FROM or hour < Camp.SLEEP_TO
end

-- 150 -> "2:30"
function Camp.clock(seconds: number): string
	local s = math.max(0, math.floor(seconds + 0.5))
	return string.format("%d:%02d", s // 60, s % 60)
end

return Camp
