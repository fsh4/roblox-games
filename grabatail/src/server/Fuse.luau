--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Rules = require(Shared.Fuse)
local Worlds = require(Shared.Worlds)
local Animals = require(Shared.Animals)
local Data = require(script.Parent.Data)
local Eggs = require(script.Parent.Eggs)
local Money = require(script.Parent.Money)
local Tell = require(script.Parent.Tell)
local Track = require(script.Parent.Track)

local Fuse = {}
local COOL = 0.8
local acted: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any

local function fuse(player: Player, id: any)
	local profile = Data.get(player)
	local now = os.clock()
	if not profile or type(id) ~= "number" or now - (acted[player] or -COOL) < COOL or not Eggs.free(player, profile) then
		return
	end
	acted[player] = now
	local chosen: Catch.Pet?
	for _, pet in profile.Pets do
		if pet.Id == id then
			chosen = pet
		end
	end
	if not chosen then
		return
	end
	local mates = Rules.mates(profile.Pets, chosen)
	local variant = Rules.next(chosen.Variant)
	if #mates < Rules.Need or not variant then
		return
	end
	Money.settle(player)
	local size, gone = 1, {}
	for index = 1, Rules.Need do
		size = math.max(size, mates[index].Size)
		gone[mates[index].Id] = true
	end
	for index = #profile.Pets, 1, -1 do
		if gone[profile.Pets[index].Id] then
			table.remove(profile.Pets, index)
		end
	end
	local world = Worlds.Index[Animals.ByName[chosen.Name].World] or 1
	local pet: Catch.Pet = { Id = profile.NextId, Name = chosen.Name, Variant = variant, Size = size, Odds = Catch.odds(chosen.Name, variant, size, world) }
	profile.Fused += 1
	Eggs.give(player, profile, pet, "CrateMix")
	Track.event(player, "Fuse", variant)
end

function Fuse.start()
	Tell.on("Fuse", fuse)
end

return Fuse
