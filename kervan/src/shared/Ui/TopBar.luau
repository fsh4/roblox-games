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
--  * the tutorial tracker is in the scaled HUD (TopBar.tracker), under the currencies at the left.
local TopBar = {}

TopBar.MAX_NOTICES = { touch = 2, pc = 3 }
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
	return if touch then 290 else 380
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

local function auto(f)
	f.AutomaticSize = E.Enum.AutomaticSize.Y
	return f
end

function TopBar.banner(parent, o, order, touch)
	local k = TopBar.KIND[o.kind or "info"] or TopBar.KIND.info
	local color = k.color
	local d = if touch then 28 else 34
	local pad = if touch then 7 else 9
	local holder = auto(W.box(parent, "Notice", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 0), T.ink, { tr = 1, z = 20 }))
	holder.LayoutOrder = order or 0
	local b = auto(W.glass(holder, "Card", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 0), { corner = 14, z = 21, tr = 0.22, rimTr = 0.86 }))
	W.new("UIPadding", { PaddingTop = E.UDim.new(0, pad), PaddingBottom = E.UDim.new(0, pad) }, b)
	local ring = W.box(b, "Ring", UDim2.new(0, 10, 0, 0), UDim2.new(0, d, 0, d), color, { corner = d, z = 22, tr = 0.7 })
	W.stroke(ring, color, 1.5, 0.1)
	local icon = W.image(ring, "Icon", o.icon or k.icon, UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.66, 0, 0.66, 0), { anchor = V2(0.5, 0.5), z = 23 })
	local x = 10 + d + 10
	local col = auto(W.box(b, "Text", UDim2.new(0, x, 0, 0), UDim2.new(1, -x - 12, 0, 0), T.ink, { tr = 1, z = 22 }))
	W.new("UISizeConstraint", { MinSize = V2(0, d) }, col)
	W.new("UIListLayout", { SortOrder = E.Enum.SortOrder.LayoutOrder, VerticalAlignment = E.Enum.VerticalAlignment.Center, Padding = E.UDim.new(0, 1) }, col)
	local title = auto(W.text(col, "Title", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 0), o.title or "", { font = T.title, size = if touch then 15 else 18, color = T.cream, z = 23, rich = true, wrap = true, stroke = false }))
	title.LayoutOrder = 1
	local detail
	if o.text and o.text ~= "" then
		detail = auto(W.text(col, "Detail", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 0), o.text, { font = T.body, size = if touch then 13 else 15, color = T.sub, z = 23, rich = true, wrap = true, stroke = false }))
		detail.LayoutOrder = 2
	end
	return holder, b, { title = title, detail = detail, icon = icon, ring = ring, color = color }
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
	r.title = fit(W.text(card, "Goal", UDim2.new(0, 16, 0, 30), UDim2.new(1, -28, 0, 28), "", { font = T.title, size = 25, color = T.cream, z = 8, rich = true, stroke = false }), 14)
	r.check = W.image(card, "Check", "check", UDim2.new(1, -12, 0, 32), UDim2.new(0, 26, 0, 26), { anchor = V2(1, 0), z = 9 })
	r.check.Visible = false
	r.how = fit(W.text(card, "How", UDim2.new(0, 16, 0, 59), UDim2.new(1, -28, 0, 22), "", { font = T.body, size = 19, color = T.sub, z = 8, rich = true, stroke = false }), 12)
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
