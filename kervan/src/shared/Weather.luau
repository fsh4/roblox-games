--!strict
-- Journey weather: what each kind does and how the next one is picked. The server owns the clock and the dice;
-- every client reads Workspace attributes (Weather, WeatherNext, WeatherIn) and draws the same sky.
local Weather = {}

export type Kind = {
	name: string,
	title: string,
	warn: string?,
	thirst: number,
	camel: number,
	sight: number,
	lightning: boolean,
	rain: boolean,
	day: number,
	night: number,
	len: { number },
}

Weather.KINDS = {
	Clear = { name = "Clear", title = "Clear sky", thirst = 1, camel = 1, sight = 1, lightning = false, rain = false, day = 46, night = 46, len = { 150, 260 } },
	Heat = {
		name = "Heat",
		title = "Scorching heat",
		warn = "drink often, rest in shade",
		thirst = 1.8,
		camel = 0.92,
		sight = 0.9,
		lightning = false,
		rain = false,
		day = 24,
		night = 0,
		len = { 90, 150 },
	},
	Sandstorm = {
		name = "Sandstorm",
		title = "Sandstorm",
		warn = "take shelter in a house",
		thirst = 1.3,
		camel = 0.6,
		sight = 0.2,
		lightning = false,
		rain = false,
		day = 20,
		night = 10,
		len = { 70, 120 },
	},
	Storm = {
		name = "Storm",
		title = "Lightning storm",
		warn = "stay off the open dunes",
		thirst = 1,
		camel = 0.9,
		sight = 0.65,
		lightning = true,
		rain = false,
		day = 6,
		night = 30,
		len = { 80, 140 },
	},
	Rain = {
		name = "Rain",
		title = "Desert rain",
		warn = "your water fills up outside",
		thirst = 0,
		camel = 0.9,
		sight = 0.55,
		lightning = true,
		rain = true,
		day = 4,
		night = 8,
		len = { 50, 80 },
	},
} :: { [string]: Kind }

-- the sandstorm blows from the east-north-east; out in the open it shoves a walker downwind at up to PUSH studs a
-- second (gusts reach GUST times that) and walking into it costs the same
Weather.WIND = Vector3.new(-1, 0, -0.35).Unit
Weather.PUSH = 5
Weather.GUST = 2.2

-- 0..1 how much sand reaches your eyes: none under a roof, more facing into the wind
function Weather.exposure(storm: number, sheltered: boolean, look: Vector3): number
	if sheltered or storm <= 0 then
		return 0
	end
	local flat = Vector3.new(look.X, 0, look.Z)
	local into = if flat.Magnitude > 1e-3 then math.max(0, flat.Unit:Dot(-Weather.WIND)) else 0
	return math.clamp(storm * (0.55 + 0.45 * into), 0, 1)
end

Weather.ORDER = { "Clear", "Heat", "Sandstorm", "Storm", "Rain" }
Weather.WARN_AHEAD = 30
Weather.FIRST_CLEAR = 180

-- the next kind for an hour of the day; never the same bad weather twice in a row
function Weather.pick(hour: number, roll: number, current: string?): string
	local night = hour >= 19 or hour < 5.5
	local total = 0
	for _, n in Weather.ORDER do
		local k = Weather.KINDS[n]
		if not (n == current and n ~= "Clear") then
			total += if night then k.night else k.day
		end
	end
	local x = roll * total
	for _, n in Weather.ORDER do
		local k = Weather.KINDS[n]
		if not (n == current and n ~= "Clear") then
			x -= if night then k.night else k.day
			if x <= 0 then
				return n
			end
		end
	end
	return "Clear"
end

function Weather.get(name: string?): Kind
	return Weather.KINDS[name or "Clear"] or Weather.KINDS.Clear
end

-- 0..1 how strong a kind is at time t into a spell of length len (ramps in and out over 12 s)
function Weather.level(t: number, len: number): number
	return math.clamp(math.min(t, len - t) / 12, 0, 1)
end

return Weather
