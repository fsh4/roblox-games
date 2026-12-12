local R = require("./rbx")
local Instance, Vector3, CFrame, Enum = R.Instance, R.Vector3, R.CFrame, R.Enum

local Brick = {}

local SURFACES = { "TopSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }

local function applyPattern(part, pattern)
	if pattern == "Flat" then
		for _, face in SURFACES do
			part[face] = Enum.SurfaceType.Smooth
		end
		part.BottomSurface = Enum.SurfaceType.Smooth
		return
	end
	if pattern == "Rock" then
		for _, face in SURFACES do
			part[face] = Enum.SurfaceType.Smooth
		end
		part.TopSurface = Enum.SurfaceType.Inlet
		part.BottomSurface = Enum.SurfaceType.Smooth
		return
	end
	local surface = Enum.SurfaceType[pattern]
	for _, face in SURFACES do
		part[face] = surface
	end
	part.BottomSurface = Enum.SurfaceType.Inlet
end

function Brick.model(parent, name)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end

function Brick.part(parent, spec)
	local part = Instance.new(spec.class or "Part")
	part.Name = spec.name or "Part"
	part.Anchored = true
	part.Size = spec.size
	part.CFrame = spec.cf
	part.Color = spec.color
	if spec.material == "Neon" then
		part.Material = Enum.Material.Neon
		applyPattern(part, "Flat")
	else
		part.Material = Enum.Material.Plastic
		applyPattern(part, spec.pattern or "Universal")
	end
	if spec.shape then
		part.Shape = Enum.PartType[spec.shape]
	end
	if spec.transparency then
		part.Transparency = spec.transparency
	end
	if spec.collide == false then
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
	end
	if spec.castShadow == false then
		part.CastShadow = false
	end
	part.Parent = parent
	return part
end

function Brick.box(parent, name, color, x0, y0, z0, x1, y1, z1, pattern, extra)
	local spec = extra or {}
	spec.name = name
	spec.color = color
	spec.pattern = pattern or spec.pattern
	spec.size = Vector3.new(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0))
	spec.cf = CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	return Brick.part(parent, spec)
end

function Brick.label(part, text, color)
	local gui = Instance.new("BillboardGui")
	gui.Name = "BlockoutLabel"
	gui.AlwaysOnTop = false
	gui.Size = R.UDim2.fromScale(10, 2)
	gui.StudsOffsetWorldSpace = Vector3.new(0, part.Size.Y / 2 + 4, 0)
	gui.MaxDistance = 90
	gui.LightInfluence = 0
	local textLabel = Instance.new("TextLabel")
	textLabel.BackgroundTransparency = 1
	textLabel.Size = R.UDim2.fromScale(1, 1)
	textLabel.Text = text
	textLabel.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 18
	limit.MinTextSize = 8
	limit.Parent = textLabel
	textLabel.FontFace = R.Font.fromEnum(Enum.Font.FredokaOne)
	textLabel.TextColor3 = color or R.Color3.new(1, 1, 1)
	textLabel.TextStrokeTransparency = 0
	textLabel.Parent = gui
	gui.Parent = part
	part:SetAttribute("Label", text)
	return gui
end

return Brick
