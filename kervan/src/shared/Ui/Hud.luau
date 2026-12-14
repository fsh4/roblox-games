local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")
local Hotbar = require(if script then script.Parent.Hotbar else "./Hotbar")
local ActionButton = require(if script then script.Parent.ActionButton else "./ActionButton")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

local Hud = {}

-- design units (the HUD root is scaled by Ui/Scale)
Hud.MOUNT_HINT = 'Walk to <font color="#FFCC40">YOUR CAMEL</font> and press <font color="#FFCC40">E</font> to ride'
Hud.TOUCH_MOUNT_HINT = 'Walk to <font color="#FFCC40">YOUR CAMEL</font> and tap <font color="#FFCC40">RIDE</font>'
Hud.DEFAULT_HINT = 'Hold <font color="#FFCC40">SHIFT</font> to sprint'
Hud.TOUCH_HINT = 'Hold <font color="#FFCC40">RUN</font> to sprint'
Hud.RIDE_HINT = 'Hold <font color="#FFCC40">SHIFT</font> to gallop  ·  <font color="#FFCC40">T</font> trot  ·  <font color="#FFCC40">SPACE</font> get off'
Hud.TOUCH_RIDE_HINT = 'Hold <font color="#FFCC40">RUN</font> to gallop  ·  <font color="#FFCC40">JUMP</font> get off'
Hud.LOBBY_RIDE_HINT = '<font color="#FFCC40">T</font> trot  ·  <font color="#FFCC40">SPACE</font> get off'
Hud.TOUCH_LOBBY_RIDE_HINT = 'Tap <font color="#FFCC40">JUMP</font> to get off'

local ROWS = {
	{ "Health", T.health, "health" },
	{ "Stamina", T.stamina, "stamina" },
	{ "Water", T.water, "water" },
	{ "Food", T.food, "food" },
}

-- left column width in design units (the tutorial pill keeps clear of it)
Hud.LEFT_W = 210

-- opts.touch: phone layout; opts.journey: journey HUD (vitals, RUN, CALL, USE, hotbar).
-- v10 layout: currencies top left; vitals under them on phones (the thumbstick owns the bottom left), bottom
-- left on PC; the settings button sits in the Roblox top bar row (Ui/TopBar). Phone buttons RUN / USE / CALL
-- make an arc around the jump button (Hud.placeTouch).
function Hud.build(gui, opts)
	opts = opts or {}
	local refs = { bars = {} }
	local touch = opts.touch

	local silver, silverText = W.plaque(gui, "Silver", UDim2.new(0, 12, 0, 10), 150, "silver", "100", T.cream, true, 3)
	local merit, meritText = W.plaque(gui, "Merit", UDim2.new(0, 12, 0, 62), 150, "merit", "0", T.gold, false, 3)
	refs.silver, refs.silverText, refs.merit, refs.meritText = silver, silverText, merit, meritText

	local n = opts.journey and 4 or 0
	local barW = 132
	local plateW, plateH = barW + 56, n * 31 + 12
	local plate = n > 0
		and W.chip(gui, "Needs", if touch then UDim2.new(0, 12, 0, 114) else UDim2.new(0, 16, 1, -16), UDim2.new(0, plateW, 0, plateH), { anchor = if touch then V2(0, 0) else V2(0, 1), corner = 14, z = 2, tr = 0.3 })
	for i = 1, n do
		local r = ROWS[i]
		local root, fill, num = W.miniBar(plate, r[1], UDim2.new(0, 8, 0, 7 + (i - 1) * 31), barW, r[2], r[3], 5)
		refs.bars[r[1]] = { root = root, fill = fill, num = num }
	end
	refs.needs = plate or nil

	if touch and opts.journey then
		local run = W.button(gui, "RunButton", UDim2.new(1, -300, 1, -110), UDim2.new(0, 120, 0, 120), T.madder, { anchor = V2(0.5, 0.5), corner = 60, z = 6 })
		refs.runLabel = W.text(run, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "RUN", { font = T.title, size = 36, alignX = E.Enum.TextXAlignment.Center, z = 9, strokeThick = 2.5 })
		refs.run = run
		local call = W.button(gui, "CallButton", UDim2.new(1, -120, 1, -300), UDim2.new(0, 100, 0, 100), T.indigo, { anchor = V2(0.5, 0.5), corner = 50, z = 6 })
		refs.callIcon = W.image(call, "Icon", "camel", UDim2.new(0.5, 0, 0.38, 0), UDim2.new(0.5, 0, 0.5, 0), { anchor = V2(0.5, 0.5), z = 9 })
		refs.callLabel = W.text(call, "Label", UDim2.new(0, 0, 0.76, 0), UDim2.new(1, 0, 0, 26), "CALL", { anchor = V2(0, 0.5), font = T.title, size = 22, alignX = E.Enum.TextXAlignment.Center, z = 9, strokeThick = 2 })
		refs.call = call
		refs.use = ActionButton.build(gui, UDim2.new(1, -250, 1, -250), 128, true)
	elseif opts.journey then
		refs.use = ActionButton.build(gui, UDim2.new(1, -100, 1, -110), 112, false)
	end

	local hintBottom = 18
	if opts.journey then
		refs.hotbar = Hotbar.build(gui, touch, 14)
		hintBottom += refs.hotbar.height + refs.hotbar.over + 10
	end

	local hint = W.text(gui, "Hint", UDim2.new(0.5, 0, 1, -hintBottom), UDim2.new(0, 760, 0, 30), if opts.journey then (touch and Hud.TOUCH_HINT or Hud.DEFAULT_HINT) else "", { anchor = V2(0.5, 1), font = T.body, size = touch and 26 or 22, alignX = E.Enum.TextXAlignment.Center, rich = true, strokeThick = 2.5, z = 3 })
	refs.hint, refs.hintText = hint, hint

	return refs
end

-- phone buttons around the jump button. jx, jy = the jump button's centre as offsets from the bottom right
-- corner, jd = its diameter (all in HUD design units). RUN left of it, USE up-left, CALL straight above.
function Hud.placeTouch(refs, jx, jy, jd)
	if not refs.run then
		return
	end
	local R = jd * 1.42
	local function put(b, ang, d)
		local a = math.rad(ang)
		b.Position = UDim2.new(1, jx + math.cos(a) * R, 1, jy - math.sin(a) * R)
		b.Size = UDim2.new(0, d, 0, d)
		local c = b:FindFirstChildOfClass("UICorner")
		if c then
			c.CornerRadius = E.UDim.new(0, d)
		end
	end
	put(refs.run, 180, jd * 0.98)
	put(refs.call, 90, jd * 0.8)
	refs.runLabel.TextSize = math.floor(jd * 0.3)
	refs.callLabel.TextSize = math.floor(jd * 0.2)
	refs.callLabel.Size = UDim2.new(1, 0, 0, math.floor(jd * 0.24))
	if refs.use then
		put(refs.use.button, 135, jd * 1.02)
	end
end

-- D3/D4 journey route stops (drawn by Ui/TopBar at the very top of the screen)
Hud.STOPS = { { km = 0, name = "CAMP" }, { km = 5, name = "WELL" }, { km = 10, name = "MARKET" }, { km = 15, name = "MILL" }, { km = 20, name = "CITY" } }

-- D8: at the city, everyone can go back to the Han (the route bar itself is Ui/TopBar)
function Hud.homeButton(gui)
	local home = W.button(gui, "ReturnHome", UDim2.new(0.5, 0, 1, -190), UDim2.new(0, 380, 0, 70), T.green, { anchor = V2(0.5, 1), corner = 18, z = 6 })
	W.text(home, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "RETURN TO THE HAN", { font = T.title, size = 30, alignX = E.Enum.TextXAlignment.Center, z = 9, strokeThick = 2.5 })
	home.Visible = false
	return home
end

-- move the route marker: fill, camel marker and pips (passed stops gold, the next one white)
function Hud.routeProgress(r, km, total)
	total = math.max(total or r.total or 20, 1)
	local f = math.clamp(km / total, 0, 1)
	r.fill.Size = UDim2.new(f, 0, 1, 0)
	r.marker.Position = UDim2.new(f, 0, 0.5, -4)
	local nextShown = false
	for _, p in r.pips do
		local passed = p.km <= km + 0.05
		local isNext = not passed and not nextShown
		nextShown = nextShown or isNext
		p.pip.BackgroundColor3 = if passed then T.gold elseif isNext then T.cream else T.track
	end
end

-- status line: the next landmark on the road (gold) and how far, or the arrival
function Hud.caravanStatus(state, nextPlace, nextKm)
	if state == "Arrived" then
		return '<font color="#FFCC40">BLUE DOME CITY</font>  reached'
	end
	if nextPlace and nextPlace ~= "" then
		return string.format('<font color="#FFCC40">%s</font>  %.1f km', string.upper(nextPlace), math.max(nextKm or 0, 0))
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
