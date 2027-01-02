--!strict
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Assets = require(script.Parent.Parent.Assets)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Spot = { Shade = 0 }
local DARK, FADE, FOLLOW, STALE = 0.46, 3.2, 12, 0.15
local ROOM, LEAST, HOLE = 1.3, 150, 0.74

local layer = Kit.new("Frame", { Name = "Spot", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 0, Visible = false, Parent = Kit.Wide })
local hole = Kit.new("ImageLabel", { Name = "Hole", BackgroundTransparency = 1, Image = Assets.Images.Spot or "", ImageColor3 = Theme.Ink, ImageTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 0, Parent = layer })
local walls: { Frame } = {}
for index = 1, 4 do
	walls[index] = Kit.new("Frame", { Name = "Wall", BackgroundColor3 = Theme.Ink, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0, Parent = layer })
end
local at: Vector2? = nil
local wide = 0
local goal: any = nil
local dark = DARK
local told = 0

local function lay(centre: Vector2, size: number, clear: number)
	local all = layer.AbsoluteSize
	local left, top = math.floor(centre.X - size / 2), math.floor(centre.Y - size / 2)
	local right, low = left + math.ceil(size), top + math.ceil(size)
	hole.Position, hole.Size = UDim2.fromOffset((left + right) / 2, (top + low) / 2), UDim2.fromOffset(right - left, low - top)
	local rows = { { 0, 0, all.X, top }, { 0, low, all.X, all.Y - low }, { 0, top, left, low - top }, { right, top, all.X - right, low - top } }
	for index, wall in walls do
		local row = rows[index]
		wall.Position = UDim2.fromOffset(row[1], row[2])
		wall.Size = UDim2.fromOffset(math.max(0, row[3]), math.max(0, row[4]))
		wall.BackgroundTransparency = clear
	end
	hole.ImageTransparency = clear
end

local function find(beast: any): (Vector2?, number)
	local camera = Workspace.CurrentCamera :: Camera
	local centre = beast.Core.Position
	local place, inside = camera:WorldToScreenPoint(centre)
	if not inside or place.Z < 1 then
		return nil, 0
	end
	local half = math.max(beast.Tall, beast.Long) * 0.5 * ROOM
	local span = half / (place.Z * math.tan(math.rad(camera.FieldOfView) / 2)) * layer.AbsoluteSize.Y / 2
	return Vector2.new(place.X, place.Y) - layer.AbsolutePosition, math.clamp(span, LEAST * Kit.size("Hud"), layer.AbsoluteSize.Y * 0.42)
end

local function step(dt: number)
	local beast = if os.clock() - told < STALE then goal else nil
	local place, span = nil :: Vector2?, 0
	if beast then
		place, span = find(beast)
	end
	Spot.Shade = math.clamp(Spot.Shade + (if place then dt else -dt) * FADE, 0, 1)
	if Spot.Shade <= 0 then
		if layer.Visible then
			layer.Visible = false
			at = nil
		end
		return
	end
	layer.Visible = true
	if place then
		local k = if at then math.min(1, dt * FOLLOW) else 1
		at = (at or place):Lerp(place, k)
		wide += (span * 2 / HOLE - wide) * k
	end
	local soft = Spot.Shade * Spot.Shade * (3 - 2 * Spot.Shade)
	lay(at :: Vector2, wide * (1 + (1 - soft) * 0.8), 1 - soft * dark)
end

function Spot.aim(beast: any, shade: number?)
	goal, told, dark = beast, os.clock(), shade or DARK
end

function Spot.clear()
	goal, Spot.Shade = nil, 0
end

RunService.PreRender:Connect(step)

return Spot
