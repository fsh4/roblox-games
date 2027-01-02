--!strict
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Audio = require(script.Parent.Parent.Sound)
local Icons = require(script.Parent.Icons)
local Shine = require(script.Parent.Shine)
local Theme = require(script.Parent.Theme)

local Kit = {}
local PANEL_W, PANEL_H = 1730, 890
local STUD = 40

local function screen(name: string, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = order
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end
Kit.Gui = screen("Tails", 5)
Kit.Top = screen("TailsTop", 12)
Kit.Bar = screen("TailsBar", 6)
Kit.Bar.IgnoreGuiInset = false
Kit.Bar.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
Kit.Wide = screen("TailsWide", 4)
Kit.Shade = screen("TailsShade", 11)
Kit.Hand = screen("TailsHand", 14)
for _, gui in { Kit.Wide, Kit.Shade, Kit.Hand } do
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ClipToDeviceSafeArea = false
end

local rest = screen("TailsRest", 1)
rest.Enabled = false
local parked: { [GuiObject]: Instance } = {}

function Kit.park(names: { string })
	for _, gui in { Kit.Gui, Kit.Bar, Kit.Top } do
		for _, item in gui:GetChildren() do
			if item:IsA("GuiObject") and table.find(names, item.Name) then
				parked[item] = gui
				item.Parent = rest
			end
		end
	end
end

function Kit.unpark()
	for item, gui in parked do
		item.Parent = gui
	end
	table.clear(parked)
end

export type Kind = "Hud" | "Show" | "Panel" | "Bar" | "Held" | "Home"
local kinds: { [Instance]: Kind } = {}
local scales: { [UIScale]: Kind } = {}
local strokes: { [UIStroke]: { Kind: Kind, Size: number } } = {}
local sizes: { [Kind]: number } = { Hud = 1, Show = 1, Panel = 1, Bar = 1, Held = 1, Home = 1 }
Kit.Phone = false

local function measure()
	local view = (Workspace.CurrentCamera :: Camera).ViewportSize
	Kit.Phone = view.Y < 520
	local base = math.min(view.Y / 1080, view.X / 1720)
	sizes.Hud = math.clamp(if Kit.Phone then base else math.max(base * 0.68, math.min(0.3 + base * 0.48, base)), 0.3, 1.6)
	sizes.Show = math.clamp(base, 0.3, 2)
	sizes.Held = sizes.Hud * (if UserInputService.TouchEnabled then 1 else 1.08)
	sizes.Home = if UserInputService.TouchEnabled then 1 else 1.28
	sizes.Panel = math.clamp(math.min(view.Y * (if Kit.Phone then 0.93 else 0.8) / PANEL_H, view.X * 0.98 / PANEL_W), 0.25, 1.8)
end

local function resize()
	measure()
	for item, kind in scales do
		item.Scale = sizes[kind]
	end
	for stroke, info in strokes do
		stroke.Thickness = info.Size * sizes[info.Kind]
	end
end

local function kindOf(item: Instance?): Kind
	local at = item
	while at do
		local kind = kinds[at]
		if kind then
			return kind
		end
		at = at.Parent
	end
	return "Hud"
end

local seen, looking = Vector2.zero, nil :: RBXScriptConnection?
local function eye()
	if looking then
		looking:Disconnect()
	end
	local camera = Workspace.CurrentCamera
	if camera then
		looking = camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			Kit.check()
		end)
	end
end

function Kit.check(force: boolean?)
	local camera = Workspace.CurrentCamera
	if not camera or camera.ViewportSize.Y < 50 then
		return
	end
	if force or camera.ViewportSize ~= seen then
		seen = camera.ViewportSize
		resize()
	end
end

function Kit.size(kind: Kind): number
	return sizes[kind]
end

function Kit.new(class: string, props: { [string]: any }): any
	local item = Instance.new(class)
	if item:IsA("GuiObject") then
		item.BorderSizePixel = 0
		if props.BackgroundColor3 == nil then
			item.BackgroundTransparency = 1
		end
	end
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

function Kit.stroke(item: Instance, thick: number, color: Color3?, border: boolean?): UIStroke
	local kind = kindOf(item)
	local stroke: UIStroke = Kit.new("UIStroke", {
		Color = color or Theme.Ink,
		Thickness = thick * sizes[kind],
		LineJoinMode = if border then Enum.LineJoinMode.Round else Enum.LineJoinMode.Bevel,
		ApplyStrokeMode = if border then Enum.ApplyStrokeMode.Border else Enum.ApplyStrokeMode.Contextual,
		Parent = item,
	})
	strokes[stroke] = { Kind = kind, Size = thick }
	stroke.Destroying:Once(function()
		strokes[stroke] = nil
	end)
	return stroke
end

function Kit.round(item: Instance, radius: number)
	Kit.new("UICorner", { CornerRadius = UDim.new(0, radius), Parent = item })
end

function Kit.circle(item: Instance)
	Kit.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = item })
end

function Kit.fade(item: Instance, top: Color3, low: Color3, split: number?): UIGradient
	local color = if split
		then ColorSequence.new({ ColorSequenceKeypoint.new(0, top), ColorSequenceKeypoint.new(split, top), ColorSequenceKeypoint.new(math.min(split + 0.02, 1), low), ColorSequenceKeypoint.new(1, low) })
		else ColorSequence.new(top, low)
	return Kit.new("UIGradient", { Color = color, Rotation = 90, Parent = item })
end

function Kit.studs(parent: Instance, size: number, alpha: number, z: number?): ImageLabel
	local image = Kit.new("ImageLabel", { Name = "Studs", Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(size, size), ImageTransparency = alpha, ZIndex = z or 1, Parent = parent })
	Icons.whole(image, "Brick")
	return image
end

function Kit.group(name: string, anchor: Vector2, position: UDim2, w: number, h: number, kind: Kind?, parent: Instance?): Frame
	local frame = Kit.new("Frame", { Name = name, AnchorPoint = anchor, Position = position, Size = UDim2.fromOffset(w, h), Parent = parent or Kit.Gui })
	local own: Kind = kind or "Hud"
	kinds[frame] = own
	local scale = Kit.new("UIScale", { Scale = sizes[own], Parent = frame })
	scales[scale] = own
	return frame
end

export type Text = { Text: string, Size: number, Color: Color3?, Line: number?, Font: Font?, X: Enum.TextXAlignment?, Y: Enum.TextYAlignment?, At: UDim2?, Box: UDim2?, Anchor: Vector2?, Wrap: boolean?, Z: number?, Name: string?, Drop: number?, Rich: boolean? }

local function outline(size: number): number
	return math.clamp(size * 0.105, 3, 9)
end

function Kit.text(parent: Instance, o: Text): TextLabel
	local function make(dy: number, z: number, color: Color3, name: string): TextLabel
		local at = o.At or UDim2.new()
		return Kit.new("TextLabel", {
			Name = name,
			Text = o.Text,
			TextSize = o.Size,
			FontFace = o.Font or Theme.Title,
			RichText = o.Rich or false,
			TextColor3 = color,
			TextXAlignment = o.X or Enum.TextXAlignment.Center,
			TextYAlignment = o.Y or Enum.TextYAlignment.Center,
			TextWrapped = o.Wrap or false,
			Position = at + UDim2.fromOffset(0, dy),
			Size = o.Box or UDim2.fromScale(1, 1),
			AnchorPoint = o.Anchor or Vector2.zero,
			ZIndex = z,
			Parent = parent,
		})
	end
	local z = o.Z or 3
	local line = o.Line or outline(o.Size)
	if o.Drop then
		local under = make(o.Drop, z - 1, Theme.Ink, "Under")
		Kit.stroke(under, line)
	end
	local label = make(0, z, o.Color or Theme.White, o.Name or "Text")
	if line > 0 then
		Kit.stroke(label, line)
	end
	return label
end

function Kit.icon(parent: Instance, name: string, size: number, at: UDim2, anchor: Vector2?, z: number?): ImageLabel
	local image = Kit.new("ImageLabel", { Name = "Icon", Size = UDim2.fromOffset(size, size), Position = at, AnchorPoint = anchor or Vector2.new(0.5, 0.5), ZIndex = z or 3, ScaleType = Enum.ScaleType.Fit, Parent = parent })
	Icons.set(image, name)
	return image
end

function Kit.art(parent: Instance, name: string, size: number, at: UDim2, color: Color3?, alpha: number?, z: number?): ImageLabel
	local image = Kit.new("ImageLabel", { Name = name, Size = UDim2.fromOffset(size, size), Position = at, AnchorPoint = Vector2.new(0.5, 0.5), ImageColor3 = color or Theme.White, ImageTransparency = alpha or 0, ZIndex = z or 2, Parent = parent })
	Icons.whole(image, name)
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

function Kit.badge(parent: Instance, text: string, size: number, at: UDim2): Frame
	local dot = Kit.card(parent, Color3.fromHex("f3141f"), size * 0.32, 4, { Name = "Badge", Size = UDim2.fromOffset(size, size), Position = at, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 12 })
	Kit.text(dot, { Text = text, Size = size * 0.68, Line = 0, Z = 13, At = UDim2.fromOffset(0, -1) })
	return dot
end

export type Button = { Root: TextButton, Face: Frame, Label: TextLabel?, Icon: ImageLabel?, Paint: (string) -> (), Say: (string) -> (), Enabled: boolean }
export type ButtonSpec = { W: number, H: number, Paint: string, Text: string?, TextSize: number?, TextAt: UDim2?, TextBox: UDim2?, TextX: Enum.TextXAlignment?, Icon: string?, IconSize: number?, IconAt: UDim2?, At: UDim2?, Anchor: Vector2?, Radius: number?, Name: string?, Lip: number?, Order: number?, Z: number?, Line: number?, Quiet: boolean?, Shine: number?, Plain: boolean? }

function Kit.button(parent: Instance, o: ButtonSpec, press: () -> ()): Button
	local lip = o.Lip or math.max(6, math.floor(o.H * 0.075))
	local radius = o.Radius or math.clamp(o.H * 0.19, 12, 22)
	local look = Theme.Paint[o.Paint]
	local root = Kit.new("TextButton", {
		Name = o.Name or "Button", Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(o.W, o.H), Position = o.At or UDim2.new(), AnchorPoint = o.Anchor or Vector2.zero, LayoutOrder = o.Order or 0,
		BackgroundColor3 = look.Lip, ZIndex = o.Z or 4, Parent = parent,
	})
	Kit.round(root, radius)
	Kit.stroke(root, o.Line or 5, nil, true)
	local squash = Kit.new("UIScale", { Name = "Press", Parent = root })
	local face = Kit.new("Frame", { Name = "Face", BackgroundColor3 = Theme.White, Size = UDim2.new(1, 0, 1, -lip), ZIndex = 1, Parent = root })
	Kit.round(face, radius)
	local shade = Kit.fade(face, look.Top, look.Face)
	if not o.Plain then
		Kit.round(Kit.studs(face, STUD, 0.72, 2), radius)
	end
	if o.Shine then
		Shine.sweep(face, radius, o.Shine, 3)
	end
	local label: TextLabel?
	if o.Text then
		label = Kit.text(face, { Text = o.Text, Size = o.TextSize or o.H * 0.42, Z = 5, At = o.TextAt or UDim2.fromOffset(0, -1), Box = o.TextBox or UDim2.fromScale(1, 1), X = o.TextX })
	end
	local icon: ImageLabel?
	if o.Icon then
		icon = Kit.icon(face, o.Icon, o.IconSize or o.H * 0.8, o.IconAt or UDim2.fromScale(0.5, 0.5), nil, 4)
	end
	local button: Button
	local isDown, over = false, false
	local tilt = if icon then icon.Rotation else 0
	local function down(on: boolean)
		if on == isDown then
			return
		end
		isDown = on
		face.Position = UDim2.fromOffset(0, if on then lip * 0.7 else 0)
		if on then
			Kit.tween(squash, 0.05, { Scale = 0.94 })
		else
			Kit.tween(squash, 0.28, { Scale = if over then 1.06 else 1 }, Enum.EasingStyle.Back)
		end
	end
	local function hover(on: boolean)
		over = on
		if not isDown then
			Kit.tween(squash, 0.16, { Scale = if on then 1.06 else 1 }, Enum.EasingStyle.Back)
		end
		if icon then
			Kit.tween(icon, 0.2, { Rotation = if on then tilt - 9 else tilt }, Enum.EasingStyle.Back)
		end
	end
	root.MouseButton1Down:Connect(function()
		down(true)
	end)
	root.MouseButton1Up:Connect(function()
		down(false)
	end)
	root.MouseEnter:Connect(function()
		if UserInputService.MouseEnabled then
			hover(true)
			Audio.play("Hover")
		end
	end)
	root.MouseLeave:Connect(function()
		down(false)
		hover(false)
	end)
	root.InputEnded:Connect(function()
		down(false)
	end)
	root.Activated:Connect(function()
		down(false)
		if button.Enabled then
			if not o.Quiet then
				Audio.play("Click")
			end
			press()
		end
	end)
	button = {
		Root = root :: TextButton,
		Face = face :: Frame,
		Label = label,
		Icon = icon,
		Enabled = true,
		Paint = function(name: string)
			local p = Theme.Paint[name]
			root.BackgroundColor3 = p.Lip
			shade.Color = ColorSequence.new(p.Top, p.Face)
		end,
		Say = function(text: string)
			if label then
				label.Text = text
			end
		end,
	}
	return button
end

function Kit.tile(parent: Instance, name: string, icon: string, look: string, at: UDim2, w: number, press: () -> ()): Button
	local button = Kit.button(parent, { W = w, H = w, Paint = look, Radius = w * 0.17, Lip = w * 0.06, Icon = icon, IconSize = w * 0.84, IconAt = UDim2.fromScale(0.5, 0.42), At = at, Name = name, Line = 5 }, press)
	button.Label = Kit.text(button.Root, { Text = name, Size = w * 0.25, Line = 4.4, At = UDim2.new(0, -24, 1, -w * 0.3), Box = UDim2.new(1, 48, 0, w * 0.32), Z = 6 })
	return button
end

export type Bar = { Root: Frame, Fill: Frame, Set: (number) -> (), Grow: (number) -> (), Paint: (Color3) -> () }

function Kit.bar(parent: Instance, w: number, h: number, at: UDim2, color: Color3, anchor: Vector2?): Bar
	local radius = math.min(12, h * 0.3)
	local root = Kit.card(parent, Theme.Empty, radius, 5, { Name = "Bar", Size = UDim2.fromOffset(w, h), Position = at, AnchorPoint = anchor or Vector2.zero, ZIndex = 3 })
	local fill = Kit.card(root, color, radius, 0, { Name = "Fill", Size = UDim2.fromScale(0, 1), ZIndex = 2 })
	Kit.fade(fill, Theme.White, Color3.fromHex("c9cbd8"))
	Kit.new("Frame", { Name = "End", BackgroundColor3 = Theme.Ink, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 5, 1, 0), ZIndex = 3, Parent = fill })
	return {
		Root = root,
		Fill = fill,
		Set = function(k)
			fill.Size = UDim2.fromScale(math.clamp(k, 0, 1), 1)
			fill.Visible = k > 0.02
		end,
		Grow = function(k)
			local goal = math.clamp(k, 0, 1)
			fill.Visible = goal > 0.02
			fill.Size = UDim2.fromScale(0, 1)
			TweenService:Create(fill, TweenInfo.new(0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, 0.12), { Size = UDim2.fromScale(goal, 1) }):Play()
		end,
		Paint = function(c)
			fill.BackgroundColor3 = c
		end,
	}
end

function Kit.row(parent: Instance, gap: number, flat: boolean?, ha: Enum.HorizontalAlignment?, va: Enum.VerticalAlignment?)
	Kit.new("UIListLayout", { Padding = UDim.new(0, gap), FillDirection = if flat then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical, HorizontalAlignment = ha or Enum.HorizontalAlignment.Left, VerticalAlignment = va or Enum.VerticalAlignment.Top, SortOrder = Enum.SortOrder.LayoutOrder, Parent = parent })
end

function Kit.pad(parent: Instance, left: number, top: number, right: number, bottom: number)
	Kit.new("UIPadding", { PaddingLeft = UDim.new(0, left), PaddingTop = UDim.new(0, top), PaddingRight = UDim.new(0, right), PaddingBottom = UDim.new(0, bottom), Parent = parent })
end

function Kit.scroll(parent: Instance, props: { [string]: any }): ScrollingFrame
	local all = {
		Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 12, ScrollBarImageColor3 = Theme.Ink, ScrollBarImageTransparency = 0.55, ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 4, Parent = parent,
	} :: { [string]: any }
	for key, value in props do
		all[key] = value
	end
	return Kit.new("ScrollingFrame", all)
end

function Kit.input(parent: Instance, name: string, hint: string, w: number, h: number, at: UDim2, size: number?): TextBox
	local card = Kit.card(parent, Theme.White, 14, 5, { Name = name, Size = UDim2.fromOffset(w, h), Position = at, ZIndex = 5 })
	return Kit.new("TextBox", {
		Name = "Box", Text = "", PlaceholderText = hint, PlaceholderColor3 = Color3.fromHex("8c90a4"), TextColor3 = Theme.Ink, FontFace = Theme.Body, TextSize = size or h * 0.48, ClearTextOnFocus = false, ClipsDescendants = true,
		Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -28, 1, 0), ZIndex = 6, Parent = card,
	})
end

function Kit.clear(parent: Instance)
	for _, item in parent:GetChildren() do
		if item:IsA("GuiObject") then
			item:Destroy()
		end
	end
end

function Kit.tween(item: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local tween = TweenService:Create(item, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tween:Play()
	return tween
end

function Kit.pop(item: GuiObject, from: number?, time: number?)
	local info = TweenInfo.new(time or 0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local wrap = item:FindFirstChildOfClass("UIScale") :: UIScale?
	local goal = 1
	if wrap and scales[wrap] then
		goal = sizes[scales[wrap]]
	elseif not wrap then
		wrap = Kit.new("UIScale", { Parent = item })
	end
	local scale = wrap :: UIScale
	scale.Scale = goal * (from or 0.6)
	TweenService:Create(scale, info, { Scale = goal }):Play()
end

function Kit.cascade(parent: Instance)
	local items: { GuiObject } = {}
	for _, item in parent:GetChildren() do
		if item:IsA("GuiObject") then
			table.insert(items, item)
		end
	end
	table.sort(items, function(a: GuiObject, b: GuiObject)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for index = 1, math.min(#items, 12) do
		local item = items[index]
		local scale: UIScale = item:FindFirstChildOfClass("UIScale") or Kit.new("UIScale", { Parent = item })
		scale.Scale = 0.55
		TweenService:Create(scale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, index * 0.022), { Scale = 1 }):Play()
	end
end

function Kit.count(label: TextLabel, from: number, to: number, time: number, text: (number) -> string)
	task.spawn(function()
		local t = 0
		while t < time and label.Parent do
			t += task.wait()
			local k = 1 - (1 - math.min(t / time, 1)) ^ 3
			label.Text = text(from + (to - from) * k)
		end
		label.Text = text(to)
	end)
end

Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	eye()
	Kit.check()
end)
eye()
seen = (Workspace.CurrentCamera :: Camera).ViewportSize
resize()

return Kit
