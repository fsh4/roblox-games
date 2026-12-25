--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)

export type Beat = { At: number, Kind: string, Value: any }

local Script = {
	Drop = 0.4,
	Gate = { 0, 1000, 100000, math.huge },
	Lights = { "cfe0ff", "8dff5a", "5fc0ff", "c07bff", "ffcf2e" },
	Cheers = { "What a catch!", "Wow!", "Nice grab!", "Welcome home!" },
	Words = { "", "", "Super lucky!", "Out of this world!", "IMPOSSIBLE!" },
}
local SHAKES = { 1, 2, 3, 3, 4 }
local GAPS = { 0.3, 0.32, 0.42, 0.5, 0.58 }
local STEPS = { 0.42, 0.5, 0.6, 0.72, 0.85 }
local HOLDS = { 0.8, 1, 1.4, 1.8, 2.3 }

function Script.tier(odds: number): number
	return if odds >= 100000 then 5 elseif odds >= 10000 then 4 elseif odds >= 1000 then 3 elseif odds >= 100 then 2 else 1
end

local function round(value: number): number
	local step = 10 ^ math.max(0, math.floor(math.log10(math.max(value, 1))) - 1)
	return math.max(2, math.floor(value / step + 0.5) * step)
end

function Script.make(pet: Catch.Pet, tier: number, full: boolean, first: boolean, last: boolean, hype: boolean?, leap: number?, wait: number?): { Beat }
	local beats: { Beat } = {}
	local t = 0
	local function add(kind: string, value: any)
		table.insert(beats, { At = t, Kind = kind, Value = value })
	end
	if not full then
		add("Show", nil)
		t += (if last then 0.7 else 0.55) + (wait or 0)
		add("Next", nil)
		return beats
	end
	local rate = if last or tier >= 3 then 1 else 0.75
	local skin = if pet.Variant > 1 then 1 / Animals.Variants[pet.Variant].Odds else 1
	local base = pet.Odds / skin * (if pet.Size > 1 then Catch.Sizes[pet.Size].Odds else 1)
	t = Script.Drop
	add("Land", nil)
	t += 0.12 + (wait or 0)
	local shakes = SHAKES[tier] + (if hype then 1 else 0)
	for step = 1, shakes do
		add("Shake", step)
		t += GAPS[tier] * rate
	end
	local open = round(base)
	local steps = (if pet.Variant > 1 then 1 else 0) + (pet.Size - 1)
	add("Open", if steps == 0 then pet.Odds else open)
	t += STEPS[tier] * rate
	if pet.Variant > 1 then
		add("Skin", if steps == 1 then pet.Odds else round(base * skin))
		t += STEPS[tier] * rate
	end
	for size = 2, pet.Size do
		add("Grow", { size, if size == pet.Size then pet.Odds else round(base * skin / Catch.Sizes[size].Odds) })
		t += STEPS[tier] * rate
	end
	if leap then
		add("Leap", nil)
		t += leap
	end
	add("Show", nil)
	t += HOLDS[tier] * (if last then 1 else 0.85) * (if hype then 1.25 else 1)
	add("Next", nil)
	return beats
end

function Script.opened(beats: { Beat }): number
	for _, beat in beats do
		if beat.Kind == "Open" then
			return beat.At
		end
	end
	return 0
end

function Script.shown(beats: { Beat }): number
	for _, beat in beats do
		if beat.Kind == "Show" then
			return beat.At
		end
	end
	return 0
end

return Script
