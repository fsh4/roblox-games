--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.Data.World) :: any
local Road = require(Shared.Road)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Buddy = require(script.Parent.Buddy)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Pose = require(script.Parent.Pose)

local RoadView = {}

type Chunk = { Folder: Folder, Parts: { BasePart }, Offsets: { CFrame }, Todo: { any }, World: string, Id: string }
type Thing = { Item: Road.Item, Part: MeshPart?, Buddy: Buddy.Buddy?, Name: string, Base: CFrame, Spin: number }
type Slot = { Index: number, Chunk: Chunk, Things: { Thing }, Gate: { MeshPart }? }

local water: { [string]: string } = { Meadow = "2fc6d8", Savanna = "3cc4c4", Jungle = "1fae9c", Snow = "6fd6f2", Dino = "ff7a1a", Moon = "8a5cff" }
local free: { [string]: { Chunk } } = {}
local slots: { [number]: Slot } = {}
local far = CFrame.new(0, -4000, 0)
local folder = Instance.new("Folder")
folder.Name = "Road"
folder.Parent = Workspace
local extras = Instance.new("Folder")
extras.Name = "Things"
extras.Parent = folder
local pieces: { [string]: { [string]: MeshPart } } = {}
local clock = 0
RoadView.Folder = folder
RoadView.Ahead = 4

local function pieceSource(world: string, id: string): MeshPart
	local map = pieces[world]
	if not map then
		map = Models.children("W_" .. world)
		pieces[world] = map
	end
	return map[world .. "_" .. id]
end

local function build(world: string, id: string): Chunk
	local spec = Data.Pieces[world][id]
	local item = Instance.new("Folder")
	item.Name = world .. id
	local chunk: Chunk = { Folder = item, Parts = {}, Offsets = {}, Todo = {}, World = world, Id = id }
	local ground = pieceSource(world, id):Clone()
	ground.Size = spec.size
	ground.CastShadow = false
	ground.CFrame = far
	ground.Parent = item
	table.insert(chunk.Parts, ground)
	table.insert(chunk.Offsets, CFrame.new(spec.centre))
	if spec.water then
		local pond = Instance.new("Part")
		pond.Anchored = true
		pond.CanCollide, pond.CanTouch, pond.CanQuery, pond.CastShadow = false, false, false, false
		pond.Size = spec.water.size
		pond.Color = Util.hex(water[world])
		pond.Material = if world == "Dino" or world == "Moon" then Enum.Material.Neon else Enum.Material.Plastic
		pond.Transparency = if world == "Dino" or world == "Moon" then 0 else 0.22
		pond.Reflectance = if world == "Dino" or world == "Moon" then 0 else 0.12
		pond.CFrame = far
		pond.Parent = item
		table.insert(chunk.Parts, pond)
		table.insert(chunk.Offsets, CFrame.new(spec.water.at))
	end
	for _, row in spec.props do
		table.insert(chunk.Todo, row)
	end
	item.Parent = folder
	return chunk
end

local function dress(chunk: Chunk, count: number, at: CFrame?): number
	while count > 0 do
		local row = table.remove(chunk.Todo)
		if not row then
			return count
		end
		local base = CFrame.new(row[2], row[3], row[4]) * CFrame.Angles(0, math.rad(row[5]), 0)
		for _, name in Models.Parts[row[1]] or { row[1] } do
			local part = Models.clone(name, row[6])
			local offset = base * Models.offset(name, row[6])
			part.CFrame = if at then at * offset else far
			part.CastShadow = part.Size.Y > 6
			part.Parent = chunk.Folder
			table.insert(chunk.Parts, part)
			table.insert(chunk.Offsets, offset)
			count -= 1
		end
	end
	return 0
end

local function move(chunk: Chunk, at: CFrame?)
	local frames: { CFrame } = table.create(#chunk.Parts)
	for index, offset in chunk.Offsets do
		frames[index] = if at then at * offset else far
	end
	Workspace:BulkMoveTo(chunk.Parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

local function origin(piece: Road.Piece): CFrame
	return CFrame.new(piece.X, 0, -piece.S)
end

local function spawn(road: Road.Road, item: Road.Item): Thing?
	local base = road:frame(item.S, item.U, item.Y)
	if item.Kind == "Coin" then
		return { Item = item, Name = "Coin", Part = Models.take("Coin", extras), Base = base * CFrame.new(0, 2.6, 0), Spin = item.S * 0.05 }
	elseif item.Kind == "Honey" then
		return { Item = item, Name = "Honey", Part = Models.take("Honey", extras), Base = base * CFrame.new(0, 3.4, 0), Spin = 0 }
	elseif item.Kind == "Hitch" then
		return { Item = item, Name = "Hitch", Buddy = Buddy.new(item.Who :: number, extras), Base = base * CFrame.new(0, 3, 0) * CFrame.Angles(0, math.pi, 0), Spin = item.S }
	elseif item.Name then
		local part = Models.take(item.Name, extras)
		part.CFrame = base * Models.offset(item.Name, 1)
		return { Item = item, Name = item.Name, Part = part, Base = base, Spin = 0 }
	end
	return nil
end

local function drop(thing: Thing)
	if thing.Part then
		Models.give(thing.Name, thing.Part)
	elseif thing.Buddy then
		thing.Buddy:free()
	end
end

local function open(road: Road.Road, index: number, taken: { [number]: boolean })
	local piece = road:piece(index)
	local world = Worlds.List[piece.World].Name
	local key = world .. piece.Id
	local list = free[key]
	local chunk = if list then table.remove(list) else nil
	if not chunk then
		chunk = build(world, piece.Id)
	end
	local chosen = chunk :: Chunk
	local at = origin(piece)
	move(chosen, at)
	local things = {}
	for _, item in road:items(index) do
		if not taken[item.Key] then
			local thing = spawn(road, item)
			if thing then
				table.insert(things, thing)
			end
		end
	end
	local slot: Slot = { Index = index, Chunk = chosen, Things = things }
	if index > 0 and Worlds.List[piece.World].From == piece.S then
		local name = "Gate" .. world
		local gate = Models.take(name, extras)
		gate.CFrame = road:frame(piece.S + 2, 0) * Models.offset(name, 1)
		slot.Gate = { gate }
	end
	slots[index] = slot
end

local function shut(index: number)
	local slot = slots[index]
	if not slot then
		return
	end
	slots[index] = nil
	for _, thing in slot.Things do
		drop(thing)
	end
	if slot.Gate then
		Models.give("Gate" .. slot.Chunk.World, slot.Gate[1])
	end
	move(slot.Chunk, nil)
	local key = slot.Chunk.World .. slot.Chunk.Id
	free[key] = free[key] or {}
	table.insert(free[key], slot.Chunk)
end

function RoadView.reset(road: Road.Road, s: number)
	local keep = math.floor(math.max(s, 0) / Road.Length)
	for index in table.clone(slots) do
		shut(index)
	end
	for index = math.max(0, keep - 1), keep + 1 do
		open(road, index, {})
	end
end

function RoadView.sync(road: Road.Road, s: number, taken: { [number]: boolean })
	local here = math.floor(s / Road.Length)
	for index in table.clone(slots) do
		if index < here - 1 or index > here + RoadView.Ahead then
			shut(index)
		end
	end
	for index = math.max(0, here - 1), here + RoadView.Ahead do
		if not slots[index] then
			open(road, index, taken)
			break
		end
	end
	local budget = 10
	for index = here, here + RoadView.Ahead do
		local slot = slots[index]
		if slot and #slot.Chunk.Todo > 0 then
			budget = dress(slot.Chunk, budget, origin(road:piece(index)))
			if budget <= 0 then
				break
			end
		end
	end
end

function RoadView.ready(road: Road.Road, s: number)
	local here = math.floor(math.max(s, 0) / Road.Length)
	for index = here, here + 1 do
		local slot = slots[index]
		if slot then
			dress(slot.Chunk, 400, origin(road:piece(index)))
		end
	end
end

function RoadView.step(s: number, dt: number)
	clock += dt
	for _, slot in slots do
		for _, thing in slot.Things do
			local gap = thing.Item.S - s
			if gap > -30 and gap < 420 then
				if thing.Name == "Coin" then
					Mover.put(thing.Part :: MeshPart, thing.Base * CFrame.Angles(0, clock * 3.4 + thing.Spin, 0))
				elseif thing.Name == "Honey" then
					Mover.put(thing.Part :: MeshPart, thing.Base * CFrame.new(0, math.sin(clock * 3) * 0.4 + 0.4, 0) * CFrame.Angles(0, clock * 1.6, 0))
				elseif thing.Buddy then
					local hop = math.abs(math.sin(clock * 5 + thing.Spin))
					thing.Buddy:pose(thing.Base * CFrame.new(0, hop * 1.1, 0), Pose.cheer(clock + thing.Spin))
				end
			end
		end
	end
end

function RoadView.take(key: number): CFrame?
	local slot = slots[key // 100]
	if not slot then
		return nil
	end
	for index, thing in slot.Things do
		if thing.Item.Key == key then
			table.remove(slot.Things, index)
			drop(thing)
			return thing.Base
		end
	end
	return nil
end

return RoadView
