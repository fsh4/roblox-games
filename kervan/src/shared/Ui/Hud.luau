local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")
local Hotbar = require(if script then script.Parent.Hotbar else "./Hotbar")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

local Hud = {}

-- design units (the HUD root is scaled by Ui/Scale): 90 px tiles, 46 px plaques, 28 px bars
Hud.MOUNT_HINT = 'Walk to <font color="#F6D27A">YOUR CAMEL</font> and press <font color="#F6D27A">E</font> to ride'
Hud.TOUCH_MOUNT_HINT = 'Walk to <font color="#F6D27A">YOUR CAMEL</font> and tap <font color="#F6D27A">RIDE</font>'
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

	-- hotbar (journey): hand, pockets, bags, right above the vitals
	local hintBottom = 18 + plateH + 12
	if opts.journey then
		refs.hotbar = Hotbar.build(gui, touch, 18 + plateH + 14)
		hintBottom += refs.hotbar.height + 30
	end

	-- hint: big outlined calligraphy above the vitals plate (and the hotbar)
	local hint = W.text(gui, "Hint", UDim2.new(0.5, 0, 1, -hintBottom), UDim2.new(0, 820, 0, 44), if opts.journey then (touch and Hud.TOUCH_HINT or Hud.DEFAULT_HINT) else "", { anchor = V2(0.5, 1), font = T.title, size = touch and 30 or 36, alignX = E.Enum.TextXAlignment.Center, rich = true, strokeThick = 3.5, z = 3 })
	refs.hint, refs.hintText = hint, hint

	return refs
end

-- D3/D4 journey panel, top right: region, km counter, progress, the next place on the road
function Hud.journeyPanel(gui, touch)
	local r = {}
	local w, h = 320, 128
	local panel = W.wood(gui, "Journey", UDim2.new(1, -18, 0, 14), UDim2.new(0, w, 0, h), { anchor = V2(1, 0), corner = 12, z = 2 })
	r.panel = panel
	r.region = W.text(panel, "Region", UDim2.new(0, 18, 0, 8), UDim2.new(1, -36, 0, 26), "OASIS SHORE", { font = T.title, size = 24, color = T.gold, z = 4 })
	r.km = W.text(panel, "Km", UDim2.new(0, 18, 0, 34), UDim2.new(1, -36, 0, 40), "0.0 km", { font = T.num, size = 34, z = 4, rich = true })
	local track = W.box(panel, "Track", UDim2.new(0, 18, 0, 80), UDim2.new(1, -36, 0, 10), T.track, { corner = 5, z = 4 })
	W.stroke(track, T.ink, 2)
	r.fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 1, 0), T.saffronTop, { corner = 5, z = 5 })
	r.status = W.text(panel, "Status", UDim2.new(0, 18, 0, 96), UDim2.new(1, -36, 0, 24), "", { font = T.body, size = 18, color = T.sub, z = 4 })
	-- D8: at the caravanserai, everyone can go back to the Han
	local home = W.box(gui, "ReturnHome", UDim2.new(0.5, 0, 1, -170), UDim2.new(0, 360, 0, 64), T.green, { anchor = V2(0.5, 1), corner = 14, z = 6, button = true })
	W.gradient(home, T.green, T.green:Lerp(T.ink, 0.25), 90)
	W.stroke(home, T.ink, W.OUTLINE)
	W.trim(home, 3, 11, 7, T.brassLight)
	W.text(home, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "RETURN TO THE HAN", { font = T.title, size = 28, alignX = E.Enum.TextXAlignment.Center, z = 8 })
	home.Visible = false
	r.home = home
	return r
end

-- status line: the next landmark on the road, or the arrival
function Hud.caravanStatus(state, nextPlace, nextKm)
	if state == "Arrived" then
		return "Arrived at the caravanserai"
	end
	if nextPlace and nextPlace ~= "" then
		return string.format("Next: %s · %.1f km", nextPlace, math.max(nextKm or 0, 0))
	end
	return "On the road"
end

-- 1234567 -> "1,234,567"
function Hud.formatNumber(v)
	local s = tostring(math.floor(v))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""):gsub("^%-,", "-"))
end

return Hud
