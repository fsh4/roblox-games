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

function Grip.key(key: string): (string, number)
	local parts = string.split(key, ":")
	return parts[1], tonumber(parts[2]) or 0
end

function Grip.power(name: string, variant: number): number
	local info = Animals.ByName[name]
	local rule = Config.Worn
	local zone = (Worlds.Index[info.World] or rule.Home) - 1
	local look = 1 + (Animals.Step[variant] - 1) * rule.Look
	return math.floor(rule.Rank[info.Rarity] * (1 + zone * rule.Zone) * look * 10 + 0.5) / 1000
end

function Grip.worn(tails: Tails, worn: { string }?): number
	local sum = 0
	local seen: { [string]: boolean } = {}
	for index, key in worn or {} do
		local name, variant = Grip.key(key)
		local same = name .. ":" .. variant
		if index <= Config.Wear and not seen[same] and Animals.ByName[name] and Animals.Variants[variant] and Grip.owns(tails, name, variant) then
			seen[same] = true
			sum += Grip.power(name, variant)
		end
	end
	return sum
end

function Grip.best(tails: Tails): { string }
	local list: { { Key: string, Power: number } } = {}
	local _, species = Grip.count(tails)
	for _, info in Animals.List do
		for variant = 1, #Animals.Variants do
			if Grip.owns(tails, info.Name, variant) then
				table.insert(list, { Key = info.Name .. ":" .. variant, Power = Grip.power(info.Name, variant) })
			end
		end
	end
	table.sort(list, function(a: { Key: string, Power: number }, b: { Key: string, Power: number })
		return if a.Power == b.Power then a.Key < b.Key else a.Power > b.Power
	end)
	local keys = {}
	for index = 1, math.min(#list, Grip.slots(species)) do
		keys[index] = list[index].Key
	end
	return keys
end

function Grip.max(trained: number, tails: Tails, double: boolean, worn: { string }?): number
	return (Config.Grip.Base + trained) * (1 + Grip.bonus(tails)) * (1 + Grip.worn(tails, worn)) * (if double then 2 else 1)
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

function Grip.strain(max: number, s: number): number
	local world = Worlds.at(math.max(s, 0))
	if world < Config.Power.Strict then
		return 1
	end
	return math.clamp((Grip.need(Worlds.List[world].From) / math.max(max, 1)) ^ Config.Power.Steep, 1, Config.Power.Worst)
end

function Grip.share(max: number, best: number): number
	return math.clamp(max / Grip.need(Worlds.List[Worlds.at(best)].From), Config.Pen.AwayLeast, 1)
end

function Grip.gate(world: number): number
	return if world > 1 then math.ceil(Grip.need(Worlds.List[world].From) * Config.Power.Gate) else 0
end

function Grip.ready(world: number): number
	return if world > 1 then Grip.need(Worlds.List[world].From) * Config.Power.Ready else 0
end

function Grip.zone(max: number): number
	local found = 1
	for index, world in Worlds.List do
		if max >= Grip.need(world.From) then
			found = index
		end
	end
	return found
end

function Grip.might(max: number, need: number): number
	local over = max / need
	return math.min(1, (over / Config.Power.Ample) ^ Config.Power.Fail) * math.min(1, over ^ Config.Power.Fail)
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
