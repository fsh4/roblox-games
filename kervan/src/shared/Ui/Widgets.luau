local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")

local UDim2 = E.UDim2
local V2 = E.Vector2.new
local W = {}

W.OUTLINE = 3
-- text outlines: thin and soft (Builder Sans), a third of what v10's round face used
W.STROKE_K = 0.6

function W.new(class, props, parent)
	local inst = E.Instance.new(class)
	for k, v in props do
		inst[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end
local new = W.new

function W.corner(parent, px)
	return new("UICorner", { CornerRadius = E.UDim.new(0, px) }, parent)
end

function W.stroke(parent, color, thick, transparency)
	return new("UIStroke", {
		Color = color,
		Thickness = thick,
		Transparency = transparency or 0,
		ApplyStrokeMode = E.Enum.ApplyStrokeMode.Border,
		LineJoinMode = E.Enum.LineJoinMode.Round,
	}, parent)
end

-- UIGradient multiplies with the background colour, so the base goes white
function W.gradient(parent, top, bottom, rotation)
	parent.BackgroundColor3 = E.Color3.new(1, 1, 1)
	return new("UIGradient", {
		Color = E.ColorSequence.new(top, bottom),
		Rotation = rotation or 90,
	}, parent)
end

function W.box(parent, name, pos, size, color, o)
	o = o or {}
	local f = new(o.button and "TextButton" or "Frame", {
		Name = name,
		Position = pos,
		Size = size,
		AnchorPoint = o.anchor or V2(0, 0),
		BackgroundColor3 = color,
		BackgroundTransparency = o.tr or 0,
		BorderSizePixel = 0,
		ZIndex = o.z or 1,
		ClipsDescendants = o.clip or false,
	}, parent)
	if o.button then
		f.Text = ""
		f.AutoButtonColor = false
	end
	if o.corner then
		W.corner(f, o.corner)
	end
	return f
end

function W.text(parent, name, pos, size, text, o)
	o = o or {}
	local l = new("TextLabel", {
		Name = name,
		Position = pos,
		Size = size,
		AnchorPoint = o.anchor or V2(0, 0),
		BackgroundTransparency = 1,
		Text = text,
		RichText = o.rich or false,
		FontFace = o.font or T.label,
		TextSize = o.size or 20,
		TextColor3 = o.color or T.cream,
		TextXAlignment = o.alignX or E.Enum.TextXAlignment.Left,
		TextYAlignment = E.Enum.TextYAlignment.Center,
		TextWrapped = o.wrap or false,
		ZIndex = o.z or 2,
	}, parent)
	if o.stroke ~= false then
		new("UIStroke", {
			Color = T.ink,
			Thickness = (o.strokeThick or 2) * W.STROKE_K,
			Transparency = 0.15,
			ApplyStrokeMode = E.Enum.ApplyStrokeMode.Contextual,
			LineJoinMode = E.Enum.LineJoinMode.Round,
		}, l)
	end
	return l
end

function W.image(parent, name, key, pos, size, o)
	o = o or {}
	return new("ImageLabel", {
		Name = name,
		Position = pos,
		Size = size,
		AnchorPoint = o.anchor or V2(0, 0),
		BackgroundTransparency = 1,
		Image = T.IMG[key] or key,
		ScaleType = o.tile and E.Enum.ScaleType.Tile or E.Enum.ScaleType.Fit,
		TileSize = o.tile and UDim2.new(0, o.tile, 0, o.tile) or UDim2.new(1, 0, 1, 0),
		ZIndex = o.z or 3,
	}, parent)
end

-- thin brass line just inside a frame's ink outline
-- an item slot's look: a soft top light (gradient over the fill) and a colour strip at the bottom for the
-- item's kind. W.slotPaint(slot, group) colours it, nil = empty.
function W.slotDress(b, z)
	new("UIGradient", { Color = E.ColorSequence.new(E.Color3.new(1, 1, 1), E.Color3.fromRGB(150, 150, 150)), Rotation = 90 }, b)
	local strip = W.box(b, "Strip", UDim2.new(0.5, 0, 1, -4), UDim2.new(1, -14, 0, 5), T.gold, { anchor = V2(0.5, 1), corner = 3, z = z })
	strip.Visible = false
	return strip
end

function W.slotPaint(b, strip, group, empty)
	local c = group and T.GROUP[group]
	if c then
		b.BackgroundColor3 = c:Lerp(T.ink, 0.45)
		strip.BackgroundColor3 = c:Lerp(E.Color3.new(1, 1, 1), 0.25)
		strip.Visible = true
	else
		b.BackgroundColor3 = empty or T.track
		strip.Visible = false
	end
end

function W.trim(parent, inset, radius, z, color, tr)
	local f = W.box(parent, "Trim", UDim2.new(0, inset, 0, inset), UDim2.new(1, -2 * inset, 1, -2 * inset), T.ink, { tr = 1, corner = radius, z = z })
	W.stroke(f, color or T.brass, 2, tr or 0)
	return f
end

-- drop shadow block under a frame (same shape, offset down)
local function shadow(parent, name, pos, size, anchor, radius, z, dy)
	local s = W.box(parent, name .. "Shadow", pos + UDim2.new(0, 0, 0, dy or 5), size, T.ink, { anchor = anchor, tr = 0.35, corner = radius, z = math.max(z - 1, 1) })
	return s
end

-- dark walnut plate with ink outline and brass trim
function W.wood(parent, name, pos, size, o)
	o = o or {}
	local z = o.z or 2
	local r = o.corner or 12
	shadow(parent, name, pos, size, o.anchor, r, z, 4).BackgroundTransparency = 0.6
	local f = W.box(parent, name, pos, size, T.woodTop, { anchor = o.anchor, corner = r, z = z, button = o.button, tr = o.tr })
	W.gradient(f, o.top or T.woodTop, o.bottom or T.woodBottom, 90)
	W.stroke(f, T.ink, W.OUTLINE)
	W.trim(f, 2, math.max(r - 2, 2), z, T.rim, 0.88)
	return f
end

-- square menu tile (Settings / Pack): coloured face, brass trim, icon + calligraphic label
function W.tile(parent, name, pos, label, color, key, z)
	z = z or 4
	local size = UDim2.new(0, 90, 0, 90)
	shadow(parent, name, pos, size, nil, 10, z, 6)
	local b = W.box(parent, name, pos, size, color, { corner = 10, z = z, button = true })
	W.gradient(b, color, color:Lerp(T.ink, 0.25), 90)
	W.stroke(b, T.ink, W.OUTLINE)
	W.trim(b, 3, 7, z + 1, T.brassLight)
	W.image(b, "Icon", key, UDim2.new(0.5, 0, 0, 4), UDim2.new(0, 60, 0, 60), { anchor = V2(0.5, 0), z = z + 2 })
	W.text(b, "Label", UDim2.new(0, 0, 1, -28), UDim2.new(1, 0, 0, 24), label, { font = T.title, size = 22, alignX = E.Enum.TextXAlignment.Center, z = z + 3 })
	return b
end

-- a round-cornered colour button (popular Roblox look): gradient face, dark outline, light inner rim
function W.button(parent, name, pos, size, color, o)
	o = o or {}
	local z = o.z or 6
	local r = o.corner or 12
	local b = W.box(parent, name, pos, size, color, { anchor = o.anchor, corner = r, z = z, button = true })
	W.gradient(b, color:Lerp(E.Color3.new(1, 1, 1), 0.22), color:Lerp(T.ink, 0.18), 90)
	W.stroke(b, T.ink, o.outline or W.OUTLINE)
	W.trim(b, 2, math.max(r - 2, 2), z + 1, T.rim, 0.6)
	return b
end

-- the light disc / pill that holds a HUD icon or number on the screen edge: dark, see-through, dark outline
function W.chip(parent, name, pos, size, o)
	o = o or {}
	local f = W.box(parent, name, pos, size, T.woodBottom, { anchor = o.anchor, corner = o.corner or 999, z = o.z or 3, tr = o.tr or 0.18, button = o.button })
	W.stroke(f, T.ink, o.outline or 2.5, 0.15)
	return f
end

-- see-through dark glass (v11): the base of every HUD element, like Roblox's own top bar and touch buttons
function W.glass(parent, name, pos, size, o)
	o = o or {}
	local f = W.box(parent, name, pos, size, T.glass, { anchor = o.anchor, corner = o.corner or 10, z = o.z or 3, tr = o.tr or T.glassTr, button = o.button, clip = o.clip })
	if o.rim ~= false then
		W.stroke(f, E.Color3.new(1, 1, 1), o.rim or 1, o.rimTr or 0.82)
	end
	return f
end

-- currency counter (v11): small glass pill, icon in its left end, the number
function W.counter(parent, name, pos, width, key, text, color, z)
	z = z or 3
	local h = 36
	local root = W.glass(parent, name, pos, UDim2.new(0, width, 0, h), { corner = h / 2, z = z })
	W.image(root, "Icon", key, UDim2.new(0, 4, 0.5, 0), UDim2.new(0, 30, 0, 30), { anchor = V2(0, 0.5), z = z + 1 })
	local label = W.text(root, "Value", UDim2.new(0, 40, 0, 0), UDim2.new(1, -50, 1, 0), text, { font = T.num, size = 22, color = color, z = z + 2, stroke = false })
	return root, label
end

-- a vital (v11): icon and a slim bar on glass, no number (the bar is the number)
function W.vital(parent, name, pos, width, color, key, z)
	z = z or 4
	local root = W.box(parent, name, pos, UDim2.new(0, width + 34, 0, 30), T.ink, { tr = 1, z = z })
	local track = W.glass(root, "Track", UDim2.new(0, 32, 0.5, 0), UDim2.new(0, width, 0, 14), { anchor = V2(0, 0.5), corner = 7, z = z, clip = true, tr = 0.35 })
	local fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), color, { corner = 7, z = z + 1 })
	W.gradient(fill, color:Lerp(E.Color3.new(1, 1, 1), 0.2), color, 90)
	W.image(root, "Icon", key, UDim2.new(0, 0, 0.5, 0), UDim2.new(0, 28, 0, 28), { anchor = V2(0, 0.5), z = z + 2 })
	return root, fill, track
end

-- currency pill (v10): dark see-through pill, the icon sticking out of its left end, a big number, optional +
function W.plaque(parent, name, pos, width, key, text, color, plus, z)
	z = z or 3
	local root = W.box(parent, name, pos, UDim2.new(0, width + 24, 0, 48), T.ink, { tr = 1, z = z })
	W.chip(root, "Plate", UDim2.new(0, 22, 0.5, 0), UDim2.new(0, width, 0, 38), { anchor = V2(0, 0.5), z = z })
	W.image(root, "Icon", key, UDim2.new(0, 0, 0.5, 0), UDim2.new(0, 48, 0, 48), { anchor = V2(0, 0.5), z = z + 3 })
	local label = W.text(root, "Value", UDim2.new(0, 54, 0, 0), UDim2.new(0, width - 40, 1, 0), text, { font = T.num, size = 26, color = color, z = z + 3 })
	local btn
	if plus then
		btn = W.button(root, "Plus", UDim2.new(0, width + 22, 0.5, 0), UDim2.new(0, 30, 0, 30), T.green, { anchor = V2(0.5, 0.5), corner = 15, z = z + 3, outline = 2.5 })
		W.text(btn, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "+", { font = T.num, size = 24, alignX = E.Enum.TextXAlignment.Center, z = z + 6 })
	end
	return root, label, btn
end

-- need bar: ink-outlined dark track, glossy fill with quarter ticks, value inside, icon over the left end
function W.bar(parent, name, pos, width, color, key, z)
	z = z or 4
	local root = W.box(parent, name, pos, UDim2.new(0, width + 30, 0, 44), T.ink, { tr = 1, z = z })
	local track = W.box(root, "Track", UDim2.new(0, 30, 0, 8), UDim2.new(0, width, 0, 28), T.track, { corner = 6, z = z, clip = true })
	W.stroke(track, T.ink, W.OUTLINE)
	local fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), color, { z = z + 1 })
	W.box(fill, "Shine", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 7), E.Color3.new(1, 1, 1), { tr = 0.78, z = z + 2 })
	W.box(fill, "Shade", UDim2.new(0, 0, 1, -6), UDim2.new(1, 0, 0, 6), T.ink, { tr = 0.72, z = z + 2 })
	W.box(fill, "Edge", UDim2.new(1, -3, 0, 0), UDim2.new(0, 3, 1, 0), T.ink, { z = z + 3 })
	for q = 1, 3 do
		W.box(track, "Tick", UDim2.new(q / 4, -1, 0, 0), UDim2.new(0, 2, 1, 0), T.ink, { tr = 0.45, z = z + 4 })
	end
	local num = W.text(track, "Value", UDim2.new(0, 0, 0, 0), UDim2.new(1, -8, 1, 0), "100", { font = T.num, size = 17, alignX = E.Enum.TextXAlignment.Right, strokeThick = 2.5, z = z + 5 })
	W.image(root, "Icon", key, UDim2.new(0, -6, 0, -3), UDim2.new(0, 52, 0, 52), { z = z + 6 })
	return root, fill, num
end

-- a vital bar (v10): icon, a rounded track with a glossy fill and the number inside it
function W.miniBar(parent, name, pos, width, color, key, z)
	z = z or 4
	local root = W.box(parent, name, pos, UDim2.new(0, width + 36, 0, 30), T.ink, { tr = 1, z = z })
	local track = W.box(root, "Track", UDim2.new(0, 34, 0.5, 0), UDim2.new(0, width, 0, 20), T.track, { anchor = V2(0, 0.5), corner = 10, z = z, clip = true, tr = 0.25 })
	W.stroke(track, T.ink, 2.5)
	local fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), color, { corner = 10, z = z + 1 })
	W.gradient(fill, color:Lerp(E.Color3.new(1, 1, 1), 0.25), color:Lerp(T.ink, 0.15), 90)
	W.box(fill, "Shine", UDim2.new(0, 6, 0, 3), UDim2.new(1, -12, 0, 4), E.Color3.new(1, 1, 1), { tr = 0.6, corner = 2, z = z + 2 })
	local num = W.text(track, "Value", UDim2.new(0, 0, 0, 0), UDim2.new(1, -8, 1, 0), "100", { font = T.num, size = 15, alignX = E.Enum.TextXAlignment.Right, strokeThick = 2, z = z + 5 })
	W.image(root, "Icon", key, UDim2.new(0, 0, 0.5, 0), UDim2.new(0, 34, 0, 34), { anchor = V2(0, 0.5), z = z + 6 })
	return root, fill, num
end

-- red close square with brass trim
function W.close(parent, name, pos, d, z)
	z = z or 30
	local b = W.button(parent, name, pos, UDim2.new(0, d, 0, d), T.madder, { corner = math.floor(d / 2), z = z })
	W.image(b, "Icon", "close", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.62, 0, 0.62, 0), { anchor = V2(0.5, 0.5), z = z + 3 })
	return b
end

-- folder tab: the open one joins the content area
function W.tab(parent, name, pos, text, on, z)
	z = z or 23
	local b = W.box(parent, name, pos, UDim2.new(0, 160, 0, 52), T.tabOff, { corner = 8, z = z, button = true })
	W.stroke(b, T.ink, W.OUTLINE)
	local trim = W.trim(b, 3, 6, z + 1, T.brassLight)
	trim.Name = "OnTrim"
	W.text(b, "Label", UDim2.new(0, 12, 0, 0), UDim2.new(1, -12, 1, 0), text, { font = T.title, size = 27, z = z + 2 })
	W.setTab(b, on)
	return b
end

function W.setTab(b, on)
	b.BackgroundColor3 = on and T.content or T.tabOff
	b.Size = UDim2.new(0, on and 174 or 160, 0, 52)
	b.ZIndex = on and 26 or 23
	b.OnTrim.Visible = on
	b.Label.TextColor3 = on and T.cream or T.sub
end

function W.toggle(parent, name, pos, on, z)
	z = z or 26
	local b = W.box(parent, name, pos, UDim2.new(0, 78, 0, 32), T.teal, { anchor = V2(1, 0.5), corner = 16, z = z, button = true })
	W.stroke(b, T.ink, 3)
	W.text(b, "State", UDim2.new(0, 0, 0, 0), UDim2.new(0, 44, 1, 0), "ON", { font = T.num, size = 14, alignX = E.Enum.TextXAlignment.Center, strokeThick = 2, z = z + 2 })
	local knob = W.box(b, "Knob", UDim2.new(0, 0, 0.5, 0), UDim2.new(0, 22, 0, 22), T.saffronTop, { anchor = V2(0.5, 0.5), corner = 11, z = z + 3 })
	W.stroke(knob, T.ink, 2.5)
	W.setToggle(b, on)
	return b, knob
end

function W.setToggle(b, on)
	b.BackgroundColor3 = on and T.teal or T.track
	b.Knob.Position = UDim2.new(0, on and 61 or 17, 0.5, 0)
	b.Knob.BackgroundColor3 = on and T.saffronTop or T.muted
	b.State.Text = on and "ON" or "OFF"
	b.State.Position = UDim2.new(0, on and 6 or 30, 0, 0)
	b.State.TextColor3 = on and T.cream or T.muted
end

-- slider: root spans the track (drag maths uses root.AbsolutePosition/Size); diamond knob
function W.slider(parent, name, pos, width, value, z)
	z = z or 26
	local root = W.box(parent, name, pos, UDim2.new(0, width, 0, 32), T.ink, { anchor = V2(1, 0.5), tr = 1, z = z })
	local track = W.box(root, "Track", UDim2.new(0, 0, 0.5, 0), UDim2.new(1, 0, 0, 14), T.track, { anchor = V2(0, 0.5), corner = 7, z = z })
	W.stroke(track, T.ink, 3)
	local fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(value, 0, 1, 0), T.saffronBottom, { corner = 7, z = z + 1 })
	W.gradient(fill, T.saffronTop, T.saffronBottom, 90)
	W.image(root, "Knob", "knob", UDim2.new(value, 0, 0.5, 0), UDim2.new(0, 32, 0, 32), { anchor = V2(0.5, 0.5), z = z + 3 })
	W.setSlider(root, value)
	return root
end

function W.setSlider(root, value)
	value = math.clamp(value, 0, 1)
	root.Track.Fill.Size = UDim2.new(value, 0, 1, 0)
	root.Knob.Position = UDim2.new(value, 0, 0.5, 0)
end

-- segmented choice buttons, right-aligned
function W.choice(parent, name, pos, choices, value, z)
	z = z or 26
	local bw = 60
	local root = W.box(parent, name, pos, UDim2.new(0, #choices * (bw + 4) - 4, 0, 30), T.ink, { anchor = V2(1, 0.5), tr = 1, z = z })
	for i, c in choices do
		local b = W.box(root, c, UDim2.new(0, (i - 1) * (bw + 4), 0, 0), UDim2.new(0, bw, 1, 0), T.tabOff, { corner = 7, z = z, button = true })
		W.stroke(b, T.ink, 3)
		local trim = W.trim(b, 2, 5, z + 1, T.brassLight)
		trim.Name = "OnTrim"
		W.text(b, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), c, { font = T.label, size = 14, alignX = E.Enum.TextXAlignment.Center, strokeThick = 2, z = z + 2 })
	end
	W.setChoice(root, value)
	return root
end

function W.setChoice(root, value)
	for _, b in root:GetChildren() do
		if b:IsA("TextButton") then
			local on = b.Name == value
			b.BackgroundColor3 = on and T.madder or T.tabOff
			b.OnTrim.Visible = on
			b.Label.TextColor3 = on and T.cream or T.sub
		end
	end
end

return W
