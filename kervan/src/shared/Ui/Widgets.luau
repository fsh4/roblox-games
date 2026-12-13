local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")

local UDim2 = E.UDim2
local V2 = E.Vector2.new
local W = {}

W.OUTLINE = 3
W.LIP = 6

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
	local f = new("Frame", {
		Name = name,
		Position = pos,
		Size = size,
		AnchorPoint = o.anchor or V2(0, 0),
		BackgroundColor3 = color,
		BackgroundTransparency = o.tr or 0,
		BorderSizePixel = 0,
		Rotation = o.rot or 0,
		ZIndex = o.z or 1,
		ClipsDescendants = o.clip or false,
	}, parent)
	if o.corner then
		W.corner(f, o.corner)
	end
	return f
end

-- faint stud texture tiled over a face (inset so it never pokes past rounded corners)
function W.studs(parent, inset, tile, transparency, z)
	return new("ImageLabel", {
		Name = "Studs",
		Position = UDim2.new(0, inset, 0, inset),
		Size = UDim2.new(1, -2 * inset, 1, -2 * inset),
		BackgroundTransparency = 1,
		Image = T.STUD_IMAGE,
		ScaleType = E.Enum.ScaleType.Tile,
		TileSize = UDim2.new(0, tile or 44, 0, tile or 44),
		ImageTransparency = transparency or 0.78,
		ZIndex = z or 1,
	}, parent)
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
		FontFace = o.font or T.body,
		TextSize = o.size or 20,
		TextColor3 = o.color or T.cream,
		TextXAlignment = o.alignX or E.Enum.TextXAlignment.Left,
		TextYAlignment = E.Enum.TextYAlignment.Center,
		ZIndex = o.z or 2,
	}, parent)
	if o.stroke ~= false then
		new("UIStroke", {
			Color = o.strokeColor or T.ink,
			Thickness = o.strokeThick or 2.5,
			ApplyStrokeMode = E.Enum.ApplyStrokeMode.Contextual,
			LineJoinMode = E.Enum.LineJoinMode.Round,
		}, l)
	end
	return l
end

-- chunky block: dark lip underneath, glossy face with studs, thick ink outline
-- returns container (size includes the lip) and the face frame
function W.chunk(parent, name, pos, size, color, o)
	o = o or {}
	local z = o.z or 2
	local r = o.corner or 10
	local lip = o.lip or W.LIP
	local w, h = size.X.Offset, size.Y.Offset
	local holder = new(o.button and "TextButton" or "Frame", {
		Name = name,
		Position = pos,
		Size = UDim2.new(0, w, 0, h + lip),
		AnchorPoint = o.anchor or V2(0, 0),
		BackgroundColor3 = color:Lerp(T.ink, 0.45),
		BorderSizePixel = 0,
		ZIndex = z,
	}, parent)
	if o.button then
		holder.Text = ""
		holder.AutoButtonColor = false
	end
	W.corner(holder, r)
	W.stroke(holder, T.ink, W.OUTLINE)
	local face = W.box(holder, "Face", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, h), E.Color3.new(1, 1, 1), { corner = r, z = z + 1 })
	W.gradient(face, color:Lerp(E.Color3.new(1, 1, 1), 0.28), color, 90)
	if o.studs ~= false then
		W.studs(face, math.max(4, r * 0.6), o.tile, o.studTr, z + 2)
	end
	local gloss = W.box(face, "Gloss", UDim2.new(0, 4, 0, 3), UDim2.new(1, -8, 0.42, 0), E.Color3.new(1, 1, 1), { tr = 0.8, corner = math.max(r - 3, 2), z = z + 3 })
	gloss.Name = "Gloss"
	if o.rivets then
		for _, c in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
			local rv = W.box(face, "Rivet", UDim2.new(c[1], c[1] == 0 and 9 or -9, c[2], c[2] == 0 and 9 or -9), UDim2.new(0, 8, 0, 8), T.silver, { anchor = V2(0.5, 0.5), corner = 4, z = z + 4 })
			W.stroke(rv, T.ink, 1.5)
		end
	end
	return holder, face
end

-- big dark wood panel with rivets (Dead Rails info panel)
function W.panel(parent, name, pos, size, o)
	o = o or {}
	local z = o.z or 1
	local p = W.box(parent, name, pos, size, E.Color3.new(1, 1, 1), { anchor = o.anchor, tr = o.tr, corner = 12, z = z })
	W.gradient(p, T.panelLight, T.panel, 90)
	W.stroke(p, T.ink, 4)
	W.studs(p, 10, 52, 0.9, z)
	local rim = W.box(p, "Rim", UDim2.new(0, 4, 0, 4), UDim2.new(1, -8, 1, -8), T.ink, { tr = 1, corner = 9, z = z })
	W.stroke(rim, T.brass, 2, 0.35)
	for _, c in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
		local rv = W.box(p, "Rivet", UDim2.new(c[1], c[1] == 0 and 14 or -14, c[2], c[2] == 0 and 14 or -14), UDim2.new(0, 10, 0, 10), T.silver, { anchor = V2(0.5, 0.5), corner = 5, z = z + 3 })
		W.stroke(rv, T.ink, 2)
	end
	return p
end

-- icons drawn from frames, outlined so they read on any background
function W.icon(parent, kind, pos, s, z)
	local root = W.box(parent, "Icon", pos, UDim2.new(0, s, 0, s), T.ink, { anchor = V2(0.5, 0.5), tr = 1, z = z })
	local c = UDim2.new(0.5, 0, 0.5, 0)
	local mid = V2(0.5, 0.5)
	local function part(name, p, sz, col, o)
		o = o or {}
		local f = W.box(root, name, p, sz, col, { anchor = mid, rot = o.rot, corner = o.corner, z = (o.z or z) })
		if o.outline ~= false then
			W.stroke(f, T.ink, o.thick or 2)
		end
		return f
	end
	if kind == "health" then
		part("A", c, UDim2.new(0, s * 0.36, 0, s * 0.9), T.health, { corner = 3 })
		part("B", c, UDim2.new(0, s * 0.9, 0, s * 0.36), T.health, { corner = 3 })
		part("C", c, UDim2.new(0, s * 0.3, 0, s * 0.3), T.health, { outline = false, z = z + 1 })
		part("Shine", UDim2.new(0.5, -s * 0.08, 0.5, -s * 0.08), UDim2.new(0, s * 0.12, 0, s * 0.12), T.cream, { outline = false, z = z + 2 })
	elseif kind == "water" then
		part("Top", UDim2.new(0.5, 0, 0.4, 0), UDim2.new(0, s * 0.52, 0, s * 0.52), T.water, { rot = 45, corner = 2 })
		part("Ball", UDim2.new(0.5, 0, 0.62, 0), UDim2.new(0, s * 0.72, 0, s * 0.72), T.water, { corner = s })
		part("Cover", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, s * 0.4, 0, s * 0.3), T.water, { outline = false, z = z + 1 })
		part("Shine", UDim2.new(0.38, 0, 0.64, 0), UDim2.new(0, s * 0.13, 0, s * 0.22), T.cream, { outline = false, corner = s, z = z + 2 })
	elseif kind == "food" then
		part("Loaf", UDim2.new(0.5, 0, 0.55, 0), UDim2.new(0, s * 0.94, 0, s * 0.64), T.food, { corner = s * 0.32 })
		for i = -1, 1 do
			part("Cut", UDim2.new(0.5, i * s * 0.24, 0.45, 0), UDim2.new(0, s * 0.09, 0, s * 0.3), T.brassDark, { rot = 20, outline = false, z = z + 1 })
		end
	elseif kind == "stamina" then
		for i = 0, 1 do
			part("Up", UDim2.new(0.32 + i * 0.34, 0, 0.36, 0), UDim2.new(0, s * 0.2, 0, s * 0.52), T.stamina, { rot = -40, corner = 2 })
			part("Dn", UDim2.new(0.32 + i * 0.34, 0, 0.64, 0), UDim2.new(0, s * 0.2, 0, s * 0.52), T.stamina, { rot = 40, corner = 2 })
		end
	elseif kind == "silver" then
		part("Coin", c, UDim2.new(0, s, 0, s), T.silver, { corner = s, thick = 2.5 })
		local ring = part("Ring", c, UDim2.new(0, s * 0.66, 0, s * 0.66), T.silver, { corner = s, outline = false, z = z + 1 })
		W.stroke(ring, E.Color3.fromRGB(130, 136, 142), 2.5)
		part("Hole", c, UDim2.new(0, s * 0.22, 0, s * 0.22), E.Color3.fromRGB(110, 116, 122), { rot = 45, outline = false, z = z + 2 })
		part("Shine", UDim2.new(0.3, 0, 0.3, 0), UDim2.new(0, s * 0.14, 0, s * 0.14), E.Color3.new(1, 1, 1), { corner = s, outline = false, z = z + 3 })
	elseif kind == "merit" then
		part("Gem", c, UDim2.new(0, s * 0.74, 0, s * 0.74), T.brass, { rot = 45, thick = 2.5 })
		part("In", c, UDim2.new(0, s * 0.42, 0, s * 0.42), T.madder, { rot = 45, outline = false, z = z + 1 })
		part("Dot", c, UDim2.new(0, s * 0.14, 0, s * 0.14), T.brassLight, { rot = 45, outline = false, z = z + 2 })
	elseif kind == "gear" then
		for i = 0, 3 do
			part("Tooth", c, UDim2.new(0, s * 0.26, 0, s), T.brassLight, { rot = i * 45, corner = 2 })
		end
		part("Body", c, UDim2.new(0, s * 0.72, 0, s * 0.72), T.brassLight, { corner = s, outline = false, z = z + 1 })
		part("Hub", c, UDim2.new(0, s * 0.3, 0, s * 0.3), T.wood, { corner = s, z = z + 2 })
	elseif kind == "close" then
		for _, r in { 45, -45 } do
			part("X", c, UDim2.new(0, s * 0.26, 0, s), T.cream, { rot = r, corner = 3 })
		end
		part("Mid", c, UDim2.new(0, s * 0.22, 0, s * 0.22), T.cream, { rot = 45, outline = false, z = z + 1 })
	elseif kind == "plus" then
		part("A", c, UDim2.new(0, s * 0.28, 0, s * 0.86), T.cream, { corner = 2 })
		part("B", c, UDim2.new(0, s * 0.86, 0, s * 0.28), T.cream, { corner = 2 })
		part("C", c, UDim2.new(0, s * 0.26, 0, s * 0.26), T.cream, { outline = false, z = z + 1 })
	end
	return root
end

-- thick need bar: icon tile + outlined track, fill has gloss and studs
function W.bar(parent, name, pos, width, color, iconKind, z)
	z = z or 2
	local root = W.box(parent, name, pos, UDim2.new(0, width + 52, 0, 40), T.ink, { tr = 1, z = z })
	local tile = W.chunk(root, "IconTile", UDim2.new(0, 0, 0, 0), UDim2.new(0, 38, 0, 34), T.panelLight, { corner = 8, lip = 4, z = z, studs = false })
	W.icon(tile, iconKind, UDim2.new(0.5, 0, 0, 17), 24, z + 5)
	local track = W.box(root, "Track", UDim2.new(0, 50, 0, 6), UDim2.new(0, width, 0, 26), T.track, { corner = 13, z = z, clip = true })
	W.stroke(track, T.ink, W.OUTLINE)
	local fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), E.Color3.new(1, 1, 1), { corner = 13, z = z + 1 })
	W.gradient(fill, color:Lerp(E.Color3.new(1, 1, 1), 0.3), color, 90)
	W.studs(fill, 2, 26, 0.75, z + 2)
	W.box(fill, "Gloss", UDim2.new(0, 4, 0, 2), UDim2.new(1, -8, 0.4, 0), E.Color3.new(1, 1, 1), { tr = 0.7, corner = 6, z = z + 3 })
	return root, fill
end

-- currency: icon, big outlined number, small chunky plus (Dead Rails bonds row)
function W.currency(parent, name, pos, iconKind, text, color, z)
	z = z or 2
	local root = W.box(parent, name, pos, UDim2.new(0, 210, 0, 56), T.ink, { tr = 1, z = z })
	W.icon(root, iconKind, UDim2.new(0, 26, 0.5, 0), 44, z + 1)
	local label = W.text(root, "Value", UDim2.new(0, 58, 0, 0), UDim2.new(0, 100, 1, 0), text, { font = T.title, size = 38, color = color, strokeThick = 3.5, z = z + 2 })
	return root, label
end

-- square menu button: chunky face, icon + label (Dead Rails Join / Perks tiles)
function W.tile(parent, name, pos, label, color, iconKind, z)
	z = z or 4
	local b, face = W.chunk(parent, name, pos, UDim2.new(0, 92, 0, 86), color, { button = true, corner = 12, z = z })
	if iconKind then
		W.icon(face, iconKind, UDim2.new(0.5, 0, 0, 34), 38, z + 5)
	end
	W.text(face, "Label", UDim2.new(0, 0, 1, -26), UDim2.new(1, 0, 0, 22), label, { font = T.title, size = 17, alignX = E.Enum.TextXAlignment.Center, strokeThick = 2.5, z = z + 6 })
	return b
end

-- wide chunky action button (PLAY / BUY)
function W.button(parent, name, pos, size, text, color, o)
	o = o or {}
	local z = o.z or 4
	local b, face = W.chunk(parent, name, pos, size, color, { button = true, anchor = o.anchor, corner = o.corner or 10, rivets = o.rivets, z = z })
	W.text(face, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), text, { font = T.title, size = o.size or math.floor(size.Y.Offset * 0.5), alignX = E.Enum.TextXAlignment.Center, strokeThick = o.strokeThick or 3, color = o.color or T.cream, z = z + 6 })
	return b, face
end

-- round chunky touch button
function W.roundButton(parent, name, pos, d, text, z)
	z = z or 5
	local b, face = W.chunk(parent, name, pos, UDim2.new(0, d, 0, d), T.orange, { button = true, anchor = V2(0.5, 0.5), corner = d, z = z, tile = 30 })
	W.text(face, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), text, { font = T.title, size = math.floor(d * 0.3), alignX = E.Enum.TextXAlignment.Center, strokeThick = 3, z = z + 6 })
	return b
end

-- red chunky close square
function W.seal(parent, name, pos, d, z)
	z = z or 10
	local b, face = W.chunk(parent, name, pos, UDim2.new(0, d, 0, d), T.red, { button = true, anchor = V2(0.5, 0.5), corner = 10, z = z, tile = 28 })
	W.icon(face, "close", UDim2.new(0.5, 0, 0.5, 0), d * 0.5, z + 5)
	return b
end

function W.toggle(parent, name, pos, on, z)
	z = z or 6
	local b = W.chunk(parent, name, pos, UDim2.new(0, 72, 0, 32), on and T.green or T.track, { button = true, anchor = V2(1, 0.5), corner = 16, lip = 4, z = z, tile = 22 })
	local knob = W.box(b, "Knob", UDim2.new(on and 1 or 0, on and -32 or 4, 0, 3), UDim2.new(0, 28, 0, 26), T.cream, { corner = 13, z = z + 6 })
	W.stroke(knob, T.ink, 2.5)
	W.box(knob, "Shine", UDim2.new(0, 5, 0, 3), UDim2.new(1, -10, 0.35, 0), E.Color3.new(1, 1, 1), { tr = 0.3, corner = 6, z = z + 7 })
	return b, knob
end

-- recolour a chunk built by W.chunk
function W.recolor(b, c)
	b.BackgroundColor3 = c:Lerp(T.ink, 0.45)
	local g = b.Face:FindFirstChildOfClass("UIGradient")
	if g then
		g.Color = E.ColorSequence.new(c:Lerp(E.Color3.new(1, 1, 1), 0.28), c)
	end
end

function W.setToggle(b, on)
	W.recolor(b, on and T.green or T.track)
	b.Knob.Position = UDim2.new(on and 1 or 0, on and -32 or 4, 0, 3)
end

function W.slider(parent, name, pos, width, value, z)
	z = z or 6
	local root = new("TextButton", {
		Name = name,
		Position = pos,
		Size = UDim2.new(0, width, 0, 34),
		AnchorPoint = V2(1, 0.5),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = z,
	}, parent)
	local track = W.box(root, "Track", UDim2.new(0, 0, 0.5, 0), UDim2.new(1, 0, 0, 16), T.track, { anchor = V2(0, 0.5), corner = 8, z = z, clip = true })
	W.stroke(track, T.ink, W.OUTLINE)
	local fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(value, 0, 1, 0), T.saffron, { corner = 8, z = z + 1 })
	W.gradient(fill, T.saffron:Lerp(E.Color3.new(1, 1, 1), 0.3), T.orange, 90)
	local knob = W.box(root, "Knob", UDim2.new(value, 0, 0.5, 0), UDim2.new(0, 28, 0, 28), T.cream, { anchor = V2(0.5, 0.5), corner = 14, z = z + 2 })
	W.stroke(knob, T.ink, 2.5)
	W.box(knob, "Shine", UDim2.new(0, 6, 0, 4), UDim2.new(1, -12, 0.35, 0), E.Color3.new(1, 1, 1), { tr = 0.3, corner = 6, z = z + 3 })
	return root
end

function W.setSlider(root, value)
	root.Track.Fill.Size = UDim2.new(value, 0, 1, 0)
	root.Knob.Position = UDim2.new(value, 0, 0.5, 0)
end

function W.choice(parent, name, pos, choices, value, z)
	z = z or 6
	local each = 92
	local root = W.box(parent, name, pos, UDim2.new(0, each * #choices + 8, 0, 40), T.track, { anchor = V2(1, 0.5), corner = 12, z = z })
	W.stroke(root, T.ink, W.OUTLINE)
	for i, c in choices do
		local on = c == value
		local b = W.chunk(root, c, UDim2.new(0, 4 + (i - 1) * each, 0, 3), UDim2.new(0, each - 4, 0, 28), on and T.orange or T.panelLight, { button = true, corner = 9, lip = 3, z = z + 1, tile = 20 })
		b:SetAttribute("Choice", c)
		W.text(b.Face, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), c, { size = 16, alignX = E.Enum.TextXAlignment.Center, strokeThick = 2, z = z + 8 })
	end
	return root
end

function W.setChoice(root, value)
	for _, b in root:GetChildren() do
		if b:IsA("TextButton") then
			W.recolor(b, b.Name == value and T.orange or T.panelLight)
		end
	end
end

return W
