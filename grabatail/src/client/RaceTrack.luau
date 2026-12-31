--!strict
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Land = require(Shared.Data.RaceLand)
local Race = require(Shared.Race)
local Util = require(Shared.Util)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)

type Blob = { Item: Race.Item, Body: Part, Eyes: { Part } }
type Flat = { Part: BasePart, At: CFrame }
export type Track = { Folder: Folder, Course: Race.Course, Blobs: { Blob }, Pads: { Flat }, Clock: number }

local RaceTrack = {}
RaceTrack.Base = Vector3.new(3000, 0, 0)
local SEA, BLOB, DARK = "2f9fe8", "7a5cff", "1c1e2e"
local LOOKS: { [string]: { Name: string, Scale: number } } = {
	Slime = { Name = "RaceGoo", Scale = 1 },
	Block = { Name = "RaceBlock", Scale = 0.95 },
	Boost = { Name = "RacePad", Scale = 0.95 },
	Ramp = { Name = "RaceRamp", Scale = 1 },
}
local AWAY = CFrame.new(0, -4000, 0)
local warmed = false

local function still(item: BasePart, parent: Instance)
	item.Anchored = true
	item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = false, false, false, false
	item.Parent = parent
end

local function part(parent: Instance, size: Vector3, at: CFrame, color: string, studs: boolean?): Part
	local item = Instance.new("Part")
	item.Material = Enum.Material.Plastic
	item.TopSurface = if studs then Enum.SurfaceType.Studs else Enum.SurfaceType.Smooth
	item.BottomSurface = Enum.SurfaceType.Smooth
	item.Color = Util.hex(color)
	item.Size = size
	item.CFrame = at + RaceTrack.Base
	still(item, parent)
	return item
end

local function prop(parent: Instance, name: string, scale: number, at: CFrame): BasePart
	local first: BasePart?
	for _, piece in Models.Parts[name] or { name } do
		local item = Models.clone(piece, scale)
		item.CFrame = (at + RaceTrack.Base) * Models.offset(piece, scale)
		still(item, parent)
		first = first or item
	end
	return first :: BasePart
end

function RaceTrack.frame(s: number, u: number): CFrame
	local x, _, z, a = Race.place(s, u)
	return CFrame.new(x, Race.height(s), z) * CFrame.Angles(0, -a, 0) * CFrame.Angles(math.atan((Race.height(s + 3) - Race.height(s - 3)) / 6), 0, 0)
end

function RaceTrack.at(s: number, u: number, y: number): Vector3
	local x, _, z = Race.place(s, u)
	return RaceTrack.Base + Vector3.new(x, y, z)
end

local function ground(folder: Folder)
	local list = Models.children("W_Race")
	for name, info in Land.Parts :: { [string]: { Size: Vector3, Centre: Vector3 } } do
		local mesh = list[name]
		if mesh then
			local item = mesh:Clone()
			item.Size = info.Size
			item.CFrame = CFrame.new(RaceTrack.Base + info.Centre)
			still(item, folder)
		end
	end
	for x = 0, 1 do
		for z = 0, 1 do
			part(folder, Vector3.new(2000, 2, 2000), CFrame.new(-50 + x * 2000, Land.Sea - 1, -1200 + z * 2000), SEA, true)
		end
	end
end

local function blob(folder: Folder, item: Race.Item): Blob
	local at = RaceTrack.frame(item.At, 0)
	local body = part(folder, Vector3.new(7.6, 6, 6.4), at, BLOB, true)
	local eyes = {}
	for index = 1, 4 do
		eyes[index] = part(folder, if index % 2 == 1 then Vector3.new(1.7, 2.1, 0.4) else Vector3.new(0.9, 1.3, 0.4), at, if index % 2 == 1 then "ffffff" else DARK)
	end
	return { Item = item, Body = body, Eyes = eyes }
end

function RaceTrack.warm()
	if warmed then
		return
	end
	warmed = true
	task.spawn(function()
		local list: { Instance } = {}
		for _, mesh in Models.children("W_Race") do
			table.insert(list, mesh)
		end
		pcall(function()
			ContentProvider:PreloadAsync(list)
		end)
	end)
end

function RaceTrack.new(course: Race.Course): Track
	local folder = Instance.new("Folder")
	folder.Name = "RaceTrack"
	local track: Track = { Folder = folder, Course = course, Blobs = {}, Pads = {}, Clock = 0 }
	ground(folder)
	for _, row in Land.Props do
		prop(folder, row[1], row[6], CFrame.new(row[2], row[3], row[4]) * CFrame.Angles(0, math.rad(row[5]), 0))
	end
	for _, item in course.Items do
		if item.Kind == "Blob" then
			table.insert(track.Blobs, blob(folder, item))
		else
			local look = LOOKS[item.Kind]
			local at = RaceTrack.frame(item.At - (if item.Kind == "Ramp" then Race.Ramp.Long / 2 else 0), item.U)
			if item.Kind == "Ramp" then
				at *= CFrame.new(0, 0, -Race.Ramp.Long / 2)
			end
			local made = prop(folder, look.Name, look.Scale, at)
			if item.Kind == "Boost" then
				table.insert(track.Pads, { Part = made, At = made.CFrame })
			end
		end
	end
	folder.Parent = Workspace
	return track
end

function RaceTrack.step(track: Track, step: number, s: number, dt: number)
	track.Clock += dt
	for index, pad in track.Pads do
		Mover.put(pad.Part, pad.At * CFrame.new(0, 0.12 + 0.12 * math.sin(track.Clock * 6 + index), 0))
	end
	for _, item in track.Blobs do
		local far = item.Item.At - s
		if far < -3 then
			Mover.put(item.Body, AWAY)
			for _, eye in item.Eyes do
				Mover.put(eye, AWAY)
			end
		elseif far < 420 then
			local hop = math.abs(math.sin(track.Clock * 5 + item.Item.Phase))
			local at = (RaceTrack.frame(item.Item.At, Race.across(item.Item, step)) + RaceTrack.Base) * CFrame.new(0, 3 + hop * 1.4, 0)
			Mover.put(item.Body, at)
			for index, eye in item.Eyes do
				Mover.put(eye, at * CFrame.new(if index <= 2 then -1.6 else 1.6, 0.8, if index % 2 == 1 then 3.25 else 3.4))
			end
		end
	end
end

return RaceTrack
