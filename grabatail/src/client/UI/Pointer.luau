--!strict
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

export type Aim = { Item: GuiObject?, World: Vector3?, At: UDim2?, Dim: boolean?, Slide: boolean?, Keys: { string }?, Beat: boolean?, Side: boolean? }

local Pointer = {}
local HAND, PAD, SPOT = 176, 12, 150
local BEAT, PRESS, LIFT = 1.15, 0.5, 26
local FLY, BORED = 10, 5
local TRACK, TRACK_H, DRIFT = 330, 46, 0.42
local DIM = 0.42
local GOLD, NIGHT = Theme.Gold, Theme.Ink

local layer = Kit.new("Frame", { Name = "Pointer", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = Kit.Hand })

type Hoop = { Root: Frame, Line: UIStroke, Corner: UICorner }
local function hoop(name: string, order: number, color: Color3): Hoop
	local root = Kit.new("Frame", { Name = name, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = order, Visible = false, Parent = layer })
	return {
		Root = root,
		Corner = Kit.new("UICorner", { CornerRadius = UDim.new(0, 18), Parent = root }),
		Line = Kit.new("UIStroke", { Color = color, Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = root }),
	}
end
local walls: { Frame } = {}
for index = 1, 4 do
	walls[index] = Kit.new("Frame", { Name = "Wall", BackgroundColor3 = NIGHT, BackgroundTransparency = 1, ZIndex = 1, Visible = false, Parent = layer })
end
local edge, ring, echo, tap = hoop("Edge", 2, NIGHT), hoop("Ring", 3, GOLD), hoop("Echo", 3, GOLD), hoop("Tap", 5, Theme.White)
tap.Corner.CornerRadius = UDim.new(0.5, 0)

local rail = Kit.new("Frame", { Name = "Rail", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = NIGHT, BackgroundTransparency = 0.5, ZIndex = 4, Visible = false, Parent = layer })
Kit.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = rail })
for _, side in { -1, 1 } do
	local head = Kit.new("ImageLabel", { Name = "Head", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + side * 0.42, 0.5), Size = UDim2.fromScale(0.13, 0.13), SizeConstraint = Enum.SizeConstraint.RelativeXX, Rotation = side * -90, ImageColor3 = GOLD, ZIndex = 5, Parent = rail })
	Icons.whole(head, "Point")
end
local hand = Kit.new("ImageLabel", { Name = "Hand", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.55, 0.06), ZIndex = 8, Parent = layer })
Icons.set(hand, "Cursor")

type Cap = { Root: Frame, Face: Frame, Text: TextLabel }
local keys = Kit.group("Keys", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.7), 420, 130, "Hud", Kit.Hand)
keys.Visible = false
local caps: { Cap } = {}
for index = 1, 2 do
	local root = Kit.card(keys, Color3.fromHex("b9c0cf"), 22, 6, { Name = "Cap", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(120, 120), ZIndex = 2 })
	local face = Kit.card(root, Theme.White, 22, 0, { Name = "Face", Size = UDim2.new(1, 0, 1, -14), ZIndex = 3 })
	caps[index] = { Root = root, Face = face, Text = Kit.text(face, { Text = "", Size = 66, Color = NIGHT, Line = 0, Z = 4 }) }
end

local aim: Aim? = nil
local mark = ""
local clock, held = 0, 0
local spot: Vector2? = nil

local function seen(item: GuiObject): boolean
	local at: Instance? = item
	while at and at:IsA("GuiObject") do
		if not at.Visible then
			return false
		end
		at = at.Parent
	end
	return at ~= nil and at:IsA("ScreenGui") and at.Enabled and item.AbsoluteSize.X > 6
end

local function frame(hoop: Hoop, x: number, y: number, w: number, h: number, thick: number, alpha: number, round: number)
	hoop.Root.Visible = alpha < 1
	hoop.Root.Position, hoop.Root.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	hoop.Line.Thickness, hoop.Line.Transparency = thick, alpha
	hoop.Corner.CornerRadius = UDim.new(0, round)
end

local function dim(x: number, y: number, w: number, h: number, on: boolean)
	local all = layer.AbsoluteSize
	local left, right, top, low = x - w / 2, x + w / 2, y - h / 2, y + h / 2
	local boxes = { { 0, 0, all.X, top }, { 0, low, all.X, all.Y - low }, { 0, top, left, h }, { right, top, all.X - right, h } }
	for index, wall in walls do
		local box = boxes[index]
		wall.Visible = on
		wall.Position, wall.Size = UDim2.fromOffset(box[1], box[2]), UDim2.fromOffset(math.max(box[3], 0), math.max(box[4], 0))
		wall.BackgroundTransparency = 1 - DIM * math.min(held * 4, 1)
	end
end

local function typed(names: { string })
	local wide = if #names == 1 then 90 + #names[1] * 46 else 120
	local down = if #names == 1 then clock % BEAT > PRESS and clock % BEAT < PRESS + 0.22 else false
	for index, cap in caps do
		local name = names[index]
		cap.Root.Visible = name ~= nil
		if name then
			local push = if #names == 1 then down else math.floor(clock / 0.7) % 2 == index - 1
			cap.Text.Text = name
			cap.Root.Size = UDim2.fromOffset(wide, 120)
			cap.Root.Position = UDim2.new(0.5, (index - (#names + 1) / 2) * 150, 0.5, 0)
			cap.Face.Position = UDim2.fromOffset(0, if push then 9 else 0)
			cap.Face.BackgroundColor3 = if push then GOLD else Theme.White
		end
	end
end

local function hide()
	layer.Visible, keys.Visible = false, false
	spot = nil
end

local function step(dt: number)
	local now = aim
	if not now then
		return
	end
	clock += dt
	held += dt
	local k = Kit.size("Hud")
	local from = layer.AbsolutePosition
	keys.Visible = now.Keys ~= nil
	if now.Keys then
		keys.Position = now.At or UDim2.fromScale(0.5, 0.7)
		typed(now.Keys)
		if not now.Item then
			layer.Visible = false
			return
		end
	end
	local x, y, w, h = 0, 0, SPOT * k, SPOT * k
	local boxed = false
	if now.Item then
		local whole, on = pcall(seen, now.Item)
		if not whole or not on then
			hide()
			return
		end
		local at, size = now.Item.AbsolutePosition - from, now.Item.AbsoluteSize
		x, y, w, h = at.X + size.X / 2, at.Y + size.Y / 2, size.X, size.Y
		boxed = true
	elseif now.World then
		local at, inside = (Workspace.CurrentCamera :: Camera):WorldToScreenPoint(now.World)
		if not inside then
			hide()
			return
		end
		x, y = at.X - from.X, at.Y - from.Y
	elseif now.At then
		local all = layer.AbsoluteSize
		x, y = all.X * now.At.X.Scale + now.At.X.Offset * k, all.Y * now.At.Y.Scale + now.At.Y.Offset * k
	end
	layer.Visible = true
	local beat = clock % BEAT
	local press = if now.Slide then 1 elseif now.Beat ~= nil then (if now.Beat then 1 else 0) else math.clamp(1 - math.abs(beat - PRESS - 0.08) / 0.16, 0, 1)
	local rush = 1 + math.clamp((held - BORED) / 3, 0, 1) * 0.35
	local round = math.min(w, h) * 0.24 + PAD * k
	local pulse = (math.sin(clock * 5) + 1) * 3 * k
	ring.Root.Visible, edge.Root.Visible, echo.Root.Visible = boxed, boxed, boxed
	if boxed then
		local pad = PAD * k * 2 + pulse
		frame(edge, x, y, w + pad, h + pad, 13 * k, 0.25, round)
		frame(ring, x, y, w + pad, h + pad, 7.5 * k, 0, round)
		local u = math.clamp((beat - PRESS) / (BEAT - PRESS), 0, 1)
		frame(echo, x, y, w + pad + u * 56 * k * rush, h + pad + u * 56 * k * rush, 6 * k * (1 - u), if beat < PRESS then 1 else 0.15 + u * 0.85, round + u * 20 * k)
	end
	dim(x, y, w + PAD * k * 2, h + PAD * k * 2, boxed and now.Dim == true)
	rail.Visible = now.Slide == true
	local tip = if boxed then Vector2.new(x + math.min(w * 0.2, 90 * k), y + math.min(h * 0.18, 60 * k)) else Vector2.new(x, y)
	local down = boxed and not now.Side and tip.Y + HAND * k * 0.8 > layer.AbsoluteSize.Y
	if now.Side then
		tip = Vector2.new(x + w / 2 + PAD * k * 2, y)
	elseif down then
		tip = Vector2.new(tip.X, y - h * 0.3)
	elseif now.Slide then
		rail.Position, rail.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(TRACK * k, TRACK_H * k)
		tip += Vector2.new(math.sin(clock * 3.2) * TRACK * DRIFT * k, 0)
	end
	local old = spot or Vector2.new(layer.AbsoluteSize.X * 0.5, layer.AbsoluteSize.Y * 0.62)
	local new = if now.Slide or now.World then tip else old:Lerp(tip, math.min(1, dt * FLY))
	spot = new
	local lift = LIFT * k * rush * (1 - press)
	hand.Position = UDim2.fromOffset(new.X + lift * (if now.Side then 1.4 else 0.7), new.Y + (if now.Side then 0 elseif down then -lift else lift))
	local size = HAND * k * (1.04 - press * 0.12) * rush
	hand.Size = UDim2.fromOffset(size, size)
	hand.AnchorPoint = if down then Vector2.new(0.45, 0.94) else Vector2.new(0.55, 0.06)
	hand.Rotation = (if now.Side then -96 elseif down then 158 else -22) + press * 5
	local u = if now.Beat ~= nil then (if now.Beat then 0.35 else 1) else math.clamp((beat - PRESS - 0.05) / 0.42, 0, 1)
	local wide = (30 + u * 120) * k
	frame(tap, new.X, new.Y, wide, wide, 7 * k * (1 - u * 0.7), if now.Slide or beat < PRESS and now.Beat == nil then 1 else u, wide / 2)
end

function Pointer.set(now: Aim?, name: string?)
	if not now then
		if aim then
			aim, mark = nil, ""
			hide()
		end
		return
	end
	aim = now
	if mark ~= (name or "") then
		mark = name or ""
		held, clock = 0, 0
	end
end

function Pointer.high(): boolean
	local at = spot
	return at ~= nil and layer.Visible and at.Y < layer.AbsoluteSize.Y * 0.2
end

function Pointer.on(): string
	return if aim and (layer.Visible or keys.Visible) then mark else ""
end

RunService.PreRender:Connect(step)

return Pointer
