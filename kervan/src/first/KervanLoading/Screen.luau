-- Loading screen 2D layer: sand curtain, soft dark edges, the KERVAN title, a wooden plate with a brass progress
-- bar and status line, and a rotating road tip. Pure Instances so tools/ui/export.luau can render it offline.
-- Roblox globals in game; the Lune equivalents when tools/ui/export.luau builds it offline
local E = if script then { Instance = Instance, UDim = UDim, UDim2 = UDim2, Vector2 = Vector2, Color3 = Color3, ColorSequence = ColorSequence, NumberSequence = NumberSequence, Font = Font, Enum = Enum } else require("@lune/roblox")
local Instance, UDim, UDim2, Vector2, Color3 = E.Instance, E.UDim, E.UDim2, E.Vector2, E.Color3
local ColorSequence, NumberSequence, Font, Enum = E.ColorSequence, E.NumberSequence, E.Font, E.Enum

local Screen = {}

Screen.INK = Color3.fromRGB(26, 13, 5)
Screen.CREAM = Color3.fromRGB(255, 243, 214)
Screen.GOLD = Color3.fromRGB(246, 210, 122)
Screen.BRASS = Color3.fromRGB(201, 146, 61)
Screen.SAND_LIGHT = Color3.fromRGB(242, 216, 168)
Screen.SAND_DARK = Color3.fromRGB(200, 156, 104)

Screen.TIPS = {
	"Fill your water jug before the gate. The desert keeps no wells for strangers.",
	"Press Q to whistle - your camel comes running.",
	"A tired camel only walks. Let it rest in the shade.",
	"Yusuf sells rope, torches and more at the SUPPLIES stall.",
	"Step on a caravan carpet with friends to travel together.",
	"Torches keep the jackals away at night.",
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

-- full-screen pieces that sit outside the scaled layer (curtain covers everything until the scene stands)
function Screen.backdrop(gui)
	local curtain = new("Frame", { Name = "Curtain", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1 }, gui)
	new("UIGradient", { Color = ColorSequence.new(Screen.SAND_LIGHT, Screen.SAND_DARK), Rotation = 90 }, curtain)
	for _, top in { true, false } do
		local band = new("Frame", {
			Name = if top then "ShadeTop" else "ShadeBottom",
			BackgroundColor3 = Screen.INK,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0.32, 0),
			Position = if top then UDim2.fromScale(0, 0) else UDim2.fromScale(0, 0.68),
			ZIndex = 2,
		}, gui)
		new("UIGradient", {
			Transparency = NumberSequence.new(if top then 0.4 else 1, if top then 1 else 0.3),
			Rotation = 90,
		}, band)
	end
	return curtain
end

local function label(parent, name, text, font, size, color, pos, w, h)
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
		ZIndex = 5,
	}, parent)
	new("UIStroke", { Color = Screen.INK, Thickness = math.max(2, math.floor(size / 14)), LineJoinMode = Enum.LineJoinMode.Round }, l)
	return l
end

-- the scaled layer: title, plate with bar, tip
function Screen.build(layer, tipText)
	local r = {}
	r.title = label(layer, "Title", "KERVAN", TITLE, 104, Screen.GOLD, UDim2.new(0.5, 0, 0, 92), 700, 110)
	r.sub = label(layer, "Sub", "Desert Survival", TITLE, 34, Screen.CREAM, UDim2.new(0.5, 0, 0, 160), 500, 40)

	local plate = new("Frame", {
		Name = "Plate",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -66),
		Size = UDim2.fromOffset(540, 80),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 5,
	}, layer)
	new("UICorner", { CornerRadius = UDim.new(0, 14) }, plate)
	new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(67, 39, 26), Color3.fromRGB(42, 22, 11)), Rotation = 90 }, plate)
	new("UIStroke", { Color = Screen.INK, Thickness = 4 }, plate)
	local trim = new("Frame", { Name = "Trim", BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), ZIndex = 6 }, plate)
	new("UICorner", { CornerRadius = UDim.new(0, 11) }, trim)
	new("UIStroke", { Color = Screen.BRASS, Thickness = 2 }, trim)

	r.status = new("TextLabel", {
		Name = "Status",
		BackgroundTransparency = 1,
		Text = "Loading the bazaar...",
		FontFace = BODY,
		TextSize = 19,
		TextColor3 = Screen.CREAM,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(22, 9),
		Size = UDim2.new(1, -120, 0, 26),
		ZIndex = 7,
	}, plate)
	r.percent = new("TextLabel", {
		Name = "Percent",
		BackgroundTransparency = 1,
		Text = "0%",
		FontFace = HEAVY,
		TextSize = 20,
		TextColor3 = Screen.GOLD,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -22, 0, 9),
		Size = UDim2.fromOffset(80, 26),
		ZIndex = 7,
	}, plate)
	local track = new("Frame", {
		Name = "Track",
		BackgroundColor3 = Color3.fromRGB(27, 15, 7),
		Position = UDim2.fromOffset(20, 42),
		Size = UDim2.new(1, -40, 0, 22),
		ClipsDescendants = true,
		ZIndex = 7,
	}, plate)
	new("UICorner", { CornerRadius = UDim.new(0, 7) }, track)
	new("UIStroke", { Color = Screen.INK, Thickness = 3 }, track)
	r.fill = new("Frame", { Name = "Fill", BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(0.02, 1), ZIndex = 8 }, track)
	new("UICorner", { CornerRadius = UDim.new(0, 7) }, r.fill)
	new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(244, 203, 98), Color3.fromRGB(211, 143, 38)), Rotation = 90 }, r.fill)
	new("Frame", { Name = "Shine", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.75, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 6), ZIndex = 9 }, r.fill)

	r.tip = new("TextLabel", {
		Name = "Tip",
		BackgroundTransparency = 1,
		Text = tipText or Screen.TIPS[1],
		FontFace = BODY,
		TextSize = 18,
		TextColor3 = Screen.CREAM,
		TextWrapped = true,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(760, 44),
		ZIndex = 5,
	}, layer)
	new("UIStroke", { Color = Screen.INK, Thickness = 2 }, r.tip)
	return r
end

function Screen.setProgress(r, k, text)
	r.fill.Size = UDim2.fromScale(math.clamp(k, 0.02, 1), 1)
	r.percent.Text = string.format("%d%%", math.floor(math.clamp(k, 0, 1) * 100 + 0.5))
	if text then
		r.status.Text = text
	end
end

return Screen
