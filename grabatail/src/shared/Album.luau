--!strict
local Animals = require(script.Parent.Animals)
local Grip = require(script.Parent.Grip)

export type Taken = { [string]: number }
type Tails = { [string]: number }

local Album = { All = "All", Minutes = 3, Coins = 0.03, Luck = 0.02 }
Album.Totals = { 12, 30, 55, 90, 140, 200, 280, 380, 500, 640, 820, 900 }

local sizes: { [string]: number } = {}
for _, info in Animals.List do
	if not info.Season then
		sizes[info.World] = (sizes[info.World] or 0) + 1
	end
end

function Album.need(key: string, step: number): number?
	if key == Album.All then
		return Album.Totals[step]
	end
	local size = sizes[key]
	return if not size or key == "Any" then nil elseif step == 1 then math.ceil(size / 2) elseif step == 2 then size else nil
end

function Album.have(tails: Tails, key: string): number
	if key == Album.All then
		return (Grip.count(tails))
	end
	local count = 0
	for name in tails do
		local info = Animals.ByName[name]
		count += if info and info.World == key and not info.Season then 1 else 0
	end
	return count
end

function Album.reach(tails: Tails, key: string): number
	local have, step = Album.have(tails, key), 0
	while true do
		local need = Album.need(key, step + 1)
		if not need or have < need then
			return step
		end
		step += 1
	end
end

function Album.ripe(tails: Tails, taken: Taken, key: string): boolean
	return Album.reach(tails, key) > (taken[key] or 0)
end

function Album.any(tails: Tails, taken: Taken): boolean
	for key in sizes do
		if Album.ripe(tails, taken, key) then
			return true
		end
	end
	return Album.ripe(tails, taken, Album.All)
end

function Album.coins(taken: Taken): number
	local whole = 0
	for key, step in taken do
		whole += if key ~= Album.All and step >= 2 then 1 else 0
	end
	return 1 + whole * Album.Coins
end

function Album.luck(taken: Taken): number
	return 1 + (taken[Album.All] or 0) * Album.Luck
end

return Album
