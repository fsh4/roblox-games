--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local World = require(Shared.Data.World) :: any

local Hub = {}

function Hub.start()
	local folder = Instance.new("Folder")
	folder.Name = "Walk"
	for _, row in World.Hub.boxes do
		local x0, x1, z0, z1, y = row[1], row[2], row[3], row[4], row[5]
		local part = Instance.new("Part")
		part.Anchored = true
		part.Transparency = 1
		part.CanQuery = true
		part.CastShadow = false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.Size = Vector3.new(x1 - x0, 12 + (if y >= 40 then 60 else 0), z1 - z0)
		part.CFrame = CFrame.new((x0 + x1) / 2, (if y >= 40 then 60 else y) - part.Size.Y / 2, (z0 + z1) / 2)
		part.Parent = folder
	end
	local wall = Instance.new("Part")
	wall.Name = "Front"
	wall.Anchored = true
	wall.Transparency = 1
	wall.CanQuery = false
	wall.Size = Vector3.new(280, 80, 4)
	wall.CFrame = CFrame.new(0, 40, -30)
	wall.Parent = folder
	folder.Parent = Workspace
end

return Hub
