local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new
local Center = E.Enum.TextXAlignment.Center

-- v11 top layer, sizes in screen points (no UIScale).
--  * the settings button sits in Roblox's own top bar row (a TopbarSafeInsets ScreenGui is exactly the free
--    part of it). v22: no route pill; the road itself has to tell the way.
--  * notices: cards at the top middle under that row.
--  * the tutorial tracker: a slim card at the top middle (TopBar.tracker); notices stack under it.
local TopBar = {}

TopBar.MAX_NOTICES = { touch = 2, pc = 2 }
TopBar.GOLD = "#FFCC40"
TopBar.DIM = "#CFC8BE"

-- long lines shrink to fit instead of ending in "..."
local function fit(l, min)
	local max = l.TextSize
	l.TextScaled = true
	W.new("UITextSizeConstraint", { MaxTextSize = max, MinTextSize = min }, l)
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

-- v50: the lobby's group button, a round twin of the settings button just left of it, wearing the group's picture;
-- a gold dot on it says the gift is still waiting
function TopBar.groupButton(parent, f, icon: string)
	local d = f.gear
	local b = W.glass(parent, "GroupButton", UDim2.new(1, -(8 + d + 8), 0.5, 0), UDim2.new(0, d, 0, d), { anchor = V2(1, 0.5), corner = d, z = 5, button = true, tr = 0.4 })
	local pic = W.image(b, "Icon", icon, UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.8, 0, 0.8, 0), { anchor = V2(0.5, 0.5), z = 6 })
	W.corner(pic, d)
	local dot = W.box(b, "Badge", UDim2.new(1, -1, 0, 1), UDim2.new(0, 12, 0, 12), T.gold, { anchor = V2(1, 0), corner = 6, z = 8 })
	W.stroke(dot, T.ink, 1.5, 0.1)
	return b, dot
end

-- v53: the daily gift, third in the row, with the same gold dot while today's gift waits
function TopBar.dailyButton(parent, f)
	local d = f.gear
	local b = W.glass(parent, "DailyButton", UDim2.new(1, -(8 + 2 * (d + 8)), 0.5, 0), UDim2.new(0, d, 0, d), { anchor = V2(1, 0.5), corner = d, z = 5, button = true, tr = 0.4 })
	W.image(b, "Icon", "gift", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.66, 0, 0.66, 0), { anchor = V2(0.5, 0.5), z = 6 })
	local dot = W.box(b, "Badge", UDim2.new(1, -1, 0, 1), UDim2.new(0, 12, 0, 12), T.gold, { anchor = V2(1, 0), corner = 6, z = 8 })
	W.stroke(dot, T.ink, 1.5, 0.1)
	return b, dot
end

-- notices ---------------------------------------------------------------------------------------------------
-- v22: cards stacked at the top middle under the Roblox row, newest on top. A coloured ring with the kind's
-- icon, the title in bold and the detail under it; both wrap, so nothing is cut off.

TopBar.KIND = {
	info = { icon = "info", color = T.gold },
	good = { icon = "check", color = T.green },
	warn = { icon = "warn", color = T.madder },
	danger = { icon = "warn", color = T.health },
	bad = { icon = "warn", color = T.health },
	item = { icon = "bag", color = T.saffronTop },
	water = { icon = "water", color = T.water },
	silver = { icon = "silver", color = E.Color3.fromRGB(206, 212, 222) },
	place = { icon = "pin", color = T.teal },
	camel = { icon = "camel", color = T.food },
}

function TopBar.noticeWidth(touch)
	return if touch then 320 else 440
end

function TopBar.stack(parent, y, width)
	local box = W.box(parent, "Notices", UDim2.new(0.5, 0, 0, y), UDim2.new(0, width, 0, 300), T.ink, { anchor = V2(0.5, 0), tr = 1, z = 20 })
	W.new("UIListLayout", {
		SortOrder = E.Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = E.Enum.HorizontalAlignment.Center,
		Padding = E.UDim.new(0, 6),
	}, box)
	return box
end

-- v25 notice: one fixed-size pill, one line: a colour dot, the title, then the detail in a softer colour.
-- Fixed height (no AutomaticSize): auto-sized cards could collapse to a thin outline on some phones.
TopBar.NOTICE_H = { touch = 30, pc = 36 }

function TopBar.noticeText(title: string?, text: string?, count: number?): string
	local t = title or ""
	if count and count > 1 then
		t ..= string.format('  <font color="%s">x%d</font>', TopBar.GOLD, count)
	end
	if text and text ~= "" then
		t ..= string.format('  <font color="%s">%s</font>', TopBar.DIM, text)
	end
	return t
end

function TopBar.banner(parent, o, order, touch)
	local k = TopBar.KIND[o.kind or "info"] or TopBar.KIND.info
	local h = if touch then TopBar.NOTICE_H.touch else TopBar.NOTICE_H.pc
	local holder = W.box(parent, "Notice", UDim2.new(1, 0, 0, 0), UDim2.new(1, 0, 0, h), T.ink, { tr = 1, z = 20 })
	holder.LayoutOrder = order or 0
	local b = W.glass(holder, "Card", UDim2.new(0.5, 0, 0, 0), UDim2.new(1, 0, 1, 0), { anchor = V2(0.5, 0), corner = h // 2, z = 21, tr = 0.25, rimTr = 0.88 })
	local dot = W.box(b, "Dot", UDim2.new(0, h // 2, 0.5, 0), UDim2.new(0, 8, 0, 8), k.color, { anchor = V2(0.5, 0.5), corner = 4, z = 22 })
	local label = W.text(b, "Line", UDim2.new(0, h, 0, 0), UDim2.new(1, -h - h // 2, 1, 0), TopBar.noticeText(o.title, o.text, o.count), { font = T.body, size = if touch then 14 else 17, color = T.cream, z = 23, rich = true, stroke = false })
	label.TextTruncate = E.Enum.TextTruncate.AtEnd
	return holder, b, { line = label, dot = dot, color = k.color }
end

-- the place banner ("WELL OASIS" / "+20 silver"), upper middle, a few seconds
function TopBar.announce(parent, y, title, sub, color)
	local box = W.box(parent, "Announce", UDim2.new(0.5, 0, 0, y), UDim2.new(0, 620, 0, 84), T.ink, { anchor = V2(0.5, 0), tr = 1, z = 30 })
	local t = W.text(box, "Title", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 50), title, { font = T.title, size = 44, color = color or T.gold, alignX = Center, z = 31, strokeThick = 4 })
	local s = W.text(box, "Sub", UDim2.new(0, 0, 0, 54), UDim2.new(1, 0, 0, 26), sub or "", { font = T.body, size = 20, color = T.cream, alignX = Center, z = 31, strokeThick = 3, rich = true })
	return box, t, s
end

-- tutorial tracker ----------------------------------------------------------------------------------------
-- v48: a slim card at the top middle, under the Roblox row (screen points, like the notices; they stack
-- under it while it is up):
--   (2/5)  Load the Carpet                    [X]
--          Walk into its gold ring  or press R
--   ===== progress
TopBar.TRACKER = { touch = { w = 286, h = 52 }, pc = { w = 430, h = 62 } }
TopBar.TRACKER_Y = 6

function TopBar.trackerSize(touch)
	local s = if touch then TopBar.TRACKER.touch else TopBar.TRACKER.pc
	return s.w, s.h
end

function TopBar.tracker(parent, touch, y)
	local r = {}
	local w, h = TopBar.trackerSize(touch)
	local chip = if touch then 30 else 36
	local card = W.glass(parent, "Tutorial", UDim2.new(0.5, 0, 0, y or TopBar.TRACKER_Y), UDim2.new(0, w, 0, h), { anchor = V2(0.5, 0), corner = 12, z = 6, tr = 0.3 })
	r.card = card
	local badge = W.box(card, "Badge", UDim2.new(0, 10, 0.5, -2), UDim2.new(0, chip, 0, chip), T.gold, { anchor = V2(0, 0.5), corner = chip // 2, z = 8 })
	r.badge = badge
	r.step = W.text(badge, "Step", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "1/5", { font = T.title, size = if touch then 13 else 15, color = T.ink, alignX = Center, z = 9, stroke = false })
	r.check = W.image(badge, "Check", "check", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.8, 0, 0.8, 0), { anchor = V2(0.5, 0.5), z = 10 })
	r.check.Visible = false
	local left = 10 + chip + 10
	local x = if touch then 30 else 34
	local skip = W.box(card, "Skip", UDim2.new(1, -8, 0.5, -2), UDim2.new(0, x, 0, x), E.Color3.new(1, 1, 1), { anchor = V2(1, 0.5), corner = x // 2, z = 8, button = true, tr = 0.88 })
	W.text(skip, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "X", { font = T.title, size = if touch then 14 else 16, color = T.sub, alignX = Center, z = 9, stroke = false })
	r.skip = skip
	local tw = -(left + x + 14)
	local th, hh = if touch then 22 else 26, if touch then 17 else 20
	local top = math.floor((h - 4 - th - hh) / 2)
	r.title = fit(W.text(card, "Goal", UDim2.new(0, left, 0, top), UDim2.new(1, tw, 0, th), "", { font = T.title, size = if touch then 17 else 22, color = T.cream, z = 8, rich = true, stroke = false }), 12)
	r.how = fit(W.text(card, "How", UDim2.new(0, left, 0, top + th), UDim2.new(1, tw, 0, hh), "", { font = T.body, size = if touch then 13 else 17, color = T.sub, z = 8, rich = true, stroke = false }), 10)
	local track = W.box(card, "Track", UDim2.new(0, 12, 1, -5), UDim2.new(1, -24, 0, 3), E.Color3.new(1, 1, 1), { corner = 2, z = 8, tr = 0.8 })
	r.fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 1, 0), T.gold, { corner = 2, z = 9 })
	r.height = h
	return r
end

function TopBar.setTracker(r, n, total, title, how)
	r.step.Text = string.format("%d/%d", n, total)
	r.step.Visible = true
	r.badge.BackgroundColor3 = T.gold
	r.check.Visible = false
	r.title.Text = title
	r.how.Text = how or ""
	r.fill.Size = UDim2.new(math.clamp((n - 1) / total, 0, 1), 0, 1, 0)
end

-- a step was done: a green tick for a moment (the client then shows the next step)
function TopBar.trackerDone(r)
	r.check.Visible = true
	r.step.Visible = false
	r.badge.BackgroundColor3 = T.green
end

return TopBar
