--!strict
local Animals = require(script.Parent.Animals)
local Mutate = require(script.Parent.Mutate)
local Rift = require(script.Parent.Rift)
local Worlds = require(script.Parent.Worlds)

-- two page gates stand on the road again and again: the gold one calls a better look, the star one a rarer animal
local Story = { World = "Story", First = 1500, Every = 3000, Need = 5, Rare = 1 / 12, Sure = 12, Pet = "Unwritten", Gold = 1, Star = 2, Gap = 16.5, Clear = 34 }

Story.Index = Worlds.Index[Story.World]
Story.From = Worlds.List[Story.Index].From
Story.Plain = { "Chapterjaw", "Blotopus", "Snipbeak", "CastleSnail", "Teapotamus", "Beanstalker" }
Story.Stars = { { Pet = "MoonJester", Odds = 0.4 }, { Pet = "Clockoo", Odds = 0.32 }, { Pet = "LampMoth", Odds = 0.24 }, { Pet = "Oddle", Odds = 0.04 } }
Story.Times = { 60, 1 }

function Story.inside(s: number): boolean
	return Worlds.at(s) == Story.Index
end

function Story.place(page: number): number
	return Story.From + Story.First + (page - 1) * Story.Every
end

-- how many pages lie behind this place
function Story.passed(s: number): number
	return math.max(0, (s - Story.From - Story.First) // Story.Every + 1)
end

function Story.near(s: number, room: number): boolean
	if not Story.inside(s) then
		return false
	end
	local off = (s - Story.From - Story.First) % Story.Every
	return off < room or off > Story.Every - room
end

function Story.side(u: number): number
	return if u < 0 then Story.Gold else Story.Star
end

function Story.call(rng: Random, side: number, read: number, ends: number, luck: number): (string, number, boolean)
	local name = Story.Plain[rng:NextInteger(1, #Story.Plain)]
	local last = read % Story.Need == 0
	if last and (ends >= Story.Sure or rng:NextNumber() < Story.Rare * math.sqrt(luck)) then
		name = Story.Pet
	elseif side == Story.Star then
		local roll = rng:NextNumber()
		for _, star in Story.Stars do
			name = star.Pet
			roll -= star.Odds
			if roll < 0 then
				break
			end
		end
	end
	local times = if name == Story.Pet then 1 else Story.Times[side]
	local variant = Rift.look(Mutate.best(rng:NextNumber(), luck, Mutate.Rich), times * luck)
	if side == Story.Gold and name ~= Story.Pet then
		variant = Animals.better(variant, 2)
	end
	return name, variant, last
end

return Story
