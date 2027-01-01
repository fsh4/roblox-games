--!strict
local Animals = require(script.Parent.Animals)
local Mutate = require(script.Parent.Mutate)
local Worlds = require(script.Parent.Worlds)

export type Phase = { Name: string, Time: number, Pet: string, Color: string, Skin: number }

local Rift = { World = "Rift", Need = 5, Rest = 12, Deep = 4000, Rare = 1 / 40, Sure = 60, Pet = "StarStag", Skin = 0.1, Base = 700000 }

Rift.Index = Worlds.Index[Rift.World]
Rift.From = Worlds.List[Rift.Index].From
Rift.Phases = {
	{ Name = "Calm", Time = 300, Pet = "OpalPanther", Color = "8ff7e8", Skin = 1 },
	{ Name = "Echo", Time = 180, Pet = "AuroraRay", Color = "b79bff", Skin = 1.5 },
	{ Name = "Storm", Time = 120, Pet = "AmberRaptor", Color = "ffc53a", Skin = 3 },
} :: { Phase }

local whole = 0
for _, phase in Rift.Phases do
	whole += phase.Time
end

function Rift.phase(now: number): (number, number)
	local t = now % whole
	for index, phase in Rift.Phases do
		if t < phase.Time then
			return index, phase.Time - t
		end
		t -= phase.Time
	end
	return 1, 0
end

function Rift.after(index: number): number
	return index % #Rift.Phases + 1
end

function Rift.inside(s: number): boolean
	return Worlds.at(s) == Rift.Index
end

function Rift.call(rng: Random, now: number, s: number, calls: number, luck: number): (string, number)
	local phase = Rift.Phases[(Rift.phase(now))]
	local name = phase.Pet
	if s - Rift.From >= Rift.Deep and (calls >= Rift.Sure or rng:NextNumber() < Rift.Rare * math.sqrt(luck)) then
		name = Rift.Pet
	end
	return name, Rift.look(Mutate.best(rng:NextNumber(), luck, Mutate.Rich), phase.Skin * luck)
end

function Rift.look(dice: number, times: number): number
	local edge = 0
	for step = #Animals.Ladder, 2, -1 do
		local index = Animals.Ladder[step]
		edge += math.min(Animals.Variants[index].Odds * Rift.Skin * times, Mutate.Caps[step])
		if dice < edge then
			return index
		end
	end
	return 1
end

return Rift
