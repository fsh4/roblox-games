--!strict
local Curio = require(script.Parent.Curio)
local Story = require(script.Parent.Story)
local Worlds = require(script.Parent.Worlds)

local LENGTH, BEND, HILL = 200, 32, 12

export type Item = { Kind: string, S: number, U: number, Y: number, Key: number, Name: string?, Half: number, Who: number?, Phase: number?, Move: string? }
export type Piece = { Index: number, World: number, Id: string, Kind: string, X: number, S: number }

local Road = {}
Road.__index = Road

local kinds = { A1 = "A", A2 = "A", B = "B", C = "C", D = "D" }
local ids = { "A1", "A2", "B", "C", "D" }
local BUSY = { 1.15, 1.1, 0.5 }
local ROLL = 17
local CARS = { "CarRed", "CarBlue", "CarTaxi" }
local WALLS = { "WallTeal", "WallPink" }
local WAIT, CROSS, CURB = 3.2, 1.9, 40

function Road.new(seed: number)
	return setmetatable({ Seed = seed, Pieces = {} :: { Piece }, Lists = {} :: { [number]: { Item } } }, Road)
end

export type Road = typeof(Road.new(1))

local function shift(kind: string): number
	return if kind == "B" then BEND elseif kind == "C" then -BEND else 0
end

function Road.piece(self: Road, index: number): Piece
	local pieces = self.Pieces
	for i = #pieces, index do
		local before = pieces[i]
		local s = i * LENGTH
		local world = Worlds.at(s)
		local x = if before then before.X + shift(before.Kind) else 0
		local id = "A1"
		if before and before.World == world then
			local rng = Random.new(self.Seed + i * 131)
			repeat
				id = ids[rng:NextInteger(1, #ids)]
			until id ~= before.Id and math.abs(x + shift(kinds[id])) <= 64
		end
		pieces[i + 1] = { Index = i, World = world, Id = id, Kind = kinds[id], X = x, S = s }
	end
	return pieces[index + 1]
end

function Road.at(self: Road, s: number): (number, number)
	if s < 0 then
		return 0, 0
	end
	local piece = self:piece(s // LENGTH)
	local t = (s - piece.S) / LENGTH
	local x, y = piece.X, 0
	if piece.Kind == "D" then
		y = HILL * math.sin(math.pi * t) ^ 2
	elseif piece.Kind ~= "A" then
		x += shift(piece.Kind) * t * t * (3 - 2 * t)
	end
	return x, y
end

function Road.point(self: Road, s: number, u: number, y: number?): Vector3
	local x, base = self:at(s)
	return Vector3.new(x + u, base + (y or 0), -s)
end

function Road.frame(self: Road, s: number, u: number, y: number?): CFrame
	local here = self:point(s, u, y)
	local ahead = self:point(s + 2, u, y)
	return CFrame.lookAt(here, ahead)
end

local function add(list: { Item }, index: number, kind: string, s: number, u: number, y: number, half: number, name: string?, who: number?)
	table.insert(list, { Kind = kind, S = s, U = u, Y = y, Key = index * 100 + #list, Name = name, Half = half, Who = who })
end

function Road.where(item: Item, clock: number): number
	if item.Move == "Car" then
		local t = (clock + (item.Phase :: number)) % ((WAIT + CROSS) * 2)
		local back = t >= WAIT + CROSS
		local part = math.clamp((t % (WAIT + CROSS) - WAIT) / CROSS, 0, 1)
		local u = -CURB + 2 * CURB * part * part * (3 - 2 * part)
		return if back then -u else u
	end
	return if item.Phase then ROLL * math.sin(clock * 1.15 + item.Phase) else item.U
end

function Road.light(item: Item, clock: number): (boolean, number)
	local t = (clock + (item.Phase :: number)) % (WAIT + CROSS)
	return t < WAIT - 0.6, if t < WAIT - 0.6 then WAIT - 0.6 - t else WAIT + CROSS - t
end

local function lane(rng: Random): number
	return rng:NextInteger(-2, 2) * 9.5
end

function Road.items(self: Road, index: number): { Item }
	local cached = self.Lists[index]
	if cached then
		return cached
	end
	local list: { Item } = {}
	self.Lists[index] = list
	if index < 0 then
		return list
	end
	local piece = self:piece(index)
	local world = Worlds.List[piece.World]
	local rng = Random.new(self.Seed * 3 + index * 977)
	local slots = 5
	local ramp = false
	local early = index == 0
	local beat = index % 3 + 1
	local deep = Worlds.part(piece.S)
	local rocks = world.Rocks * BUSY[beat] * (0.88 + 0.3 * deep)
	local alone = 0.78 + 0.12 * deep
	local gift = if Curio.at(index, self.Seed) then "Cube" elseif index % 5 == 4 then "Chest" else nil
	local cars = world.Name == "City" and index % 2 == 0
	local tiles = world.Name == "Toy" and index % 3 == 2
	local rolls = index > 3 and index % 3 == 1 and not cars
	local walls = world.Name == "Rift" and index % 3 == 2
	for slot = 0, slots - 1 do
		local s = piece.S + 24 + slot * 36 + rng:NextNumber(-4, 4)
		local roll = rng:NextNumber()
		local function rock(at: number, u: number)
			add(list, index, "Rock", at, u, 0, 5, world.Obstacles[rng:NextInteger(1, #world.Obstacles)])
		end
		local function row(at: number, u: number, bend: number)
			for i = 0, 5 do
				add(list, index, "Coin", at + i * 5, math.clamp(u + math.sin(i / 5 * math.pi) * bend, -23, 23), 0, 0)
			end
		end
		if cars and slot == 3 then
			local phase = rng:NextNumber() * 10
			for side = 0, 1 do
				add(list, index, "Rock", piece.S + 134 + side * 13, 0, 0, 8.6, CARS[rng:NextInteger(1, #CARS)])
				list[#list].Move = "Car"
				list[#list].Phase = phase + side * (WAIT + CROSS)
			end
		elseif cars and slot == 4 then
			row(piece.S + 162, 0, rng:NextInteger(-1, 1) * 10)
		elseif walls and slot == 3 then
			local gap = rng:NextInteger(-2, 2)
			local wide = if deep > 0.45 then nil else (if gap > 0 then gap - 1 else gap + 1)
			local name = WALLS[rng:NextInteger(1, #WALLS)]
			for side = -2, 2 do
				if side ~= gap and side ~= wide then
					add(list, index, "Rock", s, side * 9.6, 0, 3.9, name)
					list[#list].Move = "Grow"
				end
			end
			row(s - 14, (gap + (wide or gap)) / 2 * 9.6, 0)
		elseif tiles and slot > 0 then
			local side = if slot % 2 == 0 then 1 else -1
			add(list, index, "Rock", piece.S + 20 + slot * 40, side * 15, 0, 12.4, "Domino")
			list[#list].Move = "Fall"
			row(piece.S + 6 + slot * 40, side * -13, 0)
		elseif early and slot < 3 then
			row(s, if slot == 0 then 0 elseif slot == 1 then -9 else 9, 0)
		elseif early and slot == 3 then
			add(list, index, "Hitch", s, 0, 0, 0, nil, rng:NextInteger(1, 12))
		elseif slot == 2 and gift then
			local u = rng:NextInteger(-1, 1) * 11
			add(list, index, gift, s, u, 0, 0, if gift == "Cube" then (if rng:NextNumber() < (if world.Own then 1 else 0.64) then "CubeSize" else "CubeSkin") else "Chest", rng:NextInteger(1, 1000))
			row(s - 34, u, 0)
		elseif slot == 4 and rolls then
			add(list, index, "Rock", s, 0, 0, 4.6, "Roll" .. world.Name)
			list[#list].Phase = rng:NextNumber() * math.pi * 2
		elseif beat == 3 and slot > 2 then
			row(s, lane(rng), rng:NextInteger(-1, 1) * 10)
		elseif roll < 0.3 * rocks then
			local u = lane(rng)
			rock(s, u)
			local other = if u > 0 then u - 16 else u + 16
			if rng:NextNumber() < math.min(0.95, 0.15 * piece.World) then
				rock(s + rng:NextNumber(-2, 2), if math.abs(u) < 1 then 18 else -u)
			end
			row(s - 12, other, 0)
		elseif roll < 0.42 * rocks then
			local u = rng:NextInteger(0, 1) * 2 - 1
			rock(s, u * 14)
			rock(s + 2, u * 1)
			row(s - 10, u * -16, 0)
		elseif roll < 0.6 then
			row(s, lane(rng), rng:NextInteger(-1, 1) * 10)
		elseif roll < 0.7 and piece.Kind ~= "D" and not ramp and slot < 4 then
			ramp = true
			local u = rng:NextInteger(-1, 1) * 12
			add(list, index, "Ramp", s, u, 0, 7.5, "Ramp")
			for i = 1, 7 do
				local t = i / 8
				add(list, index, "Coin", s + 4 + t * 58, u, 13 * 4 * t * (1 - t), 0)
			end
		elseif roll < alone then
			row(s, lane(rng), rng:NextInteger(-1, 1) * 10)
		else
			add(list, index, "Hitch", s, lane(rng), 0, 0, nil, rng:NextInteger(1, 12))
		end
	end
	if world.Name == "Story" then
		for i = #list, 1, -1 do
			local kind = list[i].Kind
			if (kind == "Rock" or kind == "Ramp" or kind == "Cube" or kind == "Chest") and Story.near(list[i].S, if kind == "Rock" then Story.Clear else 340) then
				table.remove(list, i)
			end
		end
	end
	table.sort(list, function(a: Item, b: Item)
		return a.S < b.S
	end)
	return list
end

Road.Length = LENGTH

return Road
