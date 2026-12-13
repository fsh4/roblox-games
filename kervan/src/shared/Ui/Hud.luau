local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

local Hud = {}

Hud.BAR_W = 200
Hud.ROW_H = 44

-- opts.touch: phone layout; opts.journey: show thirst + hunger
function Hud.build(gui, opts)
	opts = opts or {}
	local refs = { bars = {} }

	-- left column: menu tiles, then currencies (Dead Rails layout)
	refs.gear = W.tile(gui, "SettingsButton", UDim2.new(0, 16, 0, 12), "Settings", T.teal, "gear", 4)
	local silver, silverText = W.currency(gui, "Silver", UDim2.new(0, 14, 0, 112), "silver", "100", T.silver, 3)
	local merit, meritText = W.currency(gui, "Merit", UDim2.new(0, 14, 0, 164), "merit", "0", T.brassLight, 3)
	refs.silver, refs.silverText, refs.merit, refs.meritText = silver, silverText, merit, meritText

	-- need bars: bottom-left on PC, bottom-centre on phones (the stick owns bottom-left)
	local rows = opts.journey and { "Health", "Stamina", "Water", "Food" } or { "Health", "Stamina" }
	local colors = { Health = T.health, Stamina = T.stamina, Water = T.water, Food = T.food }
	local icons = { Health = "health", Stamina = "stamina", Water = "water", Food = "food" }
	local w = Hud.BAR_W + 52
	local h = #rows * Hud.ROW_H
	local needs
	if opts.touch then
		local cols = #rows > 2 and 2 or 1
		local perCol = math.ceil(#rows / cols)
		needs = W.box(gui, "Needs", UDim2.new(0.5, 0, 1, -12), UDim2.new(0, cols * w + (cols - 1) * 16, 0, perCol * Hud.ROW_H), T.ink, { anchor = V2(0.5, 1), tr = 1, z = 2 })
		for i, name in rows do
			local col = (i - 1) // perCol
			local row = (i - 1) % perCol
			local root, fill = W.bar(needs, name, UDim2.new(0, col * (w + 16), 0, row * Hud.ROW_H), Hud.BAR_W, colors[name], icons[name], 3)
			refs.bars[name] = { root = root, fill = fill }
		end
	else
		needs = W.box(gui, "Needs", UDim2.new(0, 16, 1, -14), UDim2.new(0, w, 0, h), T.ink, { anchor = V2(0, 1), tr = 1, z = 2 })
		for i, name in rows do
			local root, fill = W.bar(needs, name, UDim2.new(0, 0, 0, (i - 1) * Hud.ROW_H), Hud.BAR_W, colors[name], icons[name], 3)
			refs.bars[name] = { root = root, fill = fill }
		end
	end
	refs.needs = needs

	if opts.touch then
		local s = opts.touchScale or 1
		refs.run = W.roundButton(gui, "RunButton", UDim2.new(1, -196 * s, 1, -84 * s), math.floor(78 * s), "RUN", 5)
	end

	-- hint plate: dark chunk with rivets
	local hintY = opts.touch and (-24 - h / (#rows > 2 and 2 or 1)) or -24
	local hint, face = W.chunk(gui, "Hint", UDim2.new(0.5, 0, 1, hintY), UDim2.new(0, 340, 0, 46), T.panel, { anchor = V2(0.5, 1), corner = 10, lip = 4, rivets = true, z = 3, studTr = 0.88 })
	refs.hintText = W.text(face, "Text", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), opts.touch and "Hold RUN to sprint" or "Hold SHIFT to sprint", { size = 20, alignX = E.Enum.TextXAlignment.Center, z = 10 })
	refs.hint = hint

	return refs
end

function Hud.setBar(ref, frac)
	ref.fill.Size = UDim2.new(math.clamp(frac, 0, 1), 0, 1, 0)
end

return Hud
