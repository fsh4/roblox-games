--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Pose = require(script.Parent.Pose)
local Shade = require(script.Parent.Shade)

local Buddy = {}
Buddy.__index = Buddy

export type Look = { Name: string, Hat: string, Skin: string, Shirt: string, Legs: string, Sleeve: string }

local looks: { Look } = {
	{ Name = "Granny", Hat = "HatGranny", Skin = "f1c7a3", Shirt = "b48ce8", Legs = "8b6bc4", Sleeve = "b48ce8" },
	{ Name = "Chef", Hat = "HatChef", Skin = "c98f63", Shirt = "f6f6fa", Legs = "4b5268", Sleeve = "f6f6fa" },
	{ Name = "Viking", Hat = "HatViking", Skin = "f3c9a0", Shirt = "9a6236", Legs = "6b4430", Sleeve = "f3c9a0" },
	{ Name = "Cowboy", Hat = "HatCowboy", Skin = "d9a070", Shirt = "e05252", Legs = "3f66b0", Sleeve = "e05252" },
	{ Name = "Astronaut", Hat = "HatAstronaut", Skin = "f1c7a3", Shirt = "eef1f8", Legs = "dfe4f0", Sleeve = "eef1f8" },
	{ Name = "Pirate", Hat = "HatPirate", Skin = "b57c52", Shirt = "3a3550", Legs = "8a5a36", Sleeve = "f6f6fa" },
	{ Name = "Clown", Hat = "HatClown", Skin = "fbe9e0", Shirt = "ffd23c", Legs = "ff5fa2", Sleeve = "4d9bff" },
	{ Name = "King", Hat = "HatKing", Skin = "f1c7a3", Shirt = "c23b4e", Legs = "5a3a8a", Sleeve = "c23b4e" },
	{ Name = "Duck", Hat = "HatDuck", Skin = "8d5a3a", Shirt = "ffd94a", Legs = "ff9a3c", Sleeve = "ffd94a" },
	{ Name = "Shark", Hat = "HatShark", Skin = "f3c9a0", Shirt = "6f93b8", Legs = "557699", Sleeve = "6f93b8" },
	{ Name = "Robot", Hat = "HatRobot", Skin = "aab4c8", Shirt = "8b97b0", Legs = "6b7690", Sleeve = "aab4c8" },
	{ Name = "Hero", Hat = "HatHero", Skin = "c98f63", Shirt = "3f7fe0", Legs = "2f5fb8", Sleeve = "3f7fe0" },
}
Buddy.Looks = looks

local shapes: { { any } } = {
	{ "UpperTorso", Vector3.new(2, 1.56, 1), "Shirt", CFrame.new(0, 0.02, 0) },
	{ "LowerTorso", Vector3.new(1.98, 0.46, 0.98), "Legs", CFrame.new() },
	{ "RightUpperArm", Vector3.new(0.98, 1.1, 0.98), "Sleeve", CFrame.new(0, 0.03, 0) },
	{ "LeftUpperArm", Vector3.new(0.98, 1.1, 0.98), "Sleeve", CFrame.new(0, 0.03, 0) },
	{ "RightLowerArm", Vector3.new(0.92, 1.24, 0.92), "Skin", CFrame.new(0, -0.15, 0) },
	{ "LeftLowerArm", Vector3.new(0.92, 1.24, 0.92), "Skin", CFrame.new(0, -0.15, 0) },
	{ "RightUpperLeg", Vector3.new(0.98, 1.12, 0.96), "Legs", CFrame.new(0.01, -0.02, 0) },
	{ "LeftUpperLeg", Vector3.new(0.98, 1.12, 0.96), "Legs", CFrame.new(-0.01, -0.02, 0) },
	{ "RightLowerLeg", Vector3.new(0.92, 1.44, 0.9), "Legs", CFrame.new(0, -0.08, 0) },
	{ "LeftLowerLeg", Vector3.new(0.92, 1.44, 0.9), "Legs", CFrame.new(0, -0.08, 0) },
}

local away = CFrame.new(0, -4000, 0)

function Buddy.new(who: number, parent: Instance)
	local look = looks[(who - 1) % #looks + 1]
	local folder = Instance.new("Folder")
	folder.Name = look.Name
	local parts: { [string]: BasePart } = {}
	local function block(name: string, size: Vector3, color: string)
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.Massless = true
		part.Material = Enum.Material.Plastic
		part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		part.Size = size
		part.Color = Util.hex(color)
		part.CFrame = away
		part.Parent = folder
		parts[name] = part
		return part
	end
	for _, row in shapes do
		block(row[1], row[2], (look :: any)[row[3]])
	end
	local head = block("Head", Vector3.new(2, 1, 1), look.Skin)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.one * 1.25
	mesh.Parent = head
	local face = Instance.new("Decal")
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = head
	local hat = Models.clone(look.Hat)
	hat.CFrame = away
	hat.Parent = folder
	folder.Parent = parent
	return setmetatable({ Look = look, Folder = folder, Parts = parts, Hat = hat, Fit = CFrame.new(0, 0.6, 0) * Models.offset(look.Hat, 1), Core = away, Shade = Shade.new(3.4, 3.4, folder) }, Buddy)
end

export type Buddy = typeof(Buddy.new(1, workspace))

function Buddy.pose(self: Buddy, root: CFrame, pose: Pose.Pose)
	self.Core = root
	local at = Pose.place(root, pose)
	Shade.put(self.Shade, Vector3.new(root.X, 0, root.Z), 0, math.max(root.Y - 3, 0))
	for _, row in shapes do
		Mover.put(self.Parts[row[1]], at[row[1]] * row[4])
	end
	local head = at.Head * CFrame.new(0, -0.05, 0)
	Mover.put(self.Parts.Head, head)
	Mover.put(self.Hat, head * self.Fit)
end

function Buddy.free(self: Buddy)
	self.Folder:Destroy()
end

return Buddy
