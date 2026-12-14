local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")
local Hotbar = require(if script then script.Parent.Hotbar else "./Hotbar")
local ActionButton = require(if script then script.Parent.ActionButton else "./ActionButton")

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

	-- vitals (v8): four slim bars stacked on a small plate at the side, out of the way of the hotbar.
	-- PC: bottom left. Phones: left, under the currencies (the thumbstick owns the bottom left).
	local n = opts.journey and 4 or 0
	local barW = 112
	local plateW, plateH = barW + 76, n * 26 + 14
	local plate = n > 0
		and W.wood(gui, "Needs", if touch then UDim2.new(0, 14, 0, 236) else UDim2.new(0, 16, 1, -16), UDim2.new(0, plateW, 0, plateH), { anchor = if touch then V2(0, 0) else V2(0, 1), corner = 10, z = 2 })
	for i = 1, n do
		local r = ROWS[i]
		local root, fill, num = W.miniBar(plate, r[1], UDim2.new(0, 10, 0, 7 + (i - 1) * 26), barW, r[2], r[3], 5)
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
		-- v9: the USE button (DRINK / EAT / HEAL) right above CALL, only while you hold something usable
		local u = math.floor(112 * s)
		local callY = -110 * s - d / 2 - c / 2 - 12 * s
		refs.use = ActionButton.build(gui, UDim2.new(1, -350 * s, 1, callY - c / 2 - 40 * s - u / 2), u, true)
	elseif opts.journey then
		refs.use = ActionButton.build(gui, UDim2.new(1, -120, 1, -150), 104, false)
	end

	-- hotbar (journey): the 4-slot bag and the CAMEL button, bottom centre
	local hintBottom = 18
	if opts.journey then
		refs.hotbar = Hotbar.build(gui, touch, 16)
		hintBottom += refs.hotbar.height + refs.hotbar.over + 14
	end

	-- hint: big outlined calligraphy above the vitals plate (and the hotbar)
	local hint = W.text(gui, "Hint", UDim2.new(0.5, 0, 1, -hintBottom), UDim2.new(0, 760, 0, 34), if opts.journey then (touch and Hud.TOUCH_HINT or Hud.DEFAULT_HINT) else "", { anchor = V2(0.5, 1), font = T.title, size = touch and 24 or 26, alignX = E.Enum.TextXAlignment.Center, rich = true, strokeThick = 3.5, z = 3 })
	refs.hint, refs.hintText = hint, hint

	return refs
end

-- D3/D4 journey route stops (drawn by Ui/TopBar at the very top of the screen)
Hud.STOPS = { { km = 0, name = "CAMP" }, { km = 5, name = "WELL" }, { km = 10, name = "MARKET" }, { km = 15, name = "MILL" }, { km = 20, name = "CITY" } }

-- D8: at the city, everyone can go back to the Han (the route bar itself is Ui/TopBar)
function Hud.homeButton(gui)
	local home = W.box(gui, "ReturnHome", UDim2.new(0.5, 0, 1, -170), UDim2.new(0, 360, 0, 64), T.green, { anchor = V2(0.5, 1), corner = 14, z = 6, button = true })
	W.gradient(home, T.green, T.green:Lerp(T.ink, 0.25), 90)
	W.stroke(home, T.ink, W.OUTLINE)
	W.trim(home, 3, 11, 7, T.brassLight)
	W.text(home, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "RETURN TO THE HAN", { font = T.title, size = 28, alignX = E.Enum.TextXAlignment.Center, z = 8 })
	home.Visible = false
	return home
end

-- move the route marker: fill, marker and pips (passed stops light up gold, the next one cream)
function Hud.routeProgress(r, km, total)
	total = math.max(total or r.total or 20, 1)
	local f = math.clamp(km / total, 0, 1)
	r.fill.Size = UDim2.new(f, 0, 1, 0)
	r.marker.Position = UDim2.new(f, 0, 0.5, 0)
	local nextShown = false
	for _, p in r.pips do
		local passed = p.km <= km + 0.05
		p.pip.BackgroundColor3 = if passed then T.gold else T.track
		local isNext = not passed and not nextShown
		nextShown = nextShown or isNext
		p.name.TextColor3 = if passed then T.gold elseif isNext then T.cream else T.muted
	end
end

-- status line: the next landmark on the road, or the arrival
function Hud.caravanStatus(state, nextPlace, nextKm)
	if state == "Arrived" then
		return "Arrived at the Blue Dome City"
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
