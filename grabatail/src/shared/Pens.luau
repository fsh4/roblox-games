--!strict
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
Pens.Top = #YARD.deep
Pens.Wide = YARD.wide :: number
Pens.Gap = YARD.gap :: number
Pens.Board = YARD.board :: { x: number, y: number, w: number, h: number }

function Pens.at(index: number): CFrame
	return spots[index] or CFrame.new()
end

function Pens.level(slots: number): number
	return math.clamp(math.floor((slots - Config.Pen.First) / 2) + 1, 1, Pens.Top)
end

function Pens.deep(slots: number): number
	return YARD.deep[Pens.level(slots)]
end

function Pens.shell(slots: number): string
	return "Pen" .. Pens.level(slots)
end

function Pens.grow(slots: number): number
	return slots + 2 - slots % 2
end

function Pens.price(slots: number): number?
	local price = Config.Pen.Levels[Pens.level(slots) + 1]
	return if price and slots % 2 == 1 then math.floor(price / 2) else price
end

function Pens.spot(index: number, slots: number, u: number, v: number): Vector3
	local wide, deep = Pens.Wide / 2 - 4, Pens.deep(slots)
	return Pens.at(index) * Vector3.new((u * 2 - 1) * wide, 0, 6 + v * (deep - 11))
end

function Pens.keep(index: number, slots: number, at: Vector3): Vector3
	local home = Pens.at(index)
	local p = home:PointToObjectSpace(at)
	local wide = Pens.Wide / 2 - 3.4
	return home * Vector3.new(math.clamp(p.X, -wide, wide), 0, math.clamp(p.Z, 5, Pens.deep(slots) - 4))
end

function Pens.crate(index: number): CFrame
	return Pens.at(index) * CFrame.new(0, 0, 17)
end

function Pens.stand(index: number): CFrame
	return Pens.at(index) * CFrame.new(-11.2, 3.2, 3.4) * CFrame.Angles(0, math.pi + 0.35, 0)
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
