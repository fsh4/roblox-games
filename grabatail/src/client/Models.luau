--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.Data.World) :: any
local Worlds = require(Shared.Worlds)

export type Info = { size: Vector3, centre: Vector3, pivot: Vector3 }

local Models = {}
local library = ReplicatedStorage:WaitForChild("Models")
local props: { [string]: MeshPart } = {}

for _, folder in library:GetChildren() do
	if string.sub(folder.Name, 1, 2) == "P_" then
		for _, part in folder:GetChildren() do
			props[part.Name] = part :: MeshPart
		end
	end
end

local infos = Data.Props :: { [string]: Info }
local parts: { [string]: { string } } = {}
for name in infos do
	if not string.find(name, "_") then
		parts[name] = { name }
	end
end
parts.Windmill = { "Windmill", "Windmill_Sails" }
parts.Crate = { "Crate", "Crate_Lid" }
parts.GoldCrate = { "GoldCrate", "GoldCrate_Lid" }
for _, name in { "EggLucky", "EggSpotty", "EggStripe", "EggCandy", "EggGolden", "EggCrystal", "EggCosmic", "EggRainbow", "EggDream", "CrateMix" } do
	parts[name] = { name, name .. "_Lid" }
end
for _, world in Worlds.List do
	parts["Crate" .. world.Name] = { "Crate" .. world.Name, "Crate" .. world.Name .. "_Lid" }
end
parts.LuckyChest = { "LuckyChest", "LuckyChest_Lid" }
parts.Cannon = { "Cannon", "Cannon_Barrel" }
Models.Infos = infos
Models.Parts = parts

function Models.shape(name: string): string
	return name
end

function Models.clone(name: string, scale: number?): MeshPart
	local part = props[name]:Clone()
	if scale and scale ~= 1 then
		part.Size = infos[name].size * scale
	end
	return part
end

function Models.offset(name: string, scale: number): CFrame
	local info = infos[name]
	return CFrame.new((info.pivot + info.centre) * scale)
end

function Models.hinge(name: string, scale: number, angle: number): CFrame
	local info = infos[name]
	return CFrame.new(info.pivot * scale) * CFrame.Angles(angle, 0, 0) * CFrame.new(info.centre * scale)
end

function Models.late(name: string): Instance?
	return if string.sub(name, 1, 2) == "A_" then library:FindFirstChild("B_" .. string.sub(name, 3)) else nil
end

function Models.children(name: string): { [string]: MeshPart }
	local map = {}
	for _, item in library:WaitForChild(name):GetChildren() do
		map[item.Name] = item :: MeshPart
	end
	local late = Models.late(name)
	for _, item in if late then late:GetChildren() else {} do
		map[item.Name] = item :: MeshPart
	end
	return map
end

local pools: { [string]: { MeshPart } } = {}
local away = CFrame.new(0, -4000, 0)

function Models.take(name: string, parent: Instance, scale: number?): MeshPart
	local pool = pools[name]
	local part = if pool then table.remove(pool) else nil
	if not part then
		local fresh = Models.clone(name)
		fresh.CFrame = away
		part = fresh
	end
	local item = part :: MeshPart
	item.Size = infos[name].size * (scale or 1)
	item.Parent = parent
	return item
end

function Models.give(name: string, part: MeshPart)
	local pool = pools[name]
	if not pool then
		pool = {}
		pools[name] = pool
	end
	part.CFrame = away
	table.insert(pool, part)
end

return Models
