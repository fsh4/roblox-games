--!strict
local Catch = require(script.Parent.Catch)
local Config = require(script.Parent.Config)
local World = require(script.Parent.Data.World) :: any

local Pens = {}

local spots: { CFrame } = {}
for index, row in World.Hub.pens do
	spots[index] = CFrame.new(row.x, 0, row.z) * CFrame.Angles(0, math.rad(row.yaw), 0)
end
Pens.Count = #spots
Pens.Floor = 0.5

local ROWS = { -14.5, -5, 4.5, 14 }
local INNER, OUTER = 9, 18.6
local pads: { Vector3 } = {}
for _, z in ROWS do
	for _, x in { -INNER, INNER } do
		table.insert(pads, Vector3.new(x, Pens.Floor, z))
	end
end
for _, z in ROWS do
	for _, x in { -OUTER, OUTER } do
		table.insert(pads, Vector3.new(x, Pens.Floor, z))
	end
end
Pens.Pads = pads

function Pens.at(index: number): CFrame
	return spots[index] or CFrame.new()
end

function Pens.pad(index: number, slot: number): CFrame
	return Pens.at(index) * CFrame.new(pads[slot])
end

function Pens.crate(index: number): CFrame
	return Pens.at(index) * CFrame.new(0, Pens.Floor, -5)
end

function Pens.stand(index: number): CFrame
	return Pens.at(index) * CFrame.new(-4.4, 3.2, -12) * CFrame.Angles(0, math.pi - 0.56, 0)
end

function Pens.inside(index: number, at: Vector3): boolean
	local p = Pens.at(index):PointToObjectSpace(at)
	return math.abs(p.X) < 25 and math.abs(p.Z) < 25
end

function Pens.tier(slots: number): string
	return if slots >= 12 then "PenGold" elseif slots >= 7 then "PenWhite" else "PenWood"
end

function Pens.price(slots: number): number?
	return Config.Pen.Slots[slots + 1]
end

function Pens.sorted(pets: { any }): { any }
	local list: { any } = {}
	for _, pet in pets do
		if not pet.Barn then
			table.insert(list, pet)
		end
	end
	table.sort(list, function(a, b)
		local x, y = Catch.income(a), Catch.income(b)
		return if x == y then a.Id < b.Id else x > y
	end)
	return list
end

return Pens
