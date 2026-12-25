--!strict
local Animals = require(script.Parent.Animals)
local Worlds = require(script.Parent.Worlds)

local Mutate = {}
local ZONE = { 0.3, 0.38, 0.46, 0.55, 0.64, 0.73, 0.82, 0.9, 0.96, 1 }
local HOME = { 1, 1, 1, 2, 3, 4, 5, 6, 7, 8, 9 }
local BODY = { 0.5, 0.56, 0.62, 0.68, 0.74, 0.8, 0.86, 0.92, 0.96, 1 }
local EARLY, FLOOR = 0.25, 0.004
local STAR = 10

function Mutate.rate(world: number, step: number): number
	if Worlds.List[world].Own then
		return 1
	end
	local early = HOME[step] - world
	return ZONE[world] * (if early > 0 then math.max(EARLY ^ early, FLOOR) else 1)
end

function Mutate.body(world: number, size: number): number
	return if size <= 2 or Worlds.List[world].Own then 1 else BODY[world]
end

function Mutate.star(world: number): number
	local best = 2
	for step = 2, STAR do
		if HOME[step] <= world + 1 then
			best = step
		end
	end
	return Animals.Ladder[best]
end

return Mutate
