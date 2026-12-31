--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Race = require(Shared.Race)
local Util = require(Shared.Util)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)

type Theme = { Floor: { string }, Side: string, Edge: { string }, Block: string, Size: number, Props: { { any } } }
type Blob = { Item: Race.Item, Body: Part, Eyes: { Part }, Hop: number }
export type Track = { Folder: Folder, Blobs: { Blob }, Pads: { Part }, Clock: number }

local RaceTrack = {}
RaceTrack.Base = Vector3.new(3000, 0, 0)
local CELL, BACK, OVER, BANK = 160, 80, 240, 90
local HALF = Race.Lanes * Race.Wide / 2
local THEMES: { Theme } = {
	{ Floor = { "ffb25a", "ffa246" }, Side = "5fcf45", Edge = { "ffffff", "ff5a5a" }, Block = "Hay", Size = 1, Props = { { "Oak", 0.8 }, { "Flowers", 1.6 }, { "Mushroom", 1.8 }, { "Bush", 1.5 }, { "Fence", 1.4 } } },
	{ Floor = { "8fd8ff", "7accf8" }, Side = "ff9ecb", Edge = { "ffffff", "4a9dff" }, Block = "ToyBlock", Size = 0.62, Props = { { "ToyBlock", 1.1 }, { "CrayonRed", 1.3 }, { "Balloon", 0.55 }, { "ToyBlock", 1.7 }, { "BigFlower", 1.6 } } },
	{ Floor = { "c9a2ff", "ba8ffa" }, Side = "ffe07a", Edge = { "ffffff", "ff8a2a" }, Block = "Hay", Size = 1, Props = { { "Palm", 0.9 }, { "BigFlower", 1.8 }, { "MapleGold", 0.9 }, { "Mushroom", 2.2 }, { "Balloon", 0.55 } } },
}
local GOO, SHINE, BLOB = "58d63a", "b6ff8a", "7a5cff"

local function part(parent: Instance, size: Vector3, at: CFrame, color: string, studs: boolean?): Part
	local item = Instance.new("Part")
	item.Anchored = true
	item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = false, false, false, false
	item.Material = Enum.Material.Plastic
	item.TopSurface = if studs then Enum.SurfaceType.Studs else Enum.SurfaceType.Smooth
	item.BottomSurface = Enum.SurfaceType.Smooth
	item.Color = Util.hex(color)
	item.Size = size
	item.CFrame = at + RaceTrack.Base
	item.Parent = parent
	return item
end

local function prop(parent: Instance, name: string, scale: number, at: CFrame)
	local item = Models.clone(name, scale)
	item.Anchored = true
	item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = false, false, false, false
	item.CFrame = (at + RaceTrack.Base) * Models.offset(name, scale)
	item.Parent = parent
end

local function theme(s: number): Theme
	return THEMES[math.clamp(math.floor(s / Race.Long * #THEMES) + 1, 1, #THEMES)]
end

local function ground(folder: Folder)
	local rng = Random.new(4)
	for from = -BACK, Race.Long + OVER - 1, CELL do
		local long = math.min(CELL, Race.Long + OVER - from)
		local mid, look = -(from + long / 2), theme(from + long / 2)
		for lane = 1, Race.Lanes do
			part(folder, Vector3.new(Race.Wide, 1, long), CFrame.new(Race.side(lane), -0.5, mid), look.Floor[lane % 2 + 1], true)
		end
		for _, side in { -1, 1 } do
			part(folder, Vector3.new(BANK, 1, long), CFrame.new(side * (HALF + 2 + BANK / 2), -0.6, mid), look.Side, true)
			for index = 0, long // 20 - 1 do
				part(folder, Vector3.new(2, 2, 20), CFrame.new(side * (HALF + 1), 0.4, -(from + index * 20 + 10)), look.Edge[index % 2 + 1], true)
			end
			for index = 0, 2 do
				local pick = look.Props[rng:NextInteger(1, #look.Props)]
				local s = from + index * 54 + rng:NextNumber(0, 26)
				prop(folder, pick[1], pick[2] * rng:NextNumber(0.85, 1.15), CFrame.new(side * (HALF + 16 + rng:NextNumber(0, 26)), 0, -s) * CFrame.Angles(0, rng:NextNumber() * 6, 0))
			end
		end
	end
end

local function line(folder: Folder, s: number)
	local cell = HALF * 2 / 20
	for x = 0, 19 do
		for z = 0, 2 do
			part(folder, Vector3.new(cell, 0.2, cell), CFrame.new(-HALF + (x + 0.5) * cell, 0.1, -(s + z * cell)), if (x + z) % 2 == 0 then "ffffff" else "1c1e2e")
		end
	end
	for _, side in { -1, 1 } do
		part(folder, Vector3.new(4, 22, 4), CFrame.new(side * (HALF + 3), 11, -s), "ff5a5a", true)
	end
	for index = 0, 9 do
		for row = 0, 1 do
			part(folder, Vector3.new((HALF * 2 + 10) / 10, 3, 4), CFrame.new(-HALF - 5 + (index + 0.5) * (HALF * 2 + 10) / 10, 20.5 + row * 3, -s), if (index + row) % 2 == 0 then "ffffff" else "1c1e2e", true)
		end
	end
end

local function slime(folder: Folder, item: Race.Item)
	local at = CFrame.new(Race.side(item.Lane), 0, -item.At)
	part(folder, Vector3.new(7, 0.3, 5), at * CFrame.new(0, 0.15, 0), GOO)
	part(folder, Vector3.new(5, 0.3, 7.4), at * CFrame.new(0, 0.18, 0), GOO)
	part(folder, Vector3.new(1.8, 1.4, 1.8), at * CFrame.new(-1.6, 0.7, 1), GOO)
	part(folder, Vector3.new(1.2, 0.9, 1.2), at * CFrame.new(1.7, 0.5, -1.4), GOO)
	part(folder, Vector3.new(1.6, 0.1, 1), at * CFrame.new(1, 0.39, 1.7), SHINE)
end

local function boost(folder: Folder, item: Race.Item): Part
	local at = CFrame.new(Race.side(item.Lane), 0, -item.At)
	local pad = part(folder, Vector3.new(7, 0.3, 9), at * CFrame.new(0, 0.15, 0), "20b8ff")
	for index = -1, 1 do
		for _, side in { -1, 1 } do
			part(folder, Vector3.new(3.4, 0.2, 1), at * CFrame.new(side * 1.25, 0.36, index * 2.7) * CFrame.Angles(0, -side * 0.62, 0), "fff36b")
		end
	end
	return pad
end

local function blob(folder: Folder, item: Race.Item): Blob
	local body = part(folder, Vector3.new(9, 7, 8), CFrame.new(0, 3.5, -item.At), BLOB, true)
	local eyes = {}
	for index, side in { -1, 1 } do
		eyes[index * 2 - 1] = part(folder, Vector3.new(1.9, 2.3, 0.4), CFrame.new(side * 1.9, 4, -item.At + 4), "ffffff")
		eyes[index * 2] = part(folder, Vector3.new(1, 1.4, 0.4), CFrame.new(side * 1.9, 4, -item.At + 4.2), "1c1e2e")
	end
	return { Item = item, Body = body, Eyes = eyes, Hop = item.Phase }
end

function RaceTrack.new(course: Race.Course): Track
	local folder = Instance.new("Folder")
	folder.Name = "RaceTrack"
	local track: Track = { Folder = folder, Blobs = {}, Pads = {}, Clock = 0 }
	ground(folder)
	line(folder, 6)
	line(folder, Race.Long)
	for _, item in course.Items do
		if item.Kind == "Slime" then
			slime(folder, item)
		elseif item.Kind == "Boost" then
			table.insert(track.Pads, boost(folder, item))
		elseif item.Kind == "Blob" then
			table.insert(track.Blobs, blob(folder, item))
		else
			local look = theme(item.At)
			prop(folder, look.Block, look.Size, CFrame.new(Race.side(item.Lane), 0, -item.At))
		end
	end
	folder.Parent = Workspace
	return track
end

function RaceTrack.step(track: Track, step: number, dt: number)
	track.Clock += dt
	local glow = Util.hex("20b8ff"):Lerp(Util.hex("9beeff"), 0.5 + 0.5 * math.sin(track.Clock * 7))
	for _, pad in track.Pads do
		pad.Color = glow
	end
	for _, item in track.Blobs do
		local x = (Race.blob(item.Item, step) - (Race.Lanes + 1) / 2) * Race.Wide
		local hop = math.abs(math.sin(track.Clock * 5 + item.Hop))
		local at = RaceTrack.Base + Vector3.new(x, hop * 1.6, -item.Item.At)
		Mover.put(item.Body, CFrame.new(at + Vector3.new(0, 3.5, 0)))
		for index, eye in item.Eyes do
			local side = if index <= 2 then -1 else 1
			Mover.put(eye, CFrame.new(at + Vector3.new(side * 1.9, 4.2, if index % 2 == 1 then 4.05 else 4.25)))
		end
	end
end

function RaceTrack.at(u: number, s: number): Vector3
	return RaceTrack.Base + Vector3.new((u - (Race.Lanes + 1) / 2) * Race.Wide, 0, -s)
end

return RaceTrack
