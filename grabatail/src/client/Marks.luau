--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Assets = require(script.Parent.Assets)
local Mover = require(script.Parent.Mover)

local Marks = {}
local away = CFrame.new(0, -4000, 0)
local LIME, CREAM = Util.hex("a6f24a"), Util.hex("ffffff")
local clock = 0

local function flat(image: string, size: number): (Part, Decal)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(size, 0.1, size)
	part.CFrame = away
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Top
	decal.Texture = Assets.Images[image] or ""
	decal.ZIndex = 2
	decal.Parent = part
	part.Parent = Workspace
	return part, decal
end

local ring, ringLook = flat("Ring", 13)
local arrow = Instance.new("BillboardGui")
arrow.Name = "Target"
arrow.Size = UDim2.fromScale(4.4, 4.4)
arrow.AlwaysOnTop = true
arrow.LightInfluence = 0
arrow.Enabled = false
local picture = Instance.new("ImageLabel")
picture.BackgroundTransparency = 1
picture.Size = UDim2.fromScale(1, 1)
picture.Image = Assets.Images.Point or ""
picture.Parent = arrow
local holder = Instance.new("Part")
holder.Anchored = true
holder.CanCollide, holder.CanTouch, holder.CanQuery, holder.CastShadow = false, false, false, false
holder.Transparency = 1
holder.Size = Vector3.one
holder.CFrame = away
holder.Parent = Workspace
arrow.Adornee = holder
arrow.Parent = holder
local shown = false

function Marks.ring(at: CFrame, ok: boolean, dt: number)
	clock += dt
	shown = true
	ringLook.Color3 = if ok then LIME else CREAM
	ringLook.Transparency = if ok then 0 else 0.45
	Mover.put(ring, at * CFrame.Angles(0, clock * 1.6, 0))
end

function Marks.target(beast: any, ok: boolean, dt: number)
	if not beast then
		if arrow.Enabled then
			arrow.Enabled = false
		end
		return
	end
	shown = true
	arrow.Enabled = true
	picture.ImageColor3 = if ok then LIME else CREAM
	picture.ImageTransparency = if ok then 0 else 0.35
	Mover.put(holder, CFrame.new(beast.Core.Position + Vector3.new(0, beast.Tall * 0.55 + 4 + math.sin(clock * 9) * 0.5, 0)))
end

function Marks.hide()
	if shown then
		shown = false
		arrow.Enabled = false
		Mover.put(ring, away)
	end
end

return Marks
