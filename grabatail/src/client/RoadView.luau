--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Data = require(Shared.Data.World) :: any
local Intro = require(Shared.Intro)
local Road = require(Shared.Road)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Buddy = require(script.Parent.Buddy)
local Low = require(script.Parent.Low)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Signs = require(script.Parent.Signs)
local Store = require(script.Parent.Store)
local Theme = require(script.Parent.UI.Theme)
local Water = require(script.Parent.Water)

local RoadView = {}

type Chunk = { Folder: Folder, Parts: { BasePart }, Offsets: { CFrame }, Todo: { any }, World: string, Id: string }
type Thing = { Item: Road.Item, Part: MeshPart?, Lid: MeshPart?, Buddy: Buddy.Buddy?, Name: string, Base: CFrame, Spin: number, Step: ((number, number) -> ())?, Free: (() -> ())? }
type Post = { Name: string, Part: MeshPart, Board: BasePart? }
type Slot = { Index: number, Chunk: Chunk, Things: { Thing }, Posts: { Post } }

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
Low.watch(function(on)
	RoadView.Ahead = if on then 3 else 4
end)
RoadView.Rise = nil :: ((Vector3) -> ())?
RoadView.Thud = nil :: ((Vector3) -> ())?
local EDGE, FLAG = 33, 29
local RISE = 245
local WHEEL = 5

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
		pond.Color = Util.hex(Water.Tones[world])
		pond.Material = if world == "Dino" then Enum.Material.Neon else Enum.Material.SmoothPlastic
		Water.ripple(pond, if world == "Dino" then "ffe08a" else nil)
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
			part.CastShadow = part.Size.Y > 6 and not Low.On
			part.Parent = chunk.Folder
			table.insert(chunk.Parts, part)
			table.insert(chunk.Offsets, offset)
			count -= 1
		end
	end
	return 0
end

local function move(chunk: Chunk, at: CFrame?)
	local frames = {} :: { CFrame }
	for index, offset in chunk.Offsets do
		frames[index] = if at then at * offset else far
	end
	Workspace:BulkMoveTo(chunk.Parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

local function origin(piece: Road.Piece): CFrame
	return CFrame.new(piece.X, 0, -piece.S)
end

local LIGHTS = { Vector3.new(11.1, 16.2, 1.5), Vector3.new(11.1, 10.2, 1.5) }
local RED, GREEN, DARK = Util.hex("ff3b30"), Util.hex("35e04a"), Util.hex("3a3040")

local function car(road: Road.Road, item: Road.Item): Thing
	local name = item.Name :: string
	local part = Models.take(name, extras)
	local lamp: MeshPart? = nil
	local bulbs: { Part } = {}
	local stand = road:frame(item.S - 9, -30) * CFrame.Angles(0, math.pi, 0)
	if item.S % Road.Length < 140 then
		local post = Models.take("TrafficLight", extras)
		stand = road:frame(item.S - 9, 30) * CFrame.Angles(0, math.pi, 0)
		post.CFrame = stand * Models.offset("TrafficLight", 1)
		lamp = post
		for index, at in LIGHTS do
			local bulb = Instance.new("Part")
			bulb.Shape = Enum.PartType.Ball
			bulb.Anchored = true
			bulb.CanCollide, bulb.CanTouch, bulb.CanQuery, bulb.CastShadow = false, false, false, false
			bulb.Size = Vector3.one * 2.5
			bulb.Material = Enum.Material.Neon
			bulb.CFrame = stand * CFrame.new(at.X, at.Y, -at.Z)
			bulb.Parent = extras
			bulbs[index] = bulb
		end
	end
	local was, face = Road.where(item, 0), 1
	return {
		Item = item, Name = name, Part = part, Base = road:frame(item.S, 0), Spin = 0,
		Step = function(_, now)
			local u = Road.where(item, now)
			if math.abs(u - was) > 1e-3 then
				face = if u > was then 1 else -1
			end
			local bob = if u ~= was then math.sin(now * 30) * 0.12 else 0
			was = u
			Mover.put(part, road:frame(item.S, u, bob) * CFrame.Angles(0, -face * math.pi / 2, 0) * Models.offset(name, 1))
			if bulbs[1] then
				local go = Road.light(item, now)
				bulbs[1].Color = if go then DARK else RED
				bulbs[2].Color = if go then GREEN else DARK
			end
		end,
		Free = function()
			if lamp then
				Models.give("TrafficLight", lamp)
			end
			for _, bulb in bulbs do
				bulb:Destroy()
			end
		end,
	}
end

local function domino(road: Road.Road, item: Road.Item): Thing
	local part = Models.take("Domino", extras)
	local side = if item.U > 0 then 1 else -1
	local fallen = false
	return {
		Item = item, Name = "Domino", Part = part, Base = road:frame(item.S, item.U), Spin = 0,
		Step = function(gap)
			local t = math.clamp((165 - gap) / 60, 0, 1)
			local turn = if t < 0.86 then (t / 0.86) ^ 2.6 else 1 - math.sin((t - 0.86) / 0.14 * math.pi) * 0.05
			if t >= 0.86 and not fallen then
				fallen = true
				if RoadView.Thud and gap > 20 then
					RoadView.Thud(road:point(item.S, item.U, 1))
				end
			end
			Mover.put(part, road:frame(item.S, side * 28) * CFrame.Angles(0, 0, side * turn * math.pi / 2) * CFrame.new(side * 2, 0, 0) * CFrame.Angles(0, math.pi / 2, 0) * Models.offset("Domino", 1))
		end,
	}
end

local function shard(road: Road.Road, item: Road.Item): Thing
	local name = item.Name :: string
	local part = Models.take(name, extras)
	local base = road:frame(item.S, item.U) * CFrame.Angles(0, if item.U > 0 then 0.12 else -0.12, 0)
	local risen = false
	return {
		Item = item, Name = name, Part = part, Base = base, Spin = 0,
		Step = function(gap)
			local t = math.clamp((RISE - gap) / 52, 0, 1)
			if t > 0 and not risen then
				risen = true
				if RoadView.Rise and gap > 30 then
					RoadView.Rise(road:point(item.S, item.U, 1))
				end
			end
			local up = 1 - (1 - t) ^ 3 * (1 - 1.6 * t)
			Mover.put(part, base * CFrame.new(0, -15 * (1 - up), 0) * Models.offset(name, 1))
		end,
	}
end

local function make(road: Road.Road, item: Road.Item): Thing?
	local base = road:frame(item.S, item.U, item.Y)
	if item.Move == "Car" then
		return car(road, item)
	elseif item.Move == "Fall" then
		return domino(road, item)
	elseif item.Move == "Grow" then
		return shard(road, item)
	end
	if item.Kind == "Coin" then
		return { Item = item, Name = "Coin", Part = Models.take("Coin", extras), Base = base * CFrame.new(0, 2.6, 0), Spin = item.S * 0.05 }
	elseif item.Kind == "Hitch" then
		return { Item = item, Name = "Hitch", Buddy = Buddy.new(item.Who :: number, extras), Base = base * CFrame.Angles(0, math.pi, 0), Spin = item.S }
	elseif item.Kind == "Cube" then
		if not Intro.on(Store.Profile, "Cube") then
			return nil
		end
		local name = item.Name :: string
		return { Item = item, Name = name, Part = Models.take(name, extras), Base = base * CFrame.new(0, 1.5, 0), Spin = item.S * 0.05 }
	elseif item.Kind == "Chest" then
		return { Item = item, Name = "LuckyChest", Part = Models.take("LuckyChest", extras), Lid = Models.take("LuckyChest_Lid", extras), Base = base * CFrame.Angles(0, math.pi, 0), Spin = item.S }
	elseif item.Phase and item.Name then
		return { Item = item, Name = item.Name, Part = Models.take(item.Name, extras), Base = base, Spin = 0 }
	elseif item.Name then
		local part = Models.take(item.Name, extras)
		part.CFrame = base * Models.offset(item.Name, 1)
		return { Item = item, Name = item.Name, Part = part, Base = base, Spin = 0 }
	end
	return nil
end

local function spawn(road: Road.Road, item: Road.Item): Thing?
	local thing = make(road, item)
	if thing and thing.Step then
		if thing.Part then
			thing.Part.CFrame = far
		end
		thing.Step(300, clock)
	elseif thing and thing.Part then
		if thing.Lid then
			thing.Part.CFrame = thing.Base * Models.offset(thing.Name, 1)
			thing.Lid.CFrame = thing.Base * Models.hinge("LuckyChest_Lid", 1, 0)
		elseif item.Phase then
			thing.Part.CFrame = road:frame(item.S, item.U, WHEEL) * Models.offset(thing.Name, 1)
		elseif item.Kind == "Cube" then
			thing.Part.CFrame = thing.Base * Models.offset(thing.Name, 1)
		elseif item.Kind == "Coin" then
			thing.Part.CFrame = thing.Base
		end
	end
	return thing
end

local function drop(thing: Thing)
	if thing.Free then
		thing.Free()
	end
	if thing.Part then
		Models.give(thing.Name, thing.Part)
		if thing.Lid then
			Models.give("LuckyChest_Lid", thing.Lid)
		end
	elseif thing.Buddy then
		thing.Buddy:free()
	end
end

local function post(slot: Slot, name: string, at: CFrame): Post
	local part = Models.take(name, extras)
	part.CFrame = at * Models.offset(name, 1)
	local item: Post = { Name = name, Part = part }
	table.insert(slot.Posts, item)
	return item
end

local function side(piece: Road.Piece, s: number): number
	if s == piece.S or piece.Id == "A1" or piece.Id == "D" or piece.Id == "B" then
		return 1
	end
	local world = Worlds.List[piece.World].Name
	return if piece.Id == "A2" or world == "Savanna" or world == "Moon" then -1 else 1
end

local function mark(road: Road.Road, slot: Slot, piece: Road.Piece)
	local s = math.ceil(piece.S / Config.Gate) * Config.Gate
	if s > 0 and s < piece.S + Road.Length and Worlds.List[Worlds.at(s)].From ~= s then
		local hand = side(piece, s)
		local at = road:frame(s, EDGE * hand) * CFrame.Angles(0, math.pi + hand * 0.22, 0)
		local screen = Signs.screen(at * CFrame.new(0, 8, -1.08), 10, 3, 50, extras)
		local label = Signs.line(screen, 0.06, 0.88, Theme.White)
		label.Text = Util.comma(s) .. " m"
		post(slot, "MileSign", at).Board = screen.Parent :: BasePart
	end
	local best = if Store.Profile then Store.Profile.Best else 0
	if best >= Config.Gate and best >= piece.S and best < piece.S + Road.Length then
		for _, hand in { 1, -1 } do
			post(slot, "RecordFlag", road:frame(best, FLAG * hand) * CFrame.Angles(0, if hand > 0 then math.pi else 0, 0))
		end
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
	local slot: Slot = { Index = index, Chunk = chosen, Things = things, Posts = {} }
	if index > 0 and Worlds.List[piece.World].From == piece.S then
		post(slot, "Gate" .. world, road:frame(piece.S + 2, 0))
	end
	mark(road, slot, piece)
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
	for _, item in slot.Posts do
		Models.give(item.Name, item.Part)
		if item.Board then
			item.Board:Destroy()
		end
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

local PAST, GONE = -5, CFrame.new(0, -4000, 0)
local function wheel(road: Road.Road, thing: Thing, now: number)
	local u = Road.where(thing.Item, now)
	Mover.put(thing.Part :: MeshPart, road:frame(thing.Item.S, u, WHEEL) * CFrame.Angles(0, 0, -u / WHEEL) * Models.offset(thing.Name, 1))
end

function RoadView.step(s: number, dt: number, road: Road.Road?, now: number?)
	Water.drift(dt)
	clock += dt
	for _, slot in slots do
		for _, thing in slot.Things do
			local gap = thing.Item.S - s
			if gap > -30 and gap < 420 then
				if thing.Step then
					thing.Step(gap, now or clock)
				elseif thing.Name == "Coin" then
					Mover.put(thing.Part :: MeshPart, if gap < PAST then GONE else thing.Base * CFrame.Angles(0, clock * 3.4 + thing.Spin, 0))
				elseif thing.Item.Phase then
					if road then
						wheel(road, thing, now or clock)
					end
				elseif thing.Item.Kind == "Cube" then
					local at = thing.Base * CFrame.new(0, math.sin(clock * 3 + thing.Spin) * 0.6 + 0.6, 0) * CFrame.Angles(0, clock * 1.5 + thing.Spin, 0)
					Mover.put(thing.Part :: MeshPart, at * Models.offset(thing.Name, 1))
				elseif thing.Lid then
					local beat = (clock * 0.9 + thing.Spin) % 1
					local hop = if beat < 0.24 then math.sin(beat / 0.24 * math.pi) else 0
					local at = thing.Base * CFrame.new(0, hop * 0.9, 0) * CFrame.Angles(0, 0, math.sin(beat * 26) * 0.05 * hop)
					Mover.put(thing.Part :: MeshPart, at * Models.offset("LuckyChest", 1))
					Mover.put(thing.Lid, at * Models.hinge("LuckyChest_Lid", 1, hop * 0.32))
				elseif thing.Buddy then
					thing.Buddy:step(thing.Base, "Wave", dt, 0)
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
