--!strict
local Theme = require(script.Parent.UI.Theme)

local Signs = {}

function Signs.spot(at: CFrame, parent: Instance): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = at
	part.Parent = parent
	return part
end

function Signs.bill(at: Vector3, w: number, h: number, far: number, parent: Instance): BillboardGui
	local holder = Signs.spot(CFrame.new(at), parent)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(w, h)
	gui.LightInfluence = 0
	gui.MaxDistance = far
	gui.Adornee = holder
	gui.Parent = holder
	return gui
end

function Signs.line(gui: Instance, y: number, tall: number, color: Color3, x: number?, wide: number?): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(x or 0, y)
	label.Size = UDim2.fromScale(wide or 1, tall)
	label.Font = Theme.Title
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = ""
	label.ZIndex = 3
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.Ink
	stroke.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
	stroke.Thickness = 0.11
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = label
	return label
end

function Signs.screen(at: CFrame, w: number, h: number, pixels: number, parent: Instance): SurfaceGui
	local part = Signs.spot(at, parent)
	part.Size = Vector3.new(w, h, 0.05)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(w * pixels, h * pixels)
	gui.LightInfluence = 0.15
	gui.Brightness = 1
	gui.MaxDistance = 260
	gui.Adornee = part
	gui.Parent = part
	return gui
end

return Signs
