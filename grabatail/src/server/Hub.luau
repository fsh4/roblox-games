--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Pens = require(Shared.Pens)
local World = require(Shared.Data.World) :: any

local Hub = {}

local function block(size: Vector3, at: CFrame, query: boolean, parent: Instance): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.Transparency = 1
	part.CanTouch = false
	part.CanQuery = query
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.CFrame = at
	part.Parent = parent
	return part
end

function Hub.start()
	local folder = Instance.new("Folder")
	folder.Name = "Walk"
	for _, row in World.Hub.boxes do
		local x0, x1, z0, z1, y = row[1], row[2], row[3], row[4], row[5]
		local high = if y >= 40 then 60 else 0
		local size = Vector3.new(x1 - x0, 12 + high, z1 - z0)
		block(size, CFrame.new((x0 + x1) / 2, (if y >= 40 then 60 else y) - size.Y / 2, (z0 + z1) / 2), true, folder)
	end
	for _, row in World.Hub.solids do
		block(Vector3.new(row[5], row[6], row[7]), CFrame.new(row[1], row[2], row[3]) * CFrame.Angles(0, math.rad(row[4]), 0), false, folder)
	end
	for index = 1, Pens.Count do
		block(Vector3.new(49, 4, 43), Pens.at(index) * CFrame.new(0, Pens.Floor - 2, 0), true, folder)
	end
	local wall = block(Vector3.new(400, 80, 4), CFrame.new(0, 40, -30), false, folder)
	wall.Name = "Front"
	folder.Parent = Workspace
end

return Hub
