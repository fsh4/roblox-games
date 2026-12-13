local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

local Hud = {}

-- design units (the HUD root is scaled by Ui/Scale): 90 px tiles, 46 px plaques, 28 px bars
Hud.DEFAULT_HINT = 'Hold <font color="#F6D27A">SHIFT</font> to sprint'
Hud.TOUCH_HINT = 'Hold <font color="#F6D27A">RUN</font> to sprint'
Hud.RIDE_HINT = 'Hold <font color="#F6D27A">SHIFT</font> to gallop  ·  <font color="#F6D27A">T</font> trot  ·  <font color="#F6D27A">SPACE</font> get off'
Hud.TOUCH_RIDE_HINT = 'Hold <font color="#F6D27A">RUN</font> to gallop  ·  <font color="#F6D27A">JUMP</font> get off'
Hud.LOBBY_RIDE_HINT = '<font color="#F6D27A">T</font> trot  ·  <font color="#F6D27A">SPACE</font> get off'
Hud.TOUCH_LOBBY_RIDE_HINT = 'Tap <font color="#F6D27A">JUMP</font> to get off'

local ROWS = {
	{ "Health", T.health, "health" },
	{ "Stamina", T.stamina, "stamina" },
	{ "Water", T.water, "water" },
	{ "Food", T.food, "food" },
}

-- opts.touch: phone layout; opts.journey: journey HUD (health, stamina, water, food, RUN, CALL).
-- The lobby (Kervan Hani) shows only the menu tiles and currencies: nobody runs, starves or calls a camel there.
function Hud.build(gui, opts)
	opts = opts or {}
	local refs = { bars = {} }
	local touch = opts.touch

	-- left column: menu tiles, then currency plaques (mid-left on PC, under the top bar on phones)
	local function at(y)
		return touch and UDim2.new(0, 0, 0, y) or UDim2.new(0, 0, 0.5, y - 230)
	end
	refs.gear = W.tile(gui, "SettingsButton", at(10) + UDim2.new(0, 20, 0, 0), "Settings", T.indigo, "gear", 4)
	if opts.journey then
		refs.pack = W.tile(gui, "PackButton", at(10) + UDim2.new(0, 124, 0, 0), "Pack", T.madderDark, "pack", 4)
	else
		refs.shop = W.tile(gui, "ShopButton", at(10) + UDim2.new(0, 124, 0, 0), "Shop", T.madderDark, "pack", 4)
	end
	local silver, silverText = W.plaque(gui, "Silver", at(118) + UDim2.new(0, 14, 0, 0), 170, "silver", "100", T.cream, true, 3)
	local merit, meritText = W.plaque(gui, "Merit", at(178) + UDim2.new(0, 14, 0, 0), 170, "merit", "0", T.gold, false, 3)
	refs.silver, refs.silverText, refs.merit, refs.meritText = silver, silverText, merit, meritText

	-- vitals plate, bottom centre, journey only: 2x2 bars
	local n = opts.journey and 4 or 0
	local barW = touch and 150 or 216
	local colW = barW + 54
	local cols = 2
	local rowsN = math.ceil(n / cols)
	local plateW = cols * colW + 30
	local plateH = if n > 0 then rowsN * 48 + 24 else 0
	local plate = n > 0 and W.wood(gui, "Needs", UDim2.new(0.5, 0, 1, -18), UDim2.new(0, plateW, 0, plateH), { anchor = V2(0.5, 1), corner = 12, z = 2 })
	for i = 1, n do
		local r = ROWS[i]
		local col = (i - 1) % cols
		local row = (i - 1) // cols
		local root, fill, num = W.bar(plate, r[1], UDim2.new(0, 22 + col * colW, 0, 10 + row * 48), barW, r[2], r[3], 5)
		refs.bars[r[1]] = { root = root, fill = fill, num = num }
	end
	refs.needs = plate or nil

	if touch and opts.journey then
		local s = opts.touchScale or 1
		local d = math.floor(110 * s)
		local run = W.box(gui, "RunButton", UDim2.new(1, -350 * s, 1, -110 * s), UDim2.new(0, d, 0, d), T.madder, { anchor = V2(0.5, 0.5), corner = d, z = 6, button = true })
		W.stroke(run, T.ink, W.OUTLINE)
		W.trim(run, 3, d, 7, T.brassLight)
		W.text(run, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "RUN", { font = T.title, size = math.floor(d * 0.34), alignX = E.Enum.TextXAlignment.Center, z = 8 })
		refs.run = run
		-- CALL: whistle your camel (Q on keyboard)
		local c = math.floor(78 * s)
		local call = W.box(gui, "CallButton", UDim2.new(1, -350 * s, 1, -110 * s - d / 2 - c / 2 - 12 * s), UDim2.new(0, c, 0, c), T.indigo, { anchor = V2(0.5, 0.5), corner = c, z = 6, button = true })
		W.stroke(call, T.ink, W.OUTLINE)
		W.trim(call, 3, c, 6, T.brassLight)
		W.text(call, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "CALL", { font = T.title, size = math.floor(c * 0.3), alignX = E.Enum.TextXAlignment.Center, z = 8 })
		refs.call = call
	end

	-- hint: big outlined calligraphy above the vitals plate
	local hint = W.text(gui, "Hint", UDim2.new(0.5, 0, 1, -(18 + plateH + 12)), UDim2.new(0, 600, 0, 44), if opts.journey then (touch and Hud.TOUCH_HINT or Hud.DEFAULT_HINT) else "", { anchor = V2(0.5, 1), font = T.title, size = touch and 30 or 36, alignX = E.Enum.TextXAlignment.Center, rich = true, strokeThick = 3.5, z = 3 })
	refs.hint, refs.hintText = hint, hint

	return refs
end

-- 1234567 -> "1,234,567"
function Hud.formatNumber(v)
	local s = tostring(math.floor(v))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""):gsub("^%-,", "-"))
end

return Hud
