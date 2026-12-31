--!strict
local Animals = require(script.Parent.Animals)
local Catch = require(script.Parent.Catch)
local Config = require(script.Parent.Config)
local World = require(script.Parent.Data.World) :: any

local Pens = {}

local YARD = World.Hub.yard
local spots: { CFrame } = {}
for index, row in World.Hub.pens do
	spots[index] = CFrame.new(row.x, 0, row.z) * CFrame.Angles(0, math.rad(row.yaw), 0)
end
Pens.Count = #spots
Pens.Least = Config.Pen.First
Pens.Top = #YARD.deep
Pens.Wide = YARD.wide :: number
Pens.Gap = YARD.gap :: number
Pens.Floor = YARD.floor :: number
Pens.Board = YARD.board :: { x: number, y: number, z: number, w: number, h: number }

function Pens.at(index: number): CFrame
	return spots[index] or CFrame.new()
end

function Pens.level(slots: number): number
	return math.clamp(math.floor((slots - Config.Pen.First) / 2) + 1, 1, Pens.Top)
end

function Pens.deep(slots: number): number
	return YARD.deep[Pens.level(slots)]
end

function Pens.house(slots: number): (number, number, number)
	local row = YARD.house[Pens.level(slots)] :: Vector3
	return row.X, row.Y, row.Z
end

function Pens.shell(slots: number): string
	return "Pen" .. Pens.level(slots)
end

function Pens.grow(slots: number): number
	return slots + 2 - slots % 2
end

function Pens.hold(slots: number): number
	return Config.Pen.Keep + (Pens.level(slots) - 1) * Config.Pen.More
end

function Pens.stored(pets: { Catch.Pet }): number
	local count = 0
	for _, pet in pets do
		count += if pet.Barn and not Animals.hidden(pet.Name) then 1 else 0
	end
	return count
end

function Pens.placed(pets: { Catch.Pet }): number
	local count = 0
	for _, pet in pets do
		count += if pet.Barn or Animals.hidden(pet.Name) then 0 else 1
	end
	return count
end

function Pens.known(pets: { any }): { any }
	local rows: { any } = {}
	for _, pet in pets do
		if not Animals.hidden(pet.Name) then
			table.insert(rows, pet)
		end
	end
	return rows
end

function Pens.price(slots: number): number?
	local price = Config.Pen.Levels[Pens.level(slots) + 1]
	return if price and slots % 2 == 1 then math.floor(price / 2) else price
end

local FRONT = 5.5
local DECK, BAY, ROOM, DOOR = 1, 5.5, 10, 2.5
local NEST = { size = 0.62, wide = 5.7 }
local GYM = { z = -25, scale = 0.9, ring = 9 }
local function back(slots: number): number
	local _, house = Pens.house(slots)
	return Pens.deep(slots) - house - 3.5
end

function Pens.nest(index: number, slots: number): (CFrame, number)
	local half, house = Pens.house(slots)
	return Pens.at(index) * CFrame.new(0, DECK, Pens.deep(slots) - house - 1), NEST.size * math.min(1, (half - DOOR) / NEST.wide)
end

function Pens.deck(slots: number): (Vector3, Vector3)
	local half, house = Pens.house(slots)
	local from, to = Pens.deep(slots) - house - BAY, Pens.deep(slots) - 4
	return Vector3.new((half - DOOR) * 2, 1, to - from), Vector3.new(0, DECK - 0.5, (from + to) / 2)
end

local function clear(slots: number, x: number, z: number, room: number): (number, number)
	local _, house = Pens.house(slots)
	local at = Pens.deep(slots) - house - 1
	local dx, dz = x, z - at
	local gap = math.sqrt(dx * dx + dz * dz)
	if gap >= room then
		return x, z
	elseif gap < 0.1 then
		return x, at - room
	end
	return dx / gap * room, at + dz / gap * room
end

function Pens.spot(index: number, slots: number, u: number, v: number): Vector3
	local wide = Pens.Wide / 2 - 5
	return Pens.at(index) * Vector3.new((u * 2 - 1) * wide, Pens.Floor, FRONT + 1 + v * (back(slots) - FRONT - 1))
end

function Pens.keep(index: number, slots: number, at: Vector3, room: number?): Vector3
	local home = Pens.at(index)
	local p = home:PointToObjectSpace(at)
	local pad = math.max((room or 0) - 2.5, 0)
	local wide = Pens.Wide / 2 - 4 - pad
	local deep = math.max(back(slots) - pad, FRONT + pad)
	local x, z = clear(slots, math.clamp(p.X, -wide, wide), math.clamp(p.Z, FRONT + pad, deep), math.min(ROOM, back(slots) * 0.25) + pad)
	z = math.clamp(z, FRONT + pad, deep)
	return home * Vector3.new(math.clamp(x, -wide, wide), Pens.Floor, z)
end

function Pens.gym(index: number): CFrame
	return Pens.at(index) * CFrame.new(0, 0, GYM.z)
end
Pens.Bar = GYM.scale
Pens.Ring = GYM.ring

function Pens.crate(index: number): CFrame
	return Pens.at(index) * CFrame.new(0, Pens.Floor, 20)
end

function Pens.stand(index: number): CFrame
	return Pens.at(index) * CFrame.new(-12.4, 3.2 + Pens.Floor, 6) * CFrame.Angles(0, math.pi + 0.4, 0)
end

function Pens.sign(index: number): Vector3
	return Pens.at(index) * Vector3.new(-Pens.Board.x, 0, -2.5)
end

function Pens.inside(index: number, slots: number, at: Vector3): boolean
	local p = Pens.at(index):PointToObjectSpace(at)
	return math.abs(p.X) < Pens.Wide / 2 and p.Z > 0 and p.Z < Pens.deep(slots)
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
