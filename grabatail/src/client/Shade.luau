--!strict
local Workspace = game:GetService("Workspace")

local Assets = require(script.Parent.Assets)
local Low = require(script.Parent.Low)
local Mover = require(script.Parent.Mover)

local Shade = {}
local DARK, CLOSE = 0.42, 70
local away = CFrame.new(0, -4000, 0)

export type Spot = { Part: Part, Look: Decal, W: number, L: number, Now: number }

function Shade.new(wide: number, long: number, parent: Instance): Spot
	local part = Instance.new("Part")
	part.Name = "Shade"
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(wide, 0.05, long)
	part.CFrame = away
	local look = Instance.new("Decal")
	look.Face = Enum.NormalId.Top
	look.Texture = Assets.Images.Shade or ""
	look.Transparency = DARK
	look.Parent = part
	part.Parent = parent
	return { Part = part, Look = look, W = wide, L = long, Now = DARK }
end

function Shade.put(spot: Spot, at: Vector3, yaw: number, high: number, ghost: number?)
	if Low.On and (at - (Workspace.CurrentCamera :: Camera).CFrame.Position).Magnitude > CLOSE then
		Mover.put(spot.Part, away)
		return
	end
	local clear = 1 - (1 - DARK) * math.clamp(1 - high / 16, 0.25, 1) * (1 - (ghost or 0))
	if math.abs(clear - spot.Now) > 0.02 then
		spot.Now = clear
		spot.Look.Transparency = clear
	end
	Mover.put(spot.Part, CFrame.new(at.X, at.Y + 0.07, at.Z) * CFrame.Angles(0, yaw, 0))
end

function Shade.hide(spot: Spot)
	Mover.put(spot.Part, away)
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

function Shade.ground(at: Vector3, skip: { Instance }): number
	params.FilterDescendantsInstances = skip
	local hit = Workspace:Raycast(at, Vector3.new(0, -40, 0), params)
	return if hit then hit.Position.Y else 0
end

return Shade
