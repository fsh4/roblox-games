--!strict
local Animals = require(script.Parent.Animals)
local Config = require(script.Parent.Config)
local Gloves = require(script.Parent.Gloves)
local Worlds = require(script.Parent.Worlds)

local Grip = {}

export type Tails = { [string]: number }

function Grip.owns(tails: Tails, name: string, variant: number): boolean
	return bit32.btest(tails[name] or 0, bit32.lshift(1, variant - 1))
end

function Grip.count(tails: Tails): (number, number)
	local all, species = 0, 0
	for _, mask in tails do
		species += 1
		for bit = 0, #Animals.Variants - 1 do
			if bit32.btest(mask, bit32.lshift(1, bit)) then
				all += 1
			end
		end
	end
	return all, species
end

function Grip.bonus(tails: Tails): number
	local sum = 0
	for name, mask in tails do
		if Animals.ByName[name] then
			for variant = 1, #Animals.Variants do
				if bit32.btest(mask, bit32.lshift(1, variant - 1)) then
					sum += Animals.bonus(name, variant)
				end
			end
		end
	end
	return sum / 400
end

function Grip.max(trained: number, tails: Tails, double: boolean): number
	return (Config.Grip.Base + trained) * (1 + Grip.bonus(tails)) * (if double then 2 else 1)
end

function Grip.drain(s: number, species: string, glove: string, hitch: number, clock: number): number
	local info = Animals.ByName[species]
	local save = 1 - Gloves.ByName[glove].Save
	local help = 1 - math.min(hitch, Config.Grip.HitchMax) * Config.Grip.HitchSave
	return Config.Grip.Drain * Worlds.drain(s) * info.Pull * save * help * math.exp(clock * Config.Grip.Tire)
end

function Grip.need(s: number, species: string?): number
	local pull = if species then Animals.ByName[species].Pull else 1
	return Config.Grip.Drain * Worlds.drain(math.max(s, 0)) * pull * Config.Power.Hold
end

function Grip.fast(max: number, s: number): number
	local over = max / Grip.need(s)
	return math.clamp(math.log(over / Config.Power.From) / math.log(Config.Power.Full / Config.Power.From), 0, 1)
end

function Grip.train(from: number, to: number): number
	return if to > from then (to - from) * Config.Grip.PerMetre * Worlds.drain((from + to) / 2) ^ Config.Grip.TrainPower else 0
end

function Grip.slots(species: number): number
	return math.clamp(1 + species // 3, 1, Config.Wear)
end

return Grip
