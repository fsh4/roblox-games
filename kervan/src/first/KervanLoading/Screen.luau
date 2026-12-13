-- Loading screen 2D layer, drawn like a flat poster: warm sky, sun, two rows of dunes drifting by (parallax)
-- and the sand ground. In the middle sits a small window (ViewportFrame) where your avatar leads a camel
-- (Stage); its feet stand on the ground line. Above: the KERVAN title; below: a wooden plate with a brass
-- progress bar, a status line and a road tip. Pure Instances so tools/ui/export.luau can render it offline.
local E = if script
	then { Instance = Instance, UDim = UDim, UDim2 = UDim2, Vector2 = Vector2, Vector3 = Vector3, Color3 = Color3, ColorSequence = ColorSequence, NumberSequence = NumberSequence, Font = Font, Enum = Enum }
	else require("@lune/roblox")
local Instance, UDim, UDim2, Vector2, Vector3, Color3 = E.Instance, E.UDim, E.UDim2, E.Vector2, E.Vector3, E.Color3
local ColorSequence, NumberSequence, Font, Enum = E.ColorSequence, E.NumberSequence, E.Font, E.Enum

local Screen = {}

Screen.INK = Color3.fromRGB(26, 13, 5)
Screen.CREAM = Color3.fromRGB(255, 243, 214)
Screen.GOLD = Color3.fromRGB(246, 210, 122)
Screen.BRASS = Color3.fromRGB(201, 146, 61)
Screen.SAND = Color3.fromRGB(233, 196, 140)
Screen.CURTAIN = Color3.fromRGB(236, 204, 152)

-- the little window and the 3D camera looking into it (Stage uses the same numbers)
Screen.VIEW = { w = 520, h = 250, eye = { 1.8, 5.2, 34 }, target = { 1.8, 4.2, 0 }, fov = 26 }
Screen.VIEW_Y = 4 -- window centre, offset from the screen middle (design units)

Screen.TIPS = {
	"Fill your water jug before the gate. The desert keeps no wells for strangers.",
	"Press Q to whistle - your camel comes running.",
	"A tired camel only walks. Let it rest in the shade.",
	"Yusuf sells rope, torches and more at the SUPPLIES stall.",
	"Step on a caravan carpet with friends to travel together.",
	"Torches keep the jackals away at night.",
	"Ride at a trot to save time, walk to save your camel.",
}

local TITLE = Font.new("rbxasset://fonts/families/Fondamento.json")
local BODY = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
local HEAVY = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Heavy)

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end

-- where the ground (y = 0, z = 0) meets the window, as a fraction of its height from the top
function Screen.feetV()
	local v = Screen.VIEW
	local e, t = v.eye, v.target
	local f = { t[1] - e[1], t[2] - e[2], t[3] - e[3] }
	local fl = math.sqrt(f[1] ^ 2 + f[2] ^ 2 + f[3] ^ 2)
	f = { f[1] / fl, f[2] / fl, f[3] / fl }
	-- right = f x up(0,1,0); camUp = right x f
	local r = { -f[3], 0, f[1] }
	local rl = math.sqrt(r[1] ^ 2 + r[3] ^ 2)
	r = { r[1] / rl, 0, r[3] / rl }
	local u = { r[2] * f[3] - r[3] * f[2], r[3] * f[1] - r[1] * f[3], r[1] * f[2] - r[2] * f[1] }
	local p = { -e[1], -e[2], -e[3] }
	local depth = p[1] * f[1] + p[2] * f[2] + p[3] * f[3]
	local y = p[1] * u[1] + p[2] * u[2] + p[3] * u[3]
	return 0.5 - (y / depth) / (2 * math.tan(math.rad(v.fov) / 2))
end

local function circle(parent, name, color, d, x, y, z, tr)
	local c = new("Frame", {
		Name = name,
		BackgroundColor3 = color,
		BackgroundTransparency = tr or 0,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(d, d),
		Position = UDim2.new(0, x, 0.5, y),
		ZIndex = z,
	}, parent)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, c)
	return c
end

local function label(parent, name, text, font, size, color, pos, w, h, z)
	local l = new("TextLabel", {
		Name = name,
		BackgroundTransparency = 1,
		Text = text,
		FontFace = font,
		TextSize = size,
		TextColor3 = color,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = pos,
		Size = UDim2.fromOffset(w, h),
		ZIndex = z or 20,
	}, parent)
	new("UIStroke", { Color = Screen.INK, Thickness = math.max(2, math.floor(size / 14)), LineJoinMode = Enum.LineJoinMode.Round }, l)
	return l
end

-- a sand-coloured cover for the hand-over to the game (sits above everything, starts clear)
function Screen.curtain(gui)
	return new("Frame", { Name = "Curtain", BackgroundColor3 = Screen.CURTAIN, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 50 }, gui)
end

-- full-screen sky (outside the scaled layer so it always fills the screen)
function Screen.sky(gui)
	local sky = new("Frame", { Name = "Sky", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1 }, gui)
	new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(240, 176, 112), Color3.fromRGB(252, 230, 184)), Rotation = 90 }, sky)
	return sky
end

-- the scaled layer: sun, dunes, ground, the window, title, plate, tip
function Screen.build(layer, tipText, width)
	local r = { rows = {} }
	width = width or 1280
	local V = Screen.VIEW
	local winTop = Screen.VIEW_Y - V.h / 2
	local feet = winTop + math.floor(V.h * Screen.feetV() + 0.5)
	r.feet = feet

	-- sun with a soft halo, up and to the right
	local sun = new("Frame", { Name = "Sun", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.72, 0, 0.5, -150), Size = UDim2.fromOffset(150, 150), ZIndex = 2 }, layer)
	circle(sun, "Halo", Color3.fromRGB(255, 240, 196), 230, 75, -115 - 40, 2, 0.6).Position = UDim2.new(0.5, 0, 0.5, -115)
	circle(sun, "Disc", Color3.fromRGB(255, 244, 206), 150, 75, -75, 3).Position = UDim2.new(0.5, 0, 0.5, -75)
	r.sun = sun

	-- two rows of dune humps (circles) drifting left at different speeds; each row wraps around
	local rows = {
		{ col = Color3.fromRGB(222, 166, 108), top = feet - 112, sizes = { 520, 360, 640, 420, 560, 380 }, speed = 7, z = 3 },
		{ col = Color3.fromRGB(230, 182, 124), top = feet - 58, sizes = { 300, 420, 260, 360, 320, 460, 280 }, speed = 16, z = 4 },
	}
	for ri, row in rows do
		local frame = new("Frame", { Name = "Dunes" .. ri, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = row.z }, layer)
		local humps, x = {}, 0
		local span = 0
		for _, d in row.sizes do
			span += d * 0.62
		end
		local copies = math.max(2, math.ceil((width + 800) / span) + 1)
		for c = 0, copies - 1 do
			for i, d in row.sizes do
				local h = circle(frame, "Hump", row.col, d, 0, row.top + (i % 2) * 14, row.z)
				table.insert(humps, { f = h, x = x, y = row.top + (i % 2) * 14 })
				x += d * 0.62
			end
			if c == 0 then
				span = x
			end
		end
		table.insert(r.rows, { humps = humps, speed = row.speed, wrap = x, off = 0 })
	end

	-- the ground: flat sand from the feet line down, a light rim on top, a few pebbles
	local ground = new("Frame", { Name = "Ground", BackgroundColor3 = Screen.SAND, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0.5, feet - 6), Size = UDim2.new(1, 0, 0.5, 2000), ZIndex = 5 }, layer)
	new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(240, 208, 156), Color3.fromRGB(222, 180, 122)), Rotation = 90 }, ground)
	new("Frame", { Name = "Rim", BackgroundColor3 = Color3.fromRGB(246, 222, 176), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 5), ZIndex = 5 }, ground)
	r.ground = ground
	-- wind ripples on the sand, sliding at the walkers' pace
	local ripples = new("Frame", { Name = "Ripples", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6 }, layer)
	local rip = { humps = {}, speed = 118, wrap = 2600, off = 0 }
	for i = 0, 25 do
		local y = feet + 14 + (i * 37) % 120
		local w = 40 + (i * 53) % 70
		local f = new("Frame", {
			Name = "Ripple",
			BackgroundColor3 = Color3.fromRGB(214, 170, 112),
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(w, 4),
			ZIndex = 6,
		}, ripples)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, f)
		table.insert(rip.humps, { f = f, x = i * 100 + (i * 29) % 60, y = y })
	end
	table.insert(r.rows, rip)

	-- the window: no frame, no background - the camel and traveller stand right on the poster
	r.viewport = new("ViewportFrame", {
		Name = "Window",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, Screen.VIEW_Y),
		Size = UDim2.fromOffset(V.w, V.h),
		Ambient = Color3.fromRGB(176, 150, 124),
		LightColor = Color3.fromRGB(255, 236, 200),
		LightDirection = Vector3.new(-0.5, -1, -0.6),
		ZIndex = 8,
	}, layer)
	-- a soft shadow under them on the sand
	local sh = new("Frame", {
		Name = "Shadow",
		BackgroundColor3 = Color3.fromRGB(150, 104, 62),
		BackgroundTransparency = 0.72,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, -6, 0.5, feet + 4),
		Size = UDim2.fromOffset(300, 16),
		ZIndex = 6,
	}, layer)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, sh)

	-- title
	r.title = label(layer, "Title", "KERVAN", TITLE, 96, Screen.GOLD, UDim2.new(0.5, 0, 0.5, -262), 700, 100)
	r.sub = label(layer, "Sub", "Desert Survival", TITLE, 30, Screen.CREAM, UDim2.new(0.5, 0, 0.5, -200), 500, 36)

	-- plate with the bar
	local plate = new("Frame", {
		Name = "Plate",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, feet + 52),
		Size = UDim2.fromOffset(500, 76),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 20,
	}, layer)
	new("UICorner", { CornerRadius = UDim.new(0, 14) }, plate)
	new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(67, 39, 26), Color3.fromRGB(42, 22, 11)), Rotation = 90 }, plate)
	new("UIStroke", { Color = Screen.INK, Thickness = 4 }, plate)
	local trim = new("Frame", { Name = "Trim", BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), ZIndex = 21 }, plate)
	new("UICorner", { CornerRadius = UDim.new(0, 11) }, trim)
	new("UIStroke", { Color = Screen.BRASS, Thickness = 2 }, trim)
	r.status = new("TextLabel", {
		Name = "Status",
		BackgroundTransparency = 1,
		Text = "Loading the bazaar...",
		FontFace = BODY,
		TextSize = 18,
		TextColor3 = Screen.CREAM,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(22, 8),
		Size = UDim2.new(1, -120, 0, 26),
		ZIndex = 22,
	}, plate)
	r.percent = new("TextLabel", {
		Name = "Percent",
		BackgroundTransparency = 1,
		Text = "0%",
		FontFace = HEAVY,
		TextSize = 19,
		TextColor3 = Screen.GOLD,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -22, 0, 8),
		Size = UDim2.fromOffset(80, 26),
		ZIndex = 22,
	}, plate)
	local track = new("Frame", {
		Name = "Track",
		BackgroundColor3 = Color3.fromRGB(27, 15, 7),
		Position = UDim2.fromOffset(20, 40),
		Size = UDim2.new(1, -40, 0, 20),
		ClipsDescendants = true,
		ZIndex = 22,
	}, plate)
	new("UICorner", { CornerRadius = UDim.new(0, 7) }, track)
	new("UIStroke", { Color = Screen.INK, Thickness = 3 }, track)
	r.fill = new("Frame", { Name = "Fill", BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(0.02, 1), ZIndex = 23 }, track)
	new("UICorner", { CornerRadius = UDim.new(0, 7) }, r.fill)
	new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(244, 203, 98), Color3.fromRGB(211, 143, 38)), Rotation = 90 }, r.fill)
	new("Frame", { Name = "Shine", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.75, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 6), ZIndex = 24 }, r.fill)
	-- a little camel-shaped marker riding the end of the bar
	r.marker = new("Frame", { Name = "Marker", BackgroundColor3 = Screen.GOLD, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.02, 0.5), Size = UDim2.fromOffset(12, 12), Rotation = 45, ZIndex = 25 }, track)
	new("UIStroke", { Color = Screen.INK, Thickness = 2 }, r.marker)

	r.tip = new("TextLabel", {
		Name = "Tip",
		BackgroundTransparency = 1,
		Text = tipText or Screen.TIPS[1],
		FontFace = BODY,
		TextSize = 17,
		TextColor3 = Color3.fromRGB(92, 52, 26),
		TextWrapped = true,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, feet + 138),
		Size = UDim2.fromOffset(700, 44),
		ZIndex = 20,
	}, layer)
	r.layout = function(w)
		Screen.place(r, w)
	end
	Screen.place(r, width)
	return r
end

-- lay the dune humps out for this layer width and scroll offset
function Screen.place(r, width)
	r.width = width
	for _, row in r.rows do
		for _, h in row.humps do
			local x = (h.x - row.off) % row.wrap - 400
			h.f.Position = UDim2.new(0, x, 0.5, h.y)
		end
	end
end

function Screen.step(r, dt)
	for _, row in r.rows do
		row.off += row.speed * dt
	end
	Screen.place(r, r.width)
end

function Screen.setProgress(r, k, text)
	k = math.clamp(k, 0.02, 1)
	r.fill.Size = UDim2.fromScale(k, 1)
	r.marker.Position = UDim2.fromScale(k, 0.5)
	r.percent.Text = string.format("%d%%", math.floor(k * 100 + 0.5))
	if text then
		r.status.Text = text
	end
end

return Screen
