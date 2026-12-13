local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

local Hud = {}

Hud.BAR_W = 190
Hud.ROW_H = 30

-- opts.touch: phone layout; opts.journey: show thirst + hunger
function Hud.build(gui, opts)
	opts = opts or {}
	local refs = { bars = {} }

	local rows = opts.journey and { "Health", "Stamina", "Water", "Food" } or { "Health", "Stamina" }
	local colors = { Health = T.health, Stamina = T.stamina, Water = T.water, Food = T.food }
	local icons = { Health = "health", Stamina = "stamina", Water = "water", Food = "food" }
	local h = #rows * Hud.ROW_H + 22
	local needsPos = opts.touch and UDim2.new(0, 16, 0, 12) or UDim2.new(0, 16, 1, -16)
	local needs = W.panel(gui, "Needs", needsPos, UDim2.new(0, Hud.BAR_W + 66, 0, h), { anchor = opts.touch and V2(0, 0) or V2(0, 1), tr = 0.08 })
	for i, name in rows do
		local root, fill = W.bar(needs, name, UDim2.new(0, 14, 0, 11 + (i - 1) * Hud.ROW_H), Hud.BAR_W, colors[name], icons[name], 3)
		refs.bars[name] = { root = root, fill = fill }
	end
	refs.needs = needs

	local silver, silverText = W.pill(gui, "Silver", UDim2.new(1, -76, 0, 14), "silver", "100", 3)
	local merit, meritText = W.pill(gui, "Merit", UDim2.new(1, -210, 0, 14), "merit", "0", 3)
	refs.silver, refs.silverText, refs.merit, refs.meritText = silver, silverText, merit, meritText

	local gear = W.new("TextButton", {
		Name = "SettingsButton",
		Position = UDim2.new(1, -36, 0, 34),
		Size = UDim2.new(0, 44, 0, 44),
		AnchorPoint = V2(0.5, 0.5),
		BackgroundColor3 = T.woodDark,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 3,
	}, gui)
	W.corner(gear, 22)
	W.gradient(gear, T.wood, T.woodDark, 90)
	W.stroke(gear, T.brass, 2.5)
	W.icon(gear, "gear", UDim2.new(0.5, 0, 0.5, 0), 24, 4)
	refs.gear = gear

	if opts.touch then
		local s = opts.touchScale or 1
		refs.run = W.roundButton(gui, "RunButton", UDim2.new(1, -190 * s, 1, -86 * s), math.floor(76 * s), "RUN", 5)
	end

	local hint = W.box(gui, "Hint", UDim2.new(0.5, 0, 1, opts.touch and -26 or -24), UDim2.new(0, 300, 0, 34), T.woodDark, { anchor = V2(0.5, 1), tr = 0.15, corner = 17, z = 3 })
	W.stroke(hint, T.brass, 1.5, 0.3)
	refs.hintText = W.text(hint, "Text", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), opts.touch and "Hold RUN to sprint" or "Hold SHIFT to sprint", { size = 18, alignX = E.Enum.TextXAlignment.Center, z = 4 })
	refs.hint = hint

	return refs
end

function Hud.setBar(ref, frac)
	ref.fill.Size = UDim2.new(math.clamp(frac, 0, 1), 0, 1, 0)
end

return Hud
