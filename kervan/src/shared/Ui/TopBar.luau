local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new
local Center = E.Enum.TextXAlignment.Center
local Right = E.Enum.TextXAlignment.Right

-- v10 top layer. Sizes are screen points (no UIScale).
--  * the route bar and the settings button live in Roblox's own top bar row: a ScreenGui with
--    ScreenInsets.TopbarSafeInsets is exactly the free part of that row, so nothing can slide under the
--    Roblox buttons. The bar hangs from the top edge (flush, no gap), one line of text over a slim track.
--  * notices (small cards, top right), the tutorial pill (top, between the left column and the notices)
--    and the place banner go in a CoreUISafeInsets ScreenGui under that row.
local TopBar = {}

TopBar.MAX_W = 560
TopBar.MAX_NOTICES = { touch = 2, pc = 3 }

local function truncate(l)
	l.TextTruncate = E.Enum.TextTruncate.AtEnd
	return l
end

-- area = the TopbarSafeInsets ScreenGui's size; the settings button takes the right end of it
function TopBar.frame(areaW, areaH, touch)
	local d = math.clamp(areaH - 14, 32, 48)
	local reserve = d + 20
	local w = math.clamp(areaW - reserve - 16, 200, if touch then 480 else TopBar.MAX_W)
	local h = math.clamp(areaH - (if touch then 12 else 10), 38, 48)
	local free = areaW - reserve
	return { cx = math.max(free / 2, w / 2 + 8), w = w, h = h, gear = d, areaW = areaW, areaH = areaH }
end

-- round settings button at the right end of the row, same look as the Roblox buttons on the left
function TopBar.gear(parent, f)
	local d = f.gear
	local b = W.box(parent, "SettingsButton", UDim2.new(1, -10, 0.5, 0), UDim2.new(0, d, 0, d), E.Color3.new(0, 0, 0), { anchor = V2(1, 0.5), corner = d, z = 5, tr = 0.35, button = true })
	W.image(b, "Icon", "gear", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.62, 0, 0.62, 0), { anchor = V2(0.5, 0.5), z = 6 })
	return b
end

function TopBar.build(parent, f, stops)
	local r = { pips = {} }
	local w, h = f.w, f.h
	local panel = W.box(parent, "Journey", UDim2.new(0, f.cx, 0, -14), UDim2.new(0, w, 0, h + 14), T.woodBottom, { anchor = V2(0.5, 0), corner = 14, z = 2, tr = 0.12 })
	W.stroke(panel, T.ink, 2.5, 0.1)
	r.panel = panel
	local body = W.box(panel, "Body", UDim2.new(0, 0, 0, 14), UDim2.new(1, 0, 0, h), T.ink, { tr = 1, z = 3 })
	r.body = body
	local ts = if h >= 44 then 16 else 15
	r.pin = W.image(body, "Pin", "pin", UDim2.new(0, 10, 0, 3), UDim2.new(0, 20, 0, 20), { z = 4 })
	r.status = truncate(W.text(body, "Status", UDim2.new(0, 34, 0, 3), UDim2.new(1, -140, 0, 20), "", { font = T.title, size = ts, color = T.cream, z = 4, strokeThick = 1.5, rich = true }))
	r.km = W.text(body, "Km", UDim2.new(1, -12, 0, 3), UDim2.new(0, 110, 0, 20), "0.0 km", { font = T.num, size = ts, color = T.sub, alignX = Right, anchor = V2(1, 0), z = 4, strokeThick = 1.5 })
	local x0, tw = 16, w - 32
	local track = W.box(body, "Track", UDim2.new(0, x0, 0, h - 13), UDim2.new(0, tw, 0, 6), T.track, { corner = 3, z = 4, tr = 0.1 })
	W.stroke(track, T.ink, 1.5, 0.2)
	r.fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 1, 0), T.gold, { corner = 3, z = 5 })
	local last = stops[#stops].km
	for i, st in stops do
		local fr = st.km / math.max(last, 1)
		local pip = W.box(track, "Pip" .. i, UDim2.new(fr, 0, 0.5, 0), UDim2.new(0, 10, 0, 10), T.track, { anchor = V2(0.5, 0.5), corner = 5, z = 6 })
		W.stroke(pip, T.ink, 2)
		r.pips[i] = { pip = pip, km = st.km, name = st.name }
	end
	r.marker = W.image(track, "Marker", "camel", UDim2.new(0, 0, 0.5, -4), UDim2.new(0, 24, 0, 24), { anchor = V2(0.5, 0.5), z = 8 })
	r.total = last
	r.bottom = h
	r.cx = f.cx
	return r
end

-- notices -------------------------------------------------------------------------------------------------

TopBar.KIND = {
	info = { color = T.indigo, icon = "info" },
	good = { color = T.green, icon = "check" },
	warn = { color = T.saffronBottom, icon = "warn" },
	item = { color = T.gold, icon = "bag" },
	water = { color = T.water, icon = "water" },
	silver = { color = T.sub, icon = "silver" },
	place = { color = T.madder, icon = "pin" },
	camel = { color = T.gold, icon = "camel" },
}

function TopBar.noticeWidth(touch)
	return if touch then 220 else 310
end

-- the stack at the top right: newest on top, the rest slide down
function TopBar.stack(parent, right, y, width)
	local box = W.box(parent, "Notices", UDim2.new(1, -right, 0, y), UDim2.new(0, width, 0, 200), T.ink, { anchor = V2(1, 0), tr = 1, z = 20 })
	W.new("UIListLayout", {
		SortOrder = E.Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = E.Enum.HorizontalAlignment.Right,
		Padding = E.UDim.new(0, 5),
	}, box)
	return box
end

-- one notice: { title, text?, kind?, icon? (Theme.IMG key) }; the client slides it in and out
function TopBar.banner(parent, o, order, touch)
	local k = TopBar.KIND[o.kind or "info"] or TopBar.KIND.info
	local hasText = o.text ~= nil and o.text ~= ""
	local h = if hasText then (if touch then 44 else 50) else (if touch then 34 else 40)
	local holder = W.box(parent, "Notice", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, h), T.ink, { tr = 1, z = 20 })
	holder.LayoutOrder = order or 0
	local b = W.box(holder, "Card", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), T.woodBottom, { corner = 10, z = 21, tr = 0.08 })
	W.stroke(b, T.ink, 2.5, 0.1)
	local edge = W.box(b, "Edge", UDim2.new(0, 0, 0, 0), UDim2.new(0, 5, 1, 0), k.color, { corner = 3, z = 22 })
	local d = if touch then 26 else 30
	local icon = W.image(b, "Icon", o.icon or k.icon, UDim2.new(0, 12, 0.5, 0), UDim2.new(0, d, 0, d), { anchor = V2(0, 0.5), z = 23 })
	local x = 12 + d + 8
	local title = truncate(W.text(b, "Title", UDim2.new(0, x, 0, if hasText then 5 else 0), UDim2.new(1, -x - 8, 0, if hasText then (if touch then 19 else 22) else h), o.title or "", { font = T.title, size = if touch then 15 else 17, color = T.cream, z = 23, strokeThick = 1.5, rich = true }))
	local line
	if hasText then
		line = truncate(W.text(b, "Text", UDim2.new(0, x, 1, -5), UDim2.new(1, -x - 8, 0, 18), o.text, { anchor = V2(0, 1), font = T.body, size = if touch then 12 else 14, color = T.sub, z = 23, strokeThick = 1, rich = true }))
	end
	return holder, b, { title = title, text = line, edge = edge, icon = icon }
end

-- the place banner ("WELL OASIS" / "+20 silver"), upper middle of the screen, a few seconds
function TopBar.announce(parent, y, title, sub, color)
	local box = W.box(parent, "Announce", UDim2.new(0.5, 0, 0, y), UDim2.new(0, 620, 0, 96), T.ink, { anchor = V2(0.5, 0), tr = 1, z = 30 })
	local t = W.text(box, "Title", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 56), title, { font = T.title, size = 50, color = color or T.gold, alignX = Center, z = 31, strokeThick = 3.5 })
	W.box(box, "RuleL", UDim2.new(0.5, -8, 0, 61), UDim2.new(0, 130, 0, 3), color or T.gold, { anchor = V2(1, 0.5), corner = 2, z = 31 })
	W.box(box, "RuleR", UDim2.new(0.5, 8, 0, 61), UDim2.new(0, 130, 0, 3), color or T.gold, { anchor = V2(0, 0.5), corner = 2, z = 31 })
	local s = W.text(box, "Sub", UDim2.new(0, 0, 0, 68), UDim2.new(1, 0, 0, 26), sub or "", { font = T.body, size = 20, color = T.cream, alignX = Center, z = 31, strokeThick = 2.5, rich = true })
	return box, t, s
end

-- the tutorial pill: [step disc] TUTORIAL 3/8 + what to do (two lines) [skip X], a thin progress line under it.
-- Centred at the top when it fits, else between the left column and the notices.
function TopBar.objectiveFrame(screenW, leftW, noticeW, touch)
	local want = if touch then 360 else 460
	local lo = leftW + 10
	local hi = screenW - noticeW - 20
	local w = want
	local x = screenW / 2 - w / 2
	if x < lo or x + w > hi then
		w = math.clamp(hi - lo, 220, want)
		x = lo
	end
	return { x = x, w = w }
end

function TopBar.objective(parent, f, y, touch)
	local r = {}
	local h = if touch then 50 else 58
	local card = W.box(parent, "Tutorial", UDim2.new(0, f.x, 0, y), UDim2.new(0, f.w, 0, h), T.woodBottom, { corner = 12, z = 15, tr = 0.06 })
	r.stroke = W.stroke(card, T.gold, 2.5)
	r.card = card
	local d = h - 16
	local disc = W.box(card, "Disc", UDim2.new(0, 8, 0.5, 0), UDim2.new(0, d, 0, d), T.gold, { anchor = V2(0, 0.5), corner = d, z = 16 })
	W.gradient(disc, T.saffronTop, T.saffronBottom, 90)
	W.stroke(disc, T.ink, 2.5)
	r.disc = disc
	r.num = W.text(disc, "Num", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "1", { font = T.num, size = math.floor(d * 0.56), color = T.cream, alignX = Center, z = 17, strokeThick = 2 })
	r.check = W.image(disc, "Check", "check", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(1, 4, 1, 4), { anchor = V2(0.5, 0.5), z = 18 })
	r.check.Visible = false
	local x = 8 + d + 8
	r.step = W.text(card, "Step", UDim2.new(0, x, 0, 4), UDim2.new(1, -x - 34, 0, 14), "TUTORIAL  1/8", { font = T.label, size = if touch then 11 else 12, color = T.gold, z = 17, strokeThick = 1.5 })
	r.text = W.text(card, "Goal", UDim2.new(0, x, 0, 18), UDim2.new(1, -x - 32, 1, -22), "", { font = T.body, size = if touch then 13 else 15, color = T.cream, z = 17, strokeThick = 1.5, rich = true, wrap = true })
	r.text.TextYAlignment = E.Enum.TextYAlignment.Top
	local skip = W.box(card, "Skip", UDim2.new(1, -6, 0, 6), UDim2.new(0, 22, 0, 22), T.track, { anchor = V2(1, 0), corner = 11, z = 17, button = true, tr = 0.2 })
	W.stroke(skip, T.ink, 1.5)
	W.image(skip, "Icon", "close", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, 14, 0, 14), { anchor = V2(0.5, 0.5), z = 18 })
	r.skip = skip
	local track = W.box(card, "Track", UDim2.new(0, 12, 1, 0), UDim2.new(1, -24, 0, 3), T.track, { anchor = V2(0, 0.5), corner = 2, z = 17 })
	r.fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 1, 0), T.gold, { corner = 2, z = 18 })
	return r
end

function TopBar.setObjective(r, n, total, text)
	r.step.Text = string.format("TUTORIAL  %d/%d", n, total)
	r.num.Text = tostring(n)
	r.num.Visible = true
	r.check.Visible = false
	r.text.Text = text
	r.stroke.Color = T.gold
	r.fill.Size = UDim2.new(math.clamp((n - 1) / total, 0, 1), 0, 1, 0)
end

-- a step was done: green tick for a moment (the client then shows the next step)
function TopBar.objectiveDone(r)
	r.num.Visible = false
	r.check.Visible = true
	r.stroke.Color = T.green
end

return TopBar
