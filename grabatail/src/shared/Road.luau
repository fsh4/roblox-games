--!strict
local Worlds = require(script.Parent.Worlds)

local LENGTH, BEND, HILL = 200, 32, 12

export type Item = { Kind: string, S: number, U: number, Y: number, Key: number, Name: string?, Half: number, Who: number? }
export type Piece = { Index: number, World: number, Id: string, Kind: string, X: number, S: number }

local Road = {}
Road.__index = Road

local kinds = { A1 = "A", A2 = "A", B = "B", C = "C", D = "D" }
local ids = { "A1", "A2", "B", "C", "D" }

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

local function lane(rng: Random): number
	return rng:NextInteger(-2, 2) * 6.5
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
	for slot = 0, slots - 1 do
		local s = piece.S + 24 + slot * 36 + rng:NextNumber(-4, 4)
		local roll = rng:NextNumber()
		local function rock(at: number, u: number)
			add(list, index, "Rock", at, u, 0, 5, world.Obstacles[rng:NextInteger(1, #world.Obstacles)])
		end
		local function row(at: number, u: number, bend: number)
			for i = 0, 5 do
				add(list, index, "Coin", at + i * 5, math.clamp(u + math.sin(i / 5 * math.pi) * bend, -16, 16), 0, 0)
			end
		end
		if early and slot < 3 then
			row(s, if slot == 0 then 0 elseif slot == 1 then -7 else 7, 0)
		elseif early and slot == 3 then
			add(list, index, "Hitch", s, 0, 0, 0, nil, rng:NextInteger(1, 12))
		elseif roll < 0.3 * world.Rocks then
			local u = lane(rng)
			rock(s, u)
			local other = if u > 0 then u - 13 else u + 13
			if rng:NextNumber() < 0.25 * piece.World then
				rock(s + rng:NextNumber(-2, 2), if math.abs(u) < 1 then 13 else -u)
			end
			row(s - 12, other, 0)
		elseif roll < 0.42 * world.Rocks then
			local u = rng:NextInteger(0, 1) * 2 - 1
			rock(s, u * 9.5)
			rock(s + 2, u * -1.5)
			row(s - 10, u * -13, 0)
		elseif roll < 0.6 then
			row(s, lane(rng), rng:NextInteger(-1, 1) * 9)
		elseif roll < 0.7 and piece.Kind ~= "D" and not ramp and slot < 4 then
			ramp = true
			local u = rng:NextInteger(-1, 1) * 8
			add(list, index, "Ramp", s, u, 0, 7.5, "Ramp")
			for i = 1, 7 do
				local t = i / 8
				add(list, index, "Coin", s + 4 + t * 58, u, 13 * 4 * t * (1 - t), 0)
			end
		elseif roll < 0.78 then
			add(list, index, "Honey", s, lane(rng), 0, 0, "Honey")
		else
			add(list, index, "Hitch", s, lane(rng), 0, 0, nil, rng:NextInteger(1, 12))
		end
	end
	table.sort(list, function(a: Item, b: Item)
		return a.S < b.S
	end)
	return list
end

Road.Length = LENGTH

return Road
