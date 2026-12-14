local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new
local Center = E.Enum.TextXAlignment.Center
local Right = E.Enum.TextXAlignment.Right

-- v11 top layer, sizes in screen points (no UIScale).
--  * route pill and settings button sit in Roblox's own top bar row (a TopbarSafeInsets ScreenGui is exactly
--    the free part of it). The pill is small glass like the Roblox buttons: next stop + distance, a thin track.
--  * notices: one-line glass pills at the top right under that row.
--  * the tutorial tracker is in the scaled HUD (TopBar.tracker), under the currencies at the left.
local TopBar = {}

TopBar.MAX_NOTICES = { touch = 2, pc = 3 }
TopBar.GOLD = "#FFCC40"
TopBar.DIM = "#CFC8BE"

local function truncate(l)
	l.TextTruncate = E.Enum.TextTruncate.AtEnd
	return l
end

-- area = the TopbarSafeInsets ScreenGui's size; the settings button takes the right end of it
-- v12: the pill hangs at the very top of the row, a little left of the screen's middle (areaX = where the
-- row starts on screen, screenW = the whole screen; both optional)
function TopBar.frame(areaW: number, areaH: number, touch: boolean, areaX: number?, screenW: number?)
	local d = math.clamp(areaH - 16, 30, 44)
	local reserve = d + 18
	local h = if touch then 32 else 36
	local w = math.clamp(areaW - reserve - 16, 180, if touch then 300 else 400)
	local free = areaW - reserve
	local cx: number = free / 2
	if areaX and screenW and screenW > 0 then
		cx = screenW * 0.47 - areaX
	end
	cx = math.clamp(cx, w / 2 + 8, math.max(w / 2 + 8, free - w / 2 - 8))
	return { cx = cx, w = w, h = h, y = 4, gear = d, areaW = areaW, areaH = areaH }
end

function TopBar.gear(parent, f)
	local d = f.gear
	local b = W.glass(parent, "SettingsButton", UDim2.new(1, -8, 0.5, 0), UDim2.new(0, d, 0, d), { anchor = V2(1, 0.5), corner = d, z = 5, button = true, tr = 0.4 })
	W.image(b, "Icon", "gear", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.6, 0, 0.6, 0), { anchor = V2(0.5, 0.5), z = 6 })
	return b
end

function TopBar.build(parent, f, stops)
	local r = { pips = {} }
	local w, h = f.w, f.h
	local touch = h <= 32
	local panel = W.glass(parent, "Journey", UDim2.new(0, f.cx, 0, f.y), UDim2.new(0, w, 0, h), { anchor = V2(0.5, 0), corner = h / 2, z = 2, tr = 0.4 })
	r.panel = panel
	r.body = panel
	local ts = if touch then 14 else 16
	local th = h - 11
	r.pin = W.image(panel, "Pin", "pin", UDim2.new(0, 9, 0, 2), UDim2.new(0, th - 2, 0, th - 2), { z = 4 })
	r.status = truncate(W.text(panel, "Status", UDim2.new(0, 9 + th, 0, 2), UDim2.new(1, -(9 + th) - 78, 0, th), "", { font = T.title, size = ts, color = T.cream, z = 4, rich = true, stroke = false }))
	r.km = W.text(panel, "Km", UDim2.new(1, -h / 2, 0, 2), UDim2.new(0, 76, 0, th), "0.0 km", { font = T.body, size = ts - 2, color = T.sub, alignX = Right, anchor = V2(1, 0), z = 4, stroke = false })
	local x0 = h / 2
	local track = W.box(panel, "Track", UDim2.new(0, x0, 1, -6), UDim2.new(1, -2 * x0, 0, 3), E.Color3.new(1, 1, 1), { anchor = V2(0, 0.5), corner = 2, z = 4, tr = 0.72 })
	r.fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 1, 0), T.gold, { corner = 2, z = 5 })
	local last = stops[#stops].km
	for i, st in stops do
		local fr = st.km / math.max(last, 1)
		local pip = W.box(track, "Pip" .. i, UDim2.new(fr, 0, 0.5, 0), UDim2.new(0, 5, 0, 5), T.cream, { anchor = V2(0.5, 0.5), corner = 3, z = 6 })
		r.pips[i] = { pip = pip, km = st.km, name = st.name }
	end
	r.marker = W.box(track, "Marker", UDim2.new(0, 0, 0.5, 0), UDim2.new(0, 9, 0, 9), T.gold, { anchor = V2(0.5, 0.5), corner = 5, z = 8 })
	W.stroke(r.marker, T.ink, 1.5, 0.2)
	r.total = last
	r.bottom = f.y + h
	r.cx = f.cx
	return r
end

-- notices -------------------------------------------------------------------------------------------------

TopBar.KIND = {
	info = { icon = "info" },
	good = { icon = "check" },
	warn = { icon = "warn" },
	item = { icon = "bag" },
	water = { icon = "water" },
	silver = { icon = "silver" },
	place = { icon = "pin" },
	camel = { icon = "camel" },
}

function TopBar.noticeWidth(touch)
	return if touch then 236 else 330
end

function TopBar.stack(parent, right, y, width)
	local box = W.box(parent, "Notices", UDim2.new(1, -right, 0, y), UDim2.new(0, width, 0, 200), T.ink, { anchor = V2(1, 0), tr = 1, z = 20 })
	W.new("UIListLayout", {
		SortOrder = E.Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = E.Enum.HorizontalAlignment.Right,
		Padding = E.UDim.new(0, 4),
	}, box)
	return box
end

-- one line: [icon] Title  detail. The client slides it in and out.
function TopBar.noticeText(title, text)
	if text and text ~= "" then
		return string.format('%s  <font color="%s">%s</font>', title or "", TopBar.DIM, text)
	end
	return title or ""
end

function TopBar.banner(parent, o, order, touch)
	local k = TopBar.KIND[o.kind or "info"] or TopBar.KIND.info
	local h = if touch then 28 else 34
	local holder = W.box(parent, "Notice", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, h), T.ink, { tr = 1, z = 20 })
	holder.LayoutOrder = order or 0
	local b = W.glass(holder, "Card", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), { corner = h / 2, z = 21, tr = 0.35 })
	local d = h - 8
	local icon = W.image(b, "Icon", o.icon or k.icon, UDim2.new(0, 5, 0.5, 0), UDim2.new(0, d, 0, d), { anchor = V2(0, 0.5), z = 23 })
	local x = 5 + d + 6
	local title = truncate(W.text(b, "Title", UDim2.new(0, x, 0, 0), UDim2.new(1, -x - 10, 1, 0), TopBar.noticeText(o.title, o.text), { font = T.title, size = if touch then 13 else 16, color = T.cream, z = 23, rich = true, stroke = false }))
	return holder, b, { title = title, icon = icon }
end

-- the place banner ("WELL OASIS" / "+20 silver"), upper middle, a few seconds
function TopBar.announce(parent, y, title, sub, color)
	local box = W.box(parent, "Announce", UDim2.new(0.5, 0, 0, y), UDim2.new(0, 620, 0, 84), T.ink, { anchor = V2(0.5, 0), tr = 1, z = 30 })
	local t = W.text(box, "Title", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 50), title, { font = T.title, size = 44, color = color or T.gold, alignX = Center, z = 31, strokeThick = 4 })
	local s = W.text(box, "Sub", UDim2.new(0, 0, 0, 54), UDim2.new(1, 0, 0, 26), sub or "", { font = T.body, size = 20, color = T.cream, alignX = Center, z = 31, strokeThick = 3, rich = true })
	return box, t, s
end

-- tutorial tracker ----------------------------------------------------------------------------------------
-- In the scaled HUD (design units), under the currencies at the left, like a quest tracker:
--   TUTORIAL 3/8 ............. SKIP
--   Drink some water            (what)
--   Hold F                      (how, keys in gold)
--   ----------- progress
TopBar.TRACKER_W = 340
TopBar.TRACKER_H = 92

function TopBar.tracker(parent, x, y)
	local r = {}
	local w, h = TopBar.TRACKER_W, TopBar.TRACKER_H
	local card = W.glass(parent, "Tutorial", UDim2.new(0, x, 0, y), UDim2.new(0, w, 0, h), { corner = 12, z = 6, tr = 0.38 })
	r.card = card
	r.accent = W.box(card, "Accent", UDim2.new(0, 0, 0, 10), UDim2.new(0, 4, 1, -20), T.gold, { corner = 2, z = 8 })
	r.step = W.text(card, "Step", UDim2.new(0, 16, 0, 7), UDim2.new(1, -90, 0, 20), "TUTORIAL  1/8", { font = T.title, size = 16, color = T.gold, z = 8, stroke = false })
	local skip = W.box(card, "Skip", UDim2.new(1, -8, 0, 7), UDim2.new(0, 62, 0, 22), E.Color3.new(1, 1, 1), { anchor = V2(1, 0), corner = 11, z = 8, button = true, tr = 0.86 })
	W.text(skip, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "SKIP", { font = T.title, size = 14, color = T.sub, alignX = Center, z = 9, stroke = false })
	r.skip = skip
	r.title = truncate(W.text(card, "Goal", UDim2.new(0, 16, 0, 30), UDim2.new(1, -28, 0, 28), "", { font = T.title, size = 25, color = T.cream, z = 8, rich = true, stroke = false }))
	r.check = W.image(card, "Check", "check", UDim2.new(1, -12, 0, 32), UDim2.new(0, 26, 0, 26), { anchor = V2(1, 0), z = 9 })
	r.check.Visible = false
	r.how = truncate(W.text(card, "How", UDim2.new(0, 16, 0, 59), UDim2.new(1, -28, 0, 22), "", { font = T.body, size = 19, color = T.sub, z = 8, rich = true, stroke = false }))
	local track = W.box(card, "Track", UDim2.new(0, 16, 1, -7), UDim2.new(1, -32, 0, 3), E.Color3.new(1, 1, 1), { corner = 2, z = 8, tr = 0.8 })
	r.fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 1, 0), T.gold, { corner = 2, z = 9 })
	return r
end

function TopBar.setTracker(r, n, total, title, how)
	r.step.Text = string.format("TUTORIAL  %d/%d", n, total)
	r.step.TextColor3 = T.gold
	r.accent.BackgroundColor3 = T.gold
	r.check.Visible = false
	r.title.Text = title
	r.how.Text = how or ""
	r.fill.Size = UDim2.new(math.clamp((n - 1) / total, 0, 1), 0, 1, 0)
end

-- a step was done: green tick for a moment (the client then shows the next step)
function TopBar.trackerDone(r)
	r.check.Visible = true
	r.step.Text = "DONE!"
	r.step.TextColor3 = T.green
	r.accent.BackgroundColor3 = T.green
end

return TopBar
