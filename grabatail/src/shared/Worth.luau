--!strict
local Animals = require(script.Parent.Animals)
local Catch = require(script.Parent.Catch)

local Worth = {}
local BASE, POWER, CURVE = 4, 60, 0.85

function Worth.mark(power: number): number
	return BASE * math.max(power / POWER, 1) ^ CURVE
end

function Worth.dear(pet: Catch.Pet, power: number): boolean
	return Animals.hidden(pet.Name) or Animals.ByName[pet.Name].Season == true or Catch.income(pet) >= Worth.mark(power)
end

function Worth.weak(pets: { Catch.Pet }, power: number): { Catch.Pet }
	local list = {}
	for _, pet in pets do
		if pet.Barn and not Worth.dear(pet, power) then
			table.insert(list, pet)
		end
	end
	return list
end

function Worth.sum(pets: { Catch.Pet }): number
	local sum = 0
	for _, pet in pets do
		sum += Catch.price(pet)
	end
	return sum
end

return Worth
