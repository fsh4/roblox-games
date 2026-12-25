--!strict
local Config = require(script.Parent.Config)
local Road = require(script.Parent.Road)
local Worlds = require(script.Parent.Worlds)

export type Rule = { From: number, First: number, Every: number, Time: number, Lose: number }

local Buck = { Need = 0.2, Win = 0.04, Rest = 0.9 }
local FAR = Worlds.Index.Myth - 1
local EASY: Rule = { From = 2, First = 6, Every = 6.5, Time = 1.9, Lose = 0.4 }
local HARD: Rule = { From = 1, First = 3, Every = 3.4, Time = 1.15, Lose = 0.8 }
local MAD, WIDE, SIDE = 1.8, 3.5, 11

function Buck.at(world: number): Rule
	local k = math.clamp((world - 1) / FAR, 0, 1)
	local function mix(name: string): number
		local a, b = (EASY :: any)[name], (HARD :: any)[name]
		return a + (b - a) * k
	end
	return { From = math.floor(EASY.From + (HARD.From - EASY.From) * math.min(k * 2, 1) + 0.5), First = mix("First"), Every = mix("Every"), Time = mix("Time"), Lose = mix("Lose") }
end

function Buck.pace(mad: boolean): number
	return if mad then MAD else 1
end

local function free(road: Road.Road, s: number, u: number, side: number, v: number, clock: number): boolean
	local far = u + side * SIDE
	if math.abs(far) > Config.Half - 1 then
		return false
	end
	local reach = v * 1.1
	for index = s // Road.Length, (s + reach) // Road.Length do
		for _, item in road:items(index) do
			if item.Kind == "Rock" and item.S > s and item.S < s + reach then
				local at = Road.where(item, clock + (item.S - s) / math.max(v, 1))
				if at > math.min(u, far) - item.Half - WIDE and at < math.max(u, far) + item.Half + WIDE then
					return false
				end
			end
		end
	end
	return true
end

function Buck.side(road: Road.Road, s: number, u: number, v: number, clock: number): number?
	local first = if u > 0 then -1 else 1
	if free(road, s, u, first, v, clock) then
		return first
	elseif free(road, s, u, -first, v, clock) then
		return -first
	end
	return nil
end

return Buck
