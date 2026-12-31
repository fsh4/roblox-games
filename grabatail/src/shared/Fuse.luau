--!strict
local Animals = require(script.Parent.Animals)
local Catch = require(script.Parent.Catch)

local Fuse = { Need = 3, Worth = 1.5 }

function Fuse.next(variant: number): number?
	for step = Animals.Step[variant] + 1, #Animals.Ladder do
		local index = Animals.Ladder[step]
		if Animals.Variants[index].Pay >= Animals.Variants[variant].Pay * Fuse.Worth then
			return index
		end
	end
	return nil
end

function Fuse.mates(pets: { Catch.Pet }, pet: Catch.Pet): { Catch.Pet }
	local rows: { Catch.Pet } = {}
	if not Fuse.next(pet.Variant) or Animals.hidden(pet.Name) then
		return rows
	end
	for _, other in pets do
		if other.Id ~= pet.Id and other.Name == pet.Name and other.Variant == pet.Variant then
			table.insert(rows, other)
		end
	end
	table.sort(rows, function(a: any, b: any)
		return if a.Size == b.Size then a.Id > b.Id else a.Size < b.Size
	end)
	table.insert(rows, 1, pet)
	return rows
end

function Fuse.first(pets: { Catch.Pet }): Catch.Pet?
	local best: Catch.Pet?
	local count: { [string]: number } = {}
	for _, pet in pets do
		local key = pet.Name .. pet.Variant
		count[key] = (count[key] or 0) + 1
		if count[key] >= Fuse.Need and Fuse.next(pet.Variant) and (not best or Catch.income(pet) > Catch.income(best)) then
			best = pet
		end
	end
	return best
end

return Fuse
