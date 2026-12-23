--!strict
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Audio = require(script.Parent.Parent.Sound)
local Icons = require(script.Parent.Icons)
local Input = require(script.Parent.Parent.Input)

local Kit = {}

Kit.Navy = Color3.fromHex("2b2350")
Kit.Cream = Color3.fromHex("fff4dc")
Kit.Paper = Color3.fromHex("ffe7b8")
Kit.Lime = Color3.fromHex("8ee53f")
Kit.Pink = Color3.fromHex("ff5fa2")
Kit.Yellow = Color3.fromHex("ffcf4a")
Kit.Blue = Color3.fromHex("5fb4ff")
Kit.Red = Color3.fromHex("ff5d57")
Kit.White = Color3.new(1, 1, 1)
Kit.Grey = Color3.fromHex("b9b2c9")
Kit.Title = Enum.Font.FredokaOne
Kit.Body = Enum.Font.BuilderSansExtraBold

local gui = Instance.new("ScreenGui")
gui.Name = "Tails"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 5
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
Kit.Gui = gui

local scales: { UIScale } = {}
local strokes: { [UIStroke]: number } = {}
Kit.Scale = 1

local function measure(): number
	local view = (Workspace.CurrentCamera :: Camera).ViewportSize
	local scale = math.min(view.Y / 720, view.X / 1240)
	if view.Y < 520 then
		scale *= 1.16
	end
	return math.clamp(scale, 0.45, 1.8)
end

local function resize()
	Kit.Scale = measure()
	for _, item in scales do
		item.Scale = Kit.Scale
	end
	for stroke, base in strokes do
		stroke.Thickness = base * Kit.Scale
	end
end

local function set(item: Instance, props: { [string]: any }): any
	for key, value in props do
		if key ~= "Parent" then
			(item :: any)[key] = value
		end
	end
	if props.Parent then
		item.Parent = props.Parent
	end
	return item
end

function Kit.new(class: string, props: { [string]: any }): any
	local item = Instance.new(class)
	if item:IsA("GuiObject") then
		item.BorderSizePixel = 0
		if props.BackgroundColor3 == nil then
			item.BackgroundTransparency = 1
		end
	end
	return set(item, props)
end

function Kit.stroke(item: Instance, thick: number, color: Color3?, border: boolean?): UIStroke
	local stroke: UIStroke = Kit.new("UIStroke", {
		Color = color or Kit.Navy,
		Thickness = thick * Kit.Scale,
		LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = if border then Enum.ApplyStrokeMode.Border else Enum.ApplyStrokeMode.Contextual,
		Parent = item,
	})
	strokes[stroke] = thick
	stroke.Destroying:Once(function()
		strokes[stroke] = nil
	end)
	return stroke
end

function Kit.round(item: Instance, radius: number)
	Kit.new("UICorner", { CornerRadius = UDim.new(0, radius), Parent = item })
end

function Kit.group(name: string, anchor: Vector2, position: UDim2, w: number, h: number, parent: Instance?): Frame
	local frame = Kit.new("Frame", { Name = name, AnchorPoint = anchor, Position = position, Size = UDim2.fromOffset(w, h), Parent = parent or gui })
	local scale = Kit.new("UIScale", { Scale = Kit.Scale, Parent = frame })
	table.insert(scales, scale)
	return frame
end

export type Text = { Text: string, Size: number, Color: Color3?, Line: number?, Font: Enum.Font?, X: Enum.TextXAlignment?, At: UDim2?, Box: UDim2?, Anchor: Vector2?, Wrap: boolean?, Z: number?, Name: string?, LineColor: Color3? }

function Kit.text(parent: Instance, o: Text): TextLabel
	local label = Kit.new("TextLabel", {
		Name = o.Name or "Text",
		Text = o.Text,
		TextSize = o.Size,
		Font = o.Font or Kit.Title,
		TextColor3 = o.Color or Kit.White,
		TextXAlignment = o.X or Enum.TextXAlignment.Center,
		TextWrapped = o.Wrap or false,
		Position = o.At or UDim2.new(),
		Size = o.Box or UDim2.fromScale(1, 1),
		AnchorPoint = o.Anchor or Vector2.zero,
		ZIndex = o.Z or 2,
		Parent = parent,
	})
	if (o.Line or 0) > 0 then
		Kit.stroke(label, o.Line :: number, o.LineColor)
	end
	return label
end

function Kit.icon(parent: Instance, name: string, size: number, at: UDim2, anchor: Vector2?, z: number?): ImageLabel
	local image = Kit.new("ImageLabel", { Name = "Icon", Size = UDim2.fromOffset(size, size), Position = at, AnchorPoint = anchor or Vector2.new(0.5, 0.5), ZIndex = z or 3, ScaleType = Enum.ScaleType.Fit, Parent = parent })
	Icons.set(image, name)
	return image
end

function Kit.card(parent: Instance, color: Color3, radius: number, line: number, props: { [string]: any }): Frame
	local all = { BackgroundColor3 = color, Parent = parent }
	for key, value in props do
		all[key] = value
	end
	local frame = Kit.new("Frame", all)
	Kit.round(frame, radius)
	if line > 0 then
		Kit.stroke(frame, line, nil, true)
	end
	return frame
end

local function darker(color: Color3, by: number): Color3
	return color:Lerp(Color3.fromHex("1c1440"), by)
end
Kit.darker = darker

export type Button = { Root: TextButton, Face: Frame, Label: TextLabel?, Paint: (Color3) -> (), Enabled: boolean }
export type ButtonSpec = { W: number, H: number, Color: Color3, Text: string?, TextSize: number?, Icon: string?, IconSize: number?, IconAt: UDim2?, TextAt: UDim2?, At: UDim2?, Anchor: Vector2?, Radius: number?, Name: string?, Lip: number?, Order: number?, Z: number? }

function Kit.button(parent: Instance, o: ButtonSpec, press: () -> ()): Button
	local lip = o.Lip or 8
	local radius = o.Radius or 18
	local root = Kit.new("TextButton", {
		Name = o.Name or "Button", Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(o.W, o.H), Position = o.At or UDim2.new(), AnchorPoint = o.Anchor or Vector2.zero, LayoutOrder = o.Order or 0,
		BackgroundColor3 = darker(o.Color, 0.42), ZIndex = o.Z or 3, Parent = parent,
	})
	Kit.round(root, radius)
	Kit.stroke(root, 4, nil, true)
	local face = Kit.new("Frame", { Name = "Face", BackgroundColor3 = o.Color, Size = UDim2.new(1, 0, 1, -lip), ZIndex = 3, Parent = root })
	Kit.round(face, radius)
	local shine = Kit.new("Frame", { Name = "Shine", BackgroundColor3 = Kit.White, BackgroundTransparency = 0.72, Size = UDim2.new(1, -16, 0, math.max(6, o.H * 0.1)), Position = UDim2.fromOffset(8, 6), ZIndex = 3, Parent = face })
	Kit.round(shine, 8)
	local label: TextLabel?
	if o.Text then
		label = Kit.text(face, { Text = o.Text, Size = o.TextSize or 30, Line = 3.5, Z = 5, At = o.TextAt, Box = UDim2.fromScale(1, 1) })
	end
	if o.Icon then
		Kit.icon(face, o.Icon, o.IconSize or o.H * 0.8, o.IconAt or UDim2.fromScale(0.5, 0.5), nil, 4)
	end
	local button: Button
	local function down(on: boolean)
		face.Position = UDim2.fromOffset(0, if on then lip - 2 else 0)
	end
	root.MouseButton1Down:Connect(function()
		down(true)
	end)
	root.MouseButton1Up:Connect(function()
		down(false)
	end)
	root.MouseLeave:Connect(function()
		down(false)
	end)
	root.InputEnded:Connect(function()
		down(false)
	end)
	root.Activated:Connect(function()
		down(false)
		if button.Enabled then
			Audio.play("Click")
			press()
		end
	end)
	button = {
		Root = root,
		Face = face,
		Label = label,
		Enabled = true,
		Paint = function(color)
			face.BackgroundColor3 = color
			root.BackgroundColor3 = darker(color, 0.42)
		end,
	}
	return button
end

function Kit.pop(item: GuiObject, from: number?)
	local scale = item:FindFirstChild("Pop") :: UIScale?
	if not scale then
		local wrap = item:FindFirstChildOfClass("UIScale")
		if wrap then
			local goal = Kit.Scale
			wrap.Scale = goal * (from or 0.6)
			TweenService:Create(wrap, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = goal }):Play()
			return
		end
		scale = Kit.new("UIScale", { Name = "Pop", Parent = item })
	end
	local s = scale :: UIScale
	s.Scale = from or 0.6
	TweenService:Create(s, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

function Kit.tween(item: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local tween = TweenService:Create(item, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tween:Play()
	return tween
end

export type Panel = { Root: Frame, Body: Frame, Open: () -> (), Close: () -> (), Shown: boolean, First: GuiObject?, OnClose: (() -> ())? }
local current: any
Kit.Watch = {} :: { (boolean) -> () }

local function tell(on: boolean)
	for _, fn in Kit.Watch do
		task.spawn(fn, on)
	end
end

local shade = Kit.new("Frame", { Name = "Shade", BackgroundColor3 = Color3.fromHex("1c1440"), BackgroundTransparency = 1, Size = UDim2.fromScale(1.4, 1.4), Position = UDim2.fromScale(-0.2, -0.2), ZIndex = 1, Visible = false, Active = true, Parent = gui })

function Kit.panel(name: string, title: string, color: Color3, w: number, h: number): Panel
	local root = Kit.group(name, Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, 8), w, h)
	root.ZIndex = 20
	root.Visible = false
	root.Active = true
	local base = Kit.card(root, Kit.Navy, 30, 5, { Size = UDim2.new(1, 0, 1, 10), ZIndex = 1 })
	base.Name = "Base"
	local paper = Kit.card(root, Kit.Cream, 30, 0, { Size = UDim2.fromScale(1, 1), ZIndex = 1, ClipsDescendants = true })
	local head = Kit.new("Frame", { Name = "Head", BackgroundColor3 = color, Size = UDim2.new(1, 0, 0, 74), ZIndex = 2, Parent = paper })
	Kit.round(head, 30)
	Kit.new("Frame", { BackgroundColor3 = color, Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 1, -34), ZIndex = 2, Parent = head })
	local awning = Kit.new("ImageLabel", { Name = "Awning", Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 0, 70), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(60, 30), ImageColor3 = color, ZIndex = 3, Parent = paper })
	Icons.whole(awning, "Awning")
	Kit.text(root, { Text = title, Size = 46, Line = 5, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(34, 12), Box = UDim2.new(1, -140, 0, 54), Z = 6, Name = "Title" })
	local body = Kit.new("Frame", { Name = "Body", Position = UDim2.fromOffset(24, 108), Size = UDim2.new(1, -48, 1, -126), ZIndex = 4, Parent = root })
	local panel: any
	Kit.button(root, { W = 64, H = 64, Color = Kit.Red, Text = "X", TextSize = 34, At = UDim2.new(1, 12, 0, -14), Anchor = Vector2.new(1, 0), Radius = 20, Lip = 7, Name = "Close", Z = 8 }, function()
		panel.Close()
	end)
	panel = {
		Root = root,
		Body = body,
		Shown = false,
		Open = function()
			if panel.Shown then
				return
			end
			if current then
				current.Close()
			end
			current = panel
			panel.Shown = true
			root.Visible = true
			shade.Visible = true
			Kit.tween(shade, 0.2, { BackgroundTransparency = 0.5 })
			Kit.pop(root, 0.7)
			if Input.Kind == "Pad" and panel.First then
				GuiService.SelectedObject = panel.First
			end
			tell(true)
		end,
		Close = function()
			if not panel.Shown then
				return
			end
			panel.Shown = false
			if current == panel then
				current = nil
			end
			root.Visible = false
			shade.Visible = false
			shade.BackgroundTransparency = 1
			GuiService.SelectedObject = nil
			local after = panel.OnClose
			if after then
				after()
			end
			tell(false)
		end,
	}
	return panel
end

function Kit.shut()
	if current then
		current.Close()
	end
end

function Kit.scroll(parent: Instance, props: { [string]: any }): ScrollingFrame
	local frame = Kit.new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 10, ScrollBarImageColor3 = Kit.Navy, ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 4, Parent = parent,
	})
	return set(frame, props)
end

(Workspace.CurrentCamera :: Camera):GetPropertyChangedSignal("ViewportSize"):Connect(resize)
resize()

return Kit
