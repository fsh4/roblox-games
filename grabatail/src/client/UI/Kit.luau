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
local PANEL_W, PANEL_H = 1290, 850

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

export type Kind = "Hud" | "Panel"
local kinds: { [Instance]: Kind } = {}
local scales: { [UIScale]: Kind } = {}
local strokes: { [UIStroke]: { Kind: Kind, Size: number } } = {}
local sizes: { [Kind]: number } = { Hud = 1, Panel = 1 }
Kit.Phone = false

local function measure()
	local view = (Workspace.CurrentCamera :: Camera).ViewportSize
	Kit.Phone = view.Y < 520
	local base = math.min(view.Y / 1080, view.X / 1720)
	sizes.Hud = math.clamp(if Kit.Phone then base elseif UserInputService.TouchEnabled then base * 0.8 else base * 0.66, 0.3, 1.6)
	sizes.Panel = math.clamp(math.min(view.Y * (if Kit.Phone then 0.88 else 0.67) / PANEL_H, view.X * 0.9 / PANEL_W), 0.25, 1.8)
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
		LineJoinMode = Enum.LineJoinMode.Round,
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

function Kit.sheen(parent: Instance, radius: number, z: number?): Frame
	local frame = Kit.new("Frame", { Name = "Sheen", BackgroundColor3 = Theme.White, Size = UDim2.fromScale(1, 1), ZIndex = z or 2, Parent = parent })
	Kit.round(frame, radius)
	local n = NumberSequenceKeypoint.new
	Kit.new("UIGradient", {
		Rotation = 24,
		Transparency = NumberSequence.new({ n(0, 1), n(0.08, 1), n(0.081, 0.84), n(0.17, 0.84), n(0.171, 1), n(0.2, 1), n(0.201, 0.88), n(0.225, 0.88), n(0.226, 1), n(0.56, 1), n(0.561, 0.86), n(0.68, 0.86), n(0.681, 1), n(1, 1) }),
		Parent = frame,
	})
	return frame
end

function Kit.studs(parent: Instance, size: number, alpha: number, z: number?): ImageLabel
	local image = Kit.new("ImageLabel", { Name = "Studs", Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(size, size), ImageTransparency = alpha, ZIndex = z or 1, Parent = parent })
	Icons.whole(image, "Stud")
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

export type Text = { Text: string, Size: number, Color: Color3?, Line: number?, Font: Enum.Font?, X: Enum.TextXAlignment?, Y: Enum.TextYAlignment?, At: UDim2?, Box: UDim2?, Anchor: Vector2?, Wrap: boolean?, Z: number?, Name: string?, Drop: number? }

local function outline(size: number): number
	return if size >= 80 then 7 elseif size >= 56 then 6 elseif size >= 44 then 5 elseif size >= 34 then 4 else 3.2
end

function Kit.text(parent: Instance, o: Text): TextLabel
	local function make(dy: number, z: number, color: Color3, name: string): TextLabel
		local at = o.At or UDim2.new()
		return Kit.new("TextLabel", {
			Name = name,
			Text = o.Text,
			TextSize = o.Size,
			Font = o.Font or Theme.Title,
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
	local dot = Kit.card(parent, Color3.fromHex("ff2d3b"), size, 4, { Name = "Badge", Size = UDim2.fromOffset(size, size), Position = at, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 12 })
	Kit.text(dot, { Text = text, Size = size * 0.8, Line = 0, Z = 13, At = UDim2.fromOffset(0, -1) })
	return dot
end

export type Button = { Root: TextButton, Face: Frame, Label: TextLabel?, Icon: ImageLabel?, Paint: (string) -> (), Say: (string) -> (), Enabled: boolean }
export type ButtonSpec = { W: number, H: number, Paint: string, Text: string?, TextSize: number?, TextAt: UDim2?, TextBox: UDim2?, TextX: Enum.TextXAlignment?, Icon: string?, IconSize: number?, IconAt: UDim2?, At: UDim2?, Anchor: Vector2?, Radius: number?, Name: string?, Lip: number?, Order: number?, Z: number?, Line: number?, Quiet: boolean?, Shine: number? }

local function gloss(face: Frame, w: number, h: number, radius: number)
	local inset = math.max(radius * 0.72, 10)
	local edge = Kit.new("Frame", { Name = "Edge", BackgroundColor3 = Theme.White, BackgroundTransparency = 0.25, Position = UDim2.fromOffset(inset, h * 0.05), Size = UDim2.new(1, -inset * 2, 0, math.clamp(h * 0.045, 3, 6)), ZIndex = 2, Parent = face })
	Kit.circle(edge)
	Kit.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.62, 0.1), NumberSequenceKeypoint.new(1, 1) }), Parent = edge })
	if w >= 90 and h >= 60 then
		local dot = Kit.new("Frame", { Name = "Dot", BackgroundColor3 = Theme.White, BackgroundTransparency = 0.12, Position = UDim2.new(1, -inset - h * 0.02, 0, h * 0.1), Size = UDim2.fromOffset(h * 0.1, h * 0.065), Rotation = 32, ZIndex = 2, Parent = face })
		Kit.circle(dot)
	end
end

function Kit.button(parent: Instance, o: ButtonSpec, press: () -> ()): Button
	local lip = o.Lip or math.max(8, math.floor(o.H * 0.1))
	local radius = o.Radius or math.min(30, o.H * 0.26)
	local look = Theme.Paint[o.Paint]
	local root = Kit.new("TextButton", {
		Name = o.Name or "Button", Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(o.W, o.H), Position = o.At or UDim2.new(), AnchorPoint = o.Anchor or Vector2.zero, LayoutOrder = o.Order or 0,
		BackgroundColor3 = look.Lip, ZIndex = o.Z or 4, Parent = parent,
	})
	Kit.round(root, radius)
	Kit.stroke(root, o.Line or (if o.H >= 120 then 7 else 5), nil, true)
	local squash = Kit.new("UIScale", { Name = "Press", Parent = root })
	local face = Kit.new("Frame", { Name = "Face", BackgroundColor3 = Theme.White, Size = UDim2.new(1, 0, 1, -lip), ZIndex = 1, Parent = root })
	Kit.round(face, radius)
	local shade = Kit.fade(face, look.Top, look.Face, 0.46)
	gloss(face, o.W, o.H, radius)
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
			Kit.tween(squash, 0.05, { Scale = 0.92 })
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
			shade.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, p.Top), ColorSequenceKeypoint.new(0.46, p.Top), ColorSequenceKeypoint.new(0.48, p.Face), ColorSequenceKeypoint.new(1, p.Face) })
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
	local button = Kit.button(parent, { W = w, H = w, Paint = look, Radius = w * 0.24, Lip = w * 0.08, Icon = icon, IconSize = w * 0.8, IconAt = UDim2.fromScale(0.5, 0.42), At = at, Name = name, Line = 5 }, press)
	button.Label = Kit.text(button.Root, { Text = name, Size = w * 0.27, Line = 5, At = UDim2.new(0, -24, 1, -w * 0.27), Box = UDim2.new(1, 48, 0, w * 0.32), Z = 6 })
	return button
end

export type Bar = { Root: Frame, Fill: Frame, Set: (number) -> (), Paint: (Color3) -> () }

function Kit.bar(parent: Instance, w: number, h: number, at: UDim2, color: Color3, anchor: Vector2?): Bar
	local root = Kit.card(parent, Theme.Slot, h / 2, 5, { Name = "Bar", Size = UDim2.fromOffset(w, h), Position = at, AnchorPoint = anchor or Vector2.zero, ZIndex = 3 })
	local fill = Kit.card(root, color, h / 2, 0, { Name = "Fill", Size = UDim2.fromScale(0, 1), ZIndex = 2 })
	Kit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Theme.White), ColorSequenceKeypoint.new(0.42, Theme.White), ColorSequenceKeypoint.new(0.44, Color3.fromHex("d6d0e4")), ColorSequenceKeypoint.new(1, Color3.fromHex("d6d0e4")) }), Parent = fill })
	return {
		Root = root,
		Fill = fill,
		Set = function(k)
			fill.Size = UDim2.fromScale(math.clamp(k, 0, 1), 1)
			fill.Visible = k > 0.02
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
		Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 12, ScrollBarImageColor3 = Theme.Soft, ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 4, Parent = parent,
	} :: { [string]: any }
	for key, value in props do
		all[key] = value
	end
	return Kit.new("ScrollingFrame", all)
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

(Workspace.CurrentCamera :: Camera):GetPropertyChangedSignal("ViewportSize"):Connect(resize)
resize()

return Kit
