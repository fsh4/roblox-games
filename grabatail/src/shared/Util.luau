--!strict
local Util = {}

local marks = { "", "K", "M", "B", "T" }

function Util.comma(value: number): string
	local text = tostring(math.floor(value + 0.5))
	local out = ""
	while #text > 3 do
		out = "," .. string.sub(text, -3) .. out
		text = string.sub(text, 1, -4)
	end
	return text .. out
end

function Util.short(value: number): string
	if value < 10000 then
		return Util.comma(value)
	end
	local step = 1
	while value >= 1000 and step < #marks do
		value /= 1000
		step += 1
	end
	return (if value >= 100 then string.format("%d", math.floor(value)) else (string.gsub(string.format("%.1f", math.floor(value * 10) / 10), "%.0$", ""))) .. marks[step]
end

function Util.brief(value: number, digits: number): string
	return if value >= 10 ^ digits - 0.5 then Util.short(math.floor(value + 0.5)) else string.format("%." .. digits .. "g", value)
end

function Util.approach(value: number, goal: number, rate: number, dt: number): number
	return goal + (value - goal) * math.exp(-rate * dt)
end

function Util.toward(value: number, goal: number, step: number): number
	if math.abs(goal - value) <= step then
		return goal
	end
	return value + math.sign(goal - value) * step
end

function Util.spring(x: number, v: number, goal: number, stiff: number, damp: number, dt: number): (number, number)
	local steps = math.max(1, math.ceil(dt / (1 / 90)))
	local h = dt / steps
	for _ = 1, steps do
		v += ((goal - x) * stiff - v * damp) * h
		x += v * h
	end
	return x, v
end

function Util.hex(text: string): Color3
	return Color3.fromHex(text)
end

function Util.clean(value: any, low: number, high: number): number?
	if type(value) ~= "number" or value ~= value then
		return nil
	end
	return math.clamp(value, low, high)
end

function Util.article(name: string): string
	return (if string.find("AEIOU", string.sub(name, 1, 1), 1, true) then "an " else "a ") .. name
end

return Util
