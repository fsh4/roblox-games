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
Hud.DEFAULT_HINT = 'Press <font color="#FFCC40">SHIFT</font> to sprint'
Hud.TOUCH_HINT = 'Tap <font color="#FFCC40">RUN</font> to sprint'
Hud.RIDE_HINT = 'Press <font color="#FFCC40">SHIFT</font> to gallop  ·  <font color="#FFCC40">SPACE</font> get off'
Hud.TOUCH_RIDE_HINT = 'Tap <font color="#FFCC40">RUN</font> to gallop  ·  <font color="#FFCC40">JUMP</font> get off'
Hud.LOBBY_RIDE_HINT = '<font color="#FFCC40">SPACE</font> get off'
Hud.GUEST_HINT = 'Your friend drives  ·  <font color="#FFCC40">SPACE</font> get off'
Hud.TOUCH_GUEST_HINT = 'Your friend drives  ·  <font color="#FFCC40">JUMP</font> get off'
Hud.TOUCH_LOBBY_RIDE_HINT = 'Tap <font color="#FFCC40">JUMP</font> to get off'

local ROWS = {
	{ "Health", T.health, "health" },
	{ "Stamina", T.stamina, "stamina" },
	{ "Water", T.water, "water" },
}

-- left column width in design units (currencies)
Hud.LEFT_W = 356
Hud.VITAL_W = 84
Hud.VITAL_H = 30

-- opts.touch: phone layout; opts.journey: journey HUD (vitals, RUN, CALL, USE, hotbar).
-- v11 layout (Roblox conventions: corners clear for the thumbstick and jump, essentials only):
--   top left      silver and merit counters in one row (the tutorial tracker is at the top middle, TopBar)
--   bottom centre the hotbar, the four vitals in one slim row on top of it, what you hold above that
--   bottom right  phones: RUN / USE / camel (CALL, RIDE) in an arc around the jump button; PC: USE
function Hud.build(gui, opts)
	opts = opts or {}
	local refs = { bars = {} }
	local touch = opts.touch

	local silver, silverText = W.counter(gui, "Silver", UDim2.new(0, 16, 0, 12), 124, "silver", "100", T.cream, 3)
	local merit, meritText = W.counter(gui, "Merit", UDim2.new(0, 148, 0, 12), 176, "merit", "Rank 1 | 0", T.gold, 3)
	meritText.TextSize = 19
	refs.silver, refs.silverText, refs.merit, refs.meritText = silver, silverText, merit, meritText

	local bottom = 14
	local vitalsY = bottom
	if opts.journey then
		refs.hotbar = Hotbar.build(gui, touch, bottom)
		vitalsY = bottom + refs.hotbar.height + 10
		local n = #ROWS
		local itemW = Hud.VITAL_W + 34
		local gap = 14
		local rowW = n * itemW + (n - 1) * gap
		local row = W.box(gui, "Needs", UDim2.new(0.5, 0, 1, -vitalsY), UDim2.new(0, rowW, 0, Hud.VITAL_H), T.ink, { anchor = V2(0.5, 1), tr = 1, z = 3 })
		for i, r in ROWS do
			local root, fill = W.vital(row, r[1], UDim2.new(0, (i - 1) * (itemW + gap), 0, 0), Hud.VITAL_W, r[2], r[3], 4)
			refs.bars[r[1]] = { root = root, fill = fill }
		end
		refs.needs = row
		refs.hotbar.action.Position = UDim2.new(0.5, 0, 0, -(10 + Hud.VITAL_H + 10))
	end

	if touch and opts.journey then
		local run = W.glass(gui, "RunButton", UDim2.new(1, -300, 1, -110), UDim2.new(0, 100, 0, 100), { anchor = V2(0.5, 0.5), corner = 50, z = 6, button = true, tr = 0.45, rim = 2, rimTr = 0.35 })
		refs.runLabel = W.text(run, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "RUN", { font = T.title, size = 28, alignX = E.Enum.TextXAlignment.Center, z = 9, stroke = false })
		refs.run = run
		local call = W.glass(gui, "CallButton", UDim2.new(1, -120, 1, -300), UDim2.new(0, 84, 0, 84), { anchor = V2(0.5, 0.5), corner = 42, z = 6, button = true, tr = 0.45, rim = 2, rimTr = 0.35 })
		refs.callIcon = W.image(call, "Icon", "camel", UDim2.new(0.5, 0, 0.4, 0), UDim2.new(0.5, 0, 0.5, 0), { anchor = V2(0.5, 0.5), z = 9 })
		refs.callLabel = W.text(call, "Label", UDim2.new(0, 0, 0.8, 0), UDim2.new(1, 0, 0, 20), "CALL", { anchor = V2(0, 0.5), font = T.title, size = 17, alignX = E.Enum.TextXAlignment.Center, z = 9, stroke = false })
		refs.call = call
		refs.use = ActionButton.build(gui, UDim2.new(1, -250, 1, -250), 110, true)
		refs.load = ActionButton.buildLoad(gui, UDim2.new(1, -370, 1, -250), 90, true)
		refs.punch = ActionButton.buildPunch(gui, UDim2.new(1, -420, 1, -130), 96, true)
		refs.line = ActionButton.buildLine(gui, UDim2.new(1, -120, 1, -420), 76, true)
	elseif opts.journey then
		refs.use = ActionButton.build(gui, UDim2.new(1, -96, 1, -110), 104, false)
		refs.load = ActionButton.buildLoad(gui, UDim2.new(1, -96, 1, -240), 86, false)
		refs.punch = ActionButton.buildPunch(gui, UDim2.new(1, -214, 1, -110), 92, false)
		refs.line = ActionButton.buildLine(gui, UDim2.new(1, -96, 1, -350), 78, false)
	end
	if refs.punch then
		refs.punchAway = refs.punch.button.Position
	end
	if refs.call then
		refs.call.Visible = false
	end

	if opts.journey then
		local y = if touch then -250 else -16
		local pill = W.glass(gui, "Temperature", UDim2.new(0, 16, 1, y), UDim2.new(0, 118, 0, 34), { anchor = V2(0, 1), corner = 17, z = 4, tr = 0.4, rim = 1.5, rimTr = 0.5 })
		refs.tempDot = W.box(pill, "Sun", UDim2.new(0, 17, 0.5, 0), UDim2.new(0, 16, 0, 16), T.gold, { anchor = V2(0.5, 0.5), corner = 8, z = 6 })
		refs.tempText = W.text(pill, "Degrees", UDim2.new(0, 32, 0, 0), UDim2.new(0, 44, 1, 0), "30\u{00B0}C", { font = T.num, size = 17, z = 6, stroke = false })
		refs.tempWord = W.text(pill, "Feel", UDim2.new(0, 74, 0, 0), UDim2.new(0, 40, 1, 0), "HOT", { font = T.title, size = 11, color = T.cream, z = 6, stroke = false })
		refs.temp = pill
		local clock = W.glass(gui, "Hourglass", UDim2.new(0, 142, 1, y), UDim2.new(0, 118, 0, 34), { anchor = V2(0, 1), corner = 17, z = 4, tr = 0.4, rim = 1.5, rimTr = 0.5 })
		refs.clockIcon = W.image(clock, "Icon", "moon", UDim2.new(0, 17, 0.5, 0), UDim2.new(0, 18, 0, 18), { anchor = V2(0.5, 0.5), z = 6 })
		refs.clockWord = W.text(clock, "Word", UDim2.new(0, 32, 0, 3), UDim2.new(1, -38, 0, 12), "NIGHT IN", { font = T.title, size = 10, color = T.cream, z = 6, stroke = false })
		refs.clockText = W.text(clock, "Time", UDim2.new(0, 32, 0, 14), UDim2.new(1, -38, 0, 18), "0:00", { font = T.num, size = 16, z = 6, stroke = false })
		clock.Visible = false
		refs.clock = clock
		refs.kmText = W.text(pill, "Km", UDim2.new(0, 10, 1, 1), UDim2.new(1, 0, 0, 12), "0 km", { font = T.num, size = 11, color = T.cream, z = 6, stroke = true })
		local cp = W.glass(gui, "CamelNeeds", UDim2.new(0, 16, 1, y - 42), UDim2.new(0, 118, 0, 34), { anchor = V2(0, 1), corner = 17, z = 4, tr = 0.4, rim = 1.5, rimTr = 0.5 })
		W.image(cp, "Icon", "camel", UDim2.new(0, 17, 0.5, 0), UDim2.new(0, 22, 0, 22), { anchor = V2(0.5, 0.5), z = 6 })
		local track = W.box(cp, "Feed", UDim2.new(0, 34, 0.5, 0), UDim2.new(0, 74, 0, 12), T.ink, { anchor = V2(0, 0.5), corner = 6, z = 5, tr = 0.35 })
		refs.camelBars = { Feed = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), T.food, { corner = 6, z = 6 }) }
		local hurt = W.box(cp, "Wound", UDim2.new(0, 34, 0.5, 10), UDim2.new(0, 74, 0, 4), T.ink, { anchor = V2(0, 0.5), corner = 2, z = 5, tr = 0.35 })
		refs.camelWound = W.box(hurt, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 1, 0), T.health, { corner = 2, z = 6 })
		hurt.Visible = false
		refs.camelNeeds = cp
	end

	local hintBottom = vitalsY + Hud.VITAL_H + 12
	if opts.journey then
		hintBottom += Hotbar.ROW + 10
	end
	local hint = W.text(gui, "Hint", UDim2.new(0.5, 0, 1, -hintBottom), UDim2.new(0, 760, 0, 30), if opts.journey then (touch and Hud.TOUCH_HINT or Hud.DEFAULT_HINT) else "", { anchor = V2(0.5, 1), font = T.body, size = 22, alignX = E.Enum.TextXAlignment.Center, rich = true, strokeThick = 3, z = 3 })
	refs.hint, refs.hintText = hint, hint

	return refs
end

-- phone buttons around the jump button. jx, jy = the jump button's centre as offsets from the bottom right
-- corner, jd = its diameter (all in HUD design units). RUN left of it, USE up-left, CALL straight above;
-- a bit smaller than the jump button, so it stays the main one.
function Hud.placeTouch(refs, jx, jy, jd)
	if not refs.run then
		return
	end
	local R = jd * 1.3
	local function put(b, ang, d)
		local a = math.rad(ang)
		b.Position = UDim2.new(1, jx + math.cos(a) * R, 1, jy - math.sin(a) * R)
		b.Size = UDim2.new(0, d, 0, d)
		local c = b:FindFirstChildOfClass("UICorner")
		if c then
			c.CornerRadius = E.UDim.new(0, d)
		end
	end
	put(refs.run, 180, jd * 0.86)
	put(refs.call, 90, jd * 0.86)
	refs.runLabel.TextSize = math.floor(jd * 0.24)
	refs.callLabel.TextSize = math.floor(jd * 0.19)
	refs.callLabel.Size = UDim2.new(1, 0, 0, math.floor(jd * 0.2))
	if refs.use then
		put(refs.use.button, 135, jd * 0.92)
	end
	if refs.punch then
		local a = math.rad(160)
		local d = jd * 0.86
		refs.punchAway = UDim2.new(1, jx + math.cos(a) * R * 2.05, 1, jy - math.sin(a) * R * 2.05)
		refs.punch.button.Position = refs.punchAway
		refs.punch.button.Size = UDim2.new(0, d, 0, d)
	end
	if refs.line then
		local d = jd * 0.72
		refs.line.button.Position = UDim2.new(1, jx, 1, jy - R * 2.05)
		refs.line.button.Size = UDim2.new(0, d, 0, d)
	end
	if refs.load then
		local a = math.rad(118)
		local d = jd * 0.8
		refs.load.button.Position = UDim2.new(1, jx + math.cos(a) * R * 2.05, 1, jy - math.sin(a) * R * 2.05)
		refs.load.button.Size = UDim2.new(0, d, 0, d)
	end
end

-- the phone's camel button: "ride" (gold) beside a camel, "call" (glass) while yours is off, nil hides it
function Hud.camelButton(refs, mode: string?)
	if refs.callMode == mode and refs.call.Visible == (mode ~= nil) then
		return
	end
	refs.callMode = mode
	refs.call.Visible = mode ~= nil
	if mode then
		local ride = mode == "ride"
		refs.callLabel.Text = if ride then "RIDE" else "CALL"
		refs.call.BackgroundColor3 = if ride then T.gold:Lerp(T.ink, 0.15) else T.glass
		refs.call.BackgroundTransparency = if ride then 0.05 else 0.45
	end
end

-- the fist takes the main button's place while the hands hold nothing to use, else it sits beside it
function Hud.placePunch(refs)
	local main = refs.use and not refs.use.button.Visible
	refs.punch.button.Position = if main then refs.use.button.Position else refs.punchAway
end

-- D3/D4 journey route stops
Hud.STOPS = { { km = 0, name = "CAMP" }, { km = 10, name = "WELL" }, { km = 20, name = "MARKET" }, { km = 30, name = "MILL" }, { km = 40, name = "CITY" } }

-- D8: at the city, everyone can go back to the Han (the route bar itself is Ui/TopBar)
function Hud.homeButton(gui)
	local home = W.button(gui, "ReturnHome", UDim2.new(0.5, 0, 0.5, 40), UDim2.new(0, 340, 0, 64), T.green, { anchor = V2(0.5, 0), corner = 32, z = 6, outline = 0 })
	W.text(home, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "RETURN TO THE HAN", { font = T.title, size = 26, alignX = E.Enum.TextXAlignment.Center, z = 9, strokeThick = 2 })
	home.Visible = false
	return home
end

-- status line: the next landmark on the road (gold) and how far, or the arrival
function Hud.caravanStatus(state, nextPlace, nextKm)
	if state == "Arrived" then
		return '<font color="#FFCC40">BLUE DOME CITY</font>  reached'
	end
	if state == "Siege" then
		return '<font color="#FFCC40">THE GATE</font>  is shut, hold on'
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
