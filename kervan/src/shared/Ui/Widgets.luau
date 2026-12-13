local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")

local UDim2 = E.UDim2
local W = {}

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
		AnchorPoint = o.anchor or E.Vector2.new(0, 0),
		BackgroundColor3 = color,
		BackgroundTransparency = o.tr or 0,
		BorderSizePixel = 0,
		Rotation = o.rot or 0,
		ZIndex = o.z or 1,
	}, parent)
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
		AnchorPoint = o.anchor or E.Vector2.new(0, 0),
		BackgroundTransparency = 1,
		Text = text,
		FontFace = o.font or T.body,
		TextSize = o.size or 18,
		TextColor3 = o.color or T.cream,
		TextXAlignment = o.alignX or E.Enum.TextXAlignment.Left,
		TextYAlignment = E.Enum.TextYAlignment.Center,
		ZIndex = o.z or 2,
	}, parent)
	if o.stroke ~= false then
		new("UIStroke", {
			Color = T.ink,
			Thickness = o.strokeThick or 2,
			Transparency = 0.1,
			ApplyStrokeMode = E.Enum.ApplyStrokeMode.Contextual,
		}, l)
	end
	return l
end

-- row of small kilim diamonds across a band
function W.kilim(parent, y, width, h, z)
	local band = W.box(parent, "Kilim", UDim2.new(0, 0, 0, y), UDim2.new(0, width, 0, h), T.madderDark, { z = z })
	local n = math.max(1, math.floor(width / (h * 1.6)))
	local step = width / n
	for i = 0, n - 1 do
		local c = (i % 2 == 0) and T.saffron or T.teal
		local d = h * 0.62
		W.box(band, "D", UDim2.new(0, step * (i + 0.5), 0.5, 0), UDim2.new(0, d, 0, d), c, { anchor = E.Vector2.new(0.5, 0.5), rot = 45, z = (z or 1) + 1 })
		W.box(band, "P", UDim2.new(0, step * (i + 0.5), 0.5, 0), UDim2.new(0, d * 0.36, 0, d * 0.36), T.cream, { anchor = E.Vector2.new(0.5, 0.5), rot = 45, z = (z or 1) + 2 })
	end
	return band
end

-- saddlebag panel: wood body, brass rim, inner shadow line, optional kilim band on top
function W.panel(parent, name, pos, size, o)
	o = o or {}
	local z = o.z or 1
	local p = W.box(parent, name, pos, size, T.wood, { anchor = o.anchor, tr = o.tr, corner = 10, z = z })
	W.gradient(p, T.woodLight, T.woodDark, 90)
	W.stroke(p, T.brass, 3)
	local inner = W.box(p, "Inner", UDim2.new(0, 5, 0, 5), UDim2.new(1, -10, 1, -10), T.wood, { tr = 1, corner = 7, z = z })
	W.stroke(inner, T.ink, 1.5, 0.35)
	if o.kilimH then
		local w = size.X.Offset
		local band = W.kilim(p, o.kilimY or 10, w - 20, o.kilimH, z + 1)
		band.Position = UDim2.new(0, 10, 0, o.kilimY or 10)
	end
	for _, c in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
		W.box(p, "Rivet", UDim2.new(c[1], c[1] == 0 and 10 or -10, c[2], c[2] == 0 and 10 or -10), UDim2.new(0, 7, 0, 7), T.brassLight, { anchor = E.Vector2.new(0.5, 0.5), corner = 4, z = z + 3 })
	end
	return p
end

-- icons drawn from frames (no image assets)
function W.icon(parent, kind, pos, s, z)
	local root = W.box(parent, "Icon", pos, UDim2.new(0, s, 0, s), T.ink, { anchor = E.Vector2.new(0.5, 0.5), tr = 1, z = z })
	local c = UDim2.new(0.5, 0, 0.5, 0)
	local mid = E.Vector2.new(0.5, 0.5)
	if kind == "health" then
		W.box(root, "A", c, UDim2.new(0, s * 0.34, 0, s * 0.9), T.health, { anchor = mid, corner = 2, z = z })
		W.box(root, "B", c, UDim2.new(0, s * 0.9, 0, s * 0.34), T.health, { anchor = mid, corner = 2, z = z })
		W.box(root, "C", c, UDim2.new(0, s * 0.18, 0, s * 0.18), T.cream, { anchor = mid, z = z + 1 })
	elseif kind == "water" then
		W.box(root, "Top", UDim2.new(0.5, 0, 0.38, 0), UDim2.new(0, s * 0.5, 0, s * 0.5), T.water, { anchor = mid, rot = 45, corner = 1, z = z })
		W.box(root, "Ball", UDim2.new(0.5, 0, 0.62, 0), UDim2.new(0, s * 0.7, 0, s * 0.7), T.water, { anchor = mid, corner = s, z = z })
		W.box(root, "Shine", UDim2.new(0.38, 0, 0.62, 0), UDim2.new(0, s * 0.14, 0, s * 0.22), T.cream, { anchor = mid, corner = s, z = z + 1 })
	elseif kind == "food" then
		W.box(root, "Loaf", UDim2.new(0.5, 0, 0.56, 0), UDim2.new(0, s * 0.92, 0, s * 0.62), T.food, { anchor = mid, corner = s * 0.3, z = z })
		for i = -1, 1 do
			W.box(root, "Cut", UDim2.new(0.5, i * s * 0.24, 0.44, 0), UDim2.new(0, s * 0.08, 0, s * 0.3), T.brassDark, { anchor = mid, rot = 20, z = z + 1 })
		end
	elseif kind == "stamina" then
		for i = 0, 1 do
			W.box(root, "Up", UDim2.new(0.34 + i * 0.32, 0, 0.36, 0), UDim2.new(0, s * 0.16, 0, s * 0.5), T.stamina, { anchor = mid, rot = -40, z = z })
			W.box(root, "Dn", UDim2.new(0.34 + i * 0.32, 0, 0.64, 0), UDim2.new(0, s * 0.16, 0, s * 0.5), T.stamina, { anchor = mid, rot = 40, z = z })
		end
	elseif kind == "silver" then
		W.box(root, "Coin", c, UDim2.new(0, s, 0, s), T.silver, { anchor = mid, corner = s, z = z })
		local ring = W.box(root, "Ring", c, UDim2.new(0, s * 0.64, 0, s * 0.64), T.silver, { anchor = mid, corner = s, z = z + 1 })
		W.stroke(ring, E.Color3.fromRGB(140, 146, 152), 2)
		W.box(root, "Hole", c, UDim2.new(0, s * 0.2, 0, s * 0.2), E.Color3.fromRGB(120, 126, 132), { anchor = mid, rot = 45, z = z + 2 })
	elseif kind == "merit" then
		W.box(root, "Gem", c, UDim2.new(0, s * 0.72, 0, s * 0.72), T.brass, { anchor = mid, rot = 45, z = z })
		W.box(root, "In", c, UDim2.new(0, s * 0.4, 0, s * 0.4), T.madder, { anchor = mid, rot = 45, z = z + 1 })
		W.box(root, "Dot", c, UDim2.new(0, s * 0.14, 0, s * 0.14), T.brassLight, { anchor = mid, rot = 45, z = z + 2 })
	elseif kind == "gear" then
		for i = 0, 3 do
			W.box(root, "Tooth", c, UDim2.new(0, s * 0.24, 0, s), T.brassLight, { anchor = mid, rot = i * 45, corner = 2, z = z })
		end
		W.box(root, "Body", c, UDim2.new(0, s * 0.7, 0, s * 0.7), T.brassLight, { anchor = mid, corner = s, z = z + 1 })
		W.box(root, "Hub", c, UDim2.new(0, s * 0.3, 0, s * 0.3), T.wood, { anchor = mid, corner = s, z = z + 2 })
	end
	return root
end

-- thin need bar with icon; fill is a child frame sized by scale
function W.bar(parent, name, pos, width, color, iconKind, z)
	z = z or 2
	local root = W.box(parent, name, pos, UDim2.new(0, width + 38, 0, 26), T.ink, { tr = 1, z = z })
	W.icon(root, iconKind, UDim2.new(0, 13, 0.5, 0), 24, z + 1)
	local track = W.box(root, "Track", UDim2.new(0, 34, 0.5, 0), UDim2.new(0, width, 0, 14), T.track, { anchor = E.Vector2.new(0, 0.5), corner = 7, z = z })
	W.stroke(track, T.brassDark, 1.5)
	local fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), color, { corner = 7, z = z + 1 })
	W.gradient(fill, color:Lerp(T.cream, 0.35), color, 90)
	return root, fill
end

function W.pill(parent, name, pos, iconKind, text, z)
	z = z or 2
	local p = W.box(parent, name, pos, UDim2.new(0, 124, 0, 40), T.woodDark, { anchor = E.Vector2.new(1, 0), corner = 20, z = z })
	W.gradient(p, T.wood, T.woodDark, 90)
	W.stroke(p, T.brass, 2.5)
	W.icon(p, iconKind, UDim2.new(0, 22, 0.5, 0), 24, z + 1)
	local label = W.text(p, "Value", UDim2.new(0, 40, 0, 0), UDim2.new(1, -50, 1, 0), text, { size = 22, font = T.bodyHeavy, alignX = E.Enum.TextXAlignment.Right, z = z + 2 })
	return p, label
end

-- round brass-rimmed button (touch)
function W.roundButton(parent, name, pos, d, text, z)
	z = z or 5
	local b = new("TextButton", {
		Name = name,
		Position = pos,
		Size = UDim2.new(0, d, 0, d),
		AnchorPoint = E.Vector2.new(0.5, 0.5),
		BackgroundColor3 = T.madder,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = z,
	}, parent)
	W.corner(b, d)
	W.gradient(b, T.madder:Lerp(T.saffron, 0.25), T.madderDark, 90)
	W.stroke(b, T.brassLight, 3)
	local ring = W.box(b, "Ring", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(1, -12, 1, -12), T.ink, { anchor = E.Vector2.new(0.5, 0.5), tr = 1, corner = d, z = z })
	W.stroke(ring, T.brassDark, 1.5, 0.2)
	W.text(b, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), text, { size = math.floor(d * 0.3), font = T.title, alignX = E.Enum.TextXAlignment.Center, z = z + 1 })
	return b
end

-- wax seal close button
function W.seal(parent, name, pos, d, z)
	z = z or 10
	local b = new("TextButton", {
		Name = name,
		Position = pos,
		Size = UDim2.new(0, d, 0, d),
		AnchorPoint = E.Vector2.new(0.5, 0.5),
		BackgroundColor3 = T.madder,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = z,
	}, parent)
	W.corner(b, d)
	W.stroke(b, T.madderDark, 3)
	W.box(b, "Inner", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(1, -12, 1, -12), T.madderDark, { anchor = E.Vector2.new(0.5, 0.5), tr = 0.55, corner = d, z = z + 1 })
	for _, r in { 45, -45 } do
		W.box(b, "X", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, d * 0.12, 0, d * 0.5), T.cream, { anchor = E.Vector2.new(0.5, 0.5), rot = r, corner = 2, z = z + 2 })
	end
	return b
end

function W.toggle(parent, name, pos, on, z)
	z = z or 6
	local b = new("TextButton", {
		Name = name,
		Position = pos,
		Size = UDim2.new(0, 62, 0, 30),
		AnchorPoint = E.Vector2.new(1, 0.5),
		BackgroundColor3 = on and T.teal or T.track,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = z,
	}, parent)
	W.corner(b, 15)
	W.stroke(b, T.brass, 2)
	local knob = W.box(b, "Knob", UDim2.new(on and 1 or 0, on and -27 or 3, 0.5, 0), UDim2.new(0, 24, 0, 24), T.cream, { anchor = E.Vector2.new(0, 0.5), corner = 12, z = z + 1 })
	W.stroke(knob, T.brassDark, 1.5)
	return b, knob
end

function W.setToggle(b, on)
	b.BackgroundColor3 = on and T.teal or T.track
	b.Knob.Position = UDim2.new(on and 1 or 0, on and -27 or 3, 0.5, 0)
end

function W.slider(parent, name, pos, width, value, z)
	z = z or 6
	local root = new("TextButton", {
		Name = name,
		Position = pos,
		Size = UDim2.new(0, width, 0, 30),
		AnchorPoint = E.Vector2.new(1, 0.5),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = z,
	}, parent)
	local track = W.box(root, "Track", UDim2.new(0, 0, 0.5, 0), UDim2.new(1, 0, 0, 10), T.track, { anchor = E.Vector2.new(0, 0.5), corner = 5, z = z })
	W.stroke(track, T.brassDark, 1.5)
	W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(value, 0, 1, 0), T.saffron, { corner = 5, z = z + 1 })
	local knob = W.box(root, "Knob", UDim2.new(value, 0, 0.5, 0), UDim2.new(0, 22, 0, 22), T.cream, { anchor = E.Vector2.new(0.5, 0.5), corner = 11, z = z + 2 })
	W.stroke(knob, T.brass, 2)
	return root
end

function W.setSlider(root, value)
	root.Track.Fill.Size = UDim2.new(value, 0, 1, 0)
	root.Knob.Position = UDim2.new(value, 0, 0.5, 0)
end

function W.choice(parent, name, pos, choices, value, z)
	z = z or 6
	local each = 84
	local root = W.box(parent, name, pos, UDim2.new(0, each * #choices, 0, 30), T.track, { anchor = E.Vector2.new(1, 0.5), corner = 15, z = z })
	W.stroke(root, T.brass, 2)
	for i, c in choices do
		local b = new("TextButton", {
			Name = c,
			Position = UDim2.new(0, (i - 1) * each + 2, 0, 2),
			Size = UDim2.new(0, each - 4, 1, -4),
			BackgroundColor3 = T.teal,
			BackgroundTransparency = c == value and 0 or 1,
			BorderSizePixel = 0,
			Text = c,
			FontFace = T.body,
			TextSize = 16,
			TextColor3 = T.cream,
			AutoButtonColor = false,
			ZIndex = z + 1,
		}, root)
		W.corner(b, 13)
	end
	return root
end

function W.setChoice(root, value)
	for _, b in root:GetChildren() do
		if b:IsA("TextButton") then
			b.BackgroundTransparency = b.Name == value and 0 or 1
		end
	end
end

return W
