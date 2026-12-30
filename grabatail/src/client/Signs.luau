--!strict
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Theme = require(script.Parent.UI.Theme)

local Signs = {}

type Bill = { Gui: BillboardGui, Holder: Part, W: number, H: number, Near: number, Far: number, Now: number, Max: number, Drop: number?, Low: number }
local bills: { Bill } = {}
local HUSH = 0.5
local FLAT = Vector3.new(1, 0, 1)
local kept: Instance? = nil
local screens: { SurfaceGui } = {}
local REACH = 260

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

function Signs.bill(at: Vector3, w: number, h: number, far: number, parent: Instance, near: number?, small: number?): BillboardGui
	local holder = Signs.spot(CFrame.new(at), parent)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(w, h)
	gui.LightInfluence = 0
	gui.MaxDistance = far
	gui.Adornee = holder
	gui.Parent = holder
	table.insert(bills, { Gui = gui, Holder = holder, W = w, H = h, Near = near or w * 2.9, Far = small or math.huge, Now = 1, Max = far, Low = 0 })
	if kept and parent ~= kept then
		gui.MaxDistance = HUSH
	end
	return gui
end

function Signs.drop(gui: BillboardGui, drop: number)
	for _, bill in bills do
		if bill.Gui == gui then
			bill.Drop = drop
		end
	end
end

function Signs.hush(keep: Instance?)
	kept = keep
	for _, bill in bills do
		bill.Gui.MaxDistance = if keep and bill.Holder.Parent ~= keep then HUSH else bill.Max
	end
	for index = #screens, 1, -1 do
		if screens[index].Parent then
			screens[index].MaxDistance = if keep then HUSH else REACH
		else
			table.remove(screens, index)
		end
	end
end

function Signs.step()
	local camera = Workspace.CurrentCamera :: Camera
	local eye = camera.CFrame.Position
	local ease = if camera.ViewportSize.Y < 520 then 0.7 else 1
	for index = #bills, 1, -1 do
		local bill = bills[index]
		if not bill.Holder.Parent then
			bills[index] = bills[#bills]
			bills[#bills] = nil
		elseif bill.Gui.Enabled then
			local flat = ((bill.Holder.CFrame.Position - eye) * FLAT).Magnitude
			local gap = (bill.Holder.CFrame.Position + bill.Gui.StudsOffsetWorldSpace - eye).Magnitude
			local k = if gap < bill.Near then math.max(gap, 1) / bill.Near elseif gap > bill.Far * ease then gap / (bill.Far * ease) else 1
			if bill.Drop then
				local low = bill.Drop * math.clamp((58 - flat) / 22, 0, 1)
				if math.abs(low - bill.Low) > 0.05 then
					bill.Low = low
					bill.Gui.StudsOffsetWorldSpace = Vector3.new(0, -low, 0)
				end
			end
			if math.abs(k - bill.Now) > 0.004 then
				bill.Now = k
				bill.Gui.Size = UDim2.fromScale(bill.W * k, bill.H * k)
			end
		end
	end
end

function Signs.line(gui: Instance, y: number, tall: number, color: Color3, x: number?, wide: number?): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(x or 0, y)
	label.Size = UDim2.fromScale(wide or 1, tall)
	label.FontFace = Theme.Title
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
	gui.MaxDistance = if kept then HUSH else REACH
	table.insert(screens, gui)
	gui.Adornee = part
	gui.Parent = part
	return gui
end

RunService.PreRender:Connect(Signs.step)

return Signs
