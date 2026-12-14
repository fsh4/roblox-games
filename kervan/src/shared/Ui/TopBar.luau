local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new
local Center = E.Enum.TextXAlignment.Center

-- v9 top layer (its own ScreenGui, no insets, not scaled: sizes are in screen points).
-- The route bar hangs from the very top edge, in Roblox's top bar row, between the Roblox buttons and the
-- right edge. Under it: the notification stack (icon, title, line, a coloured edge, newest on top), the big
-- place banner when you reach somewhere, and the tutorial card at the top right.
local TopBar = {}

TopBar.MAX_W = 660
TopBar.MIN_W = 300

-- where the bar goes: free = the top bar row Roblox leaves us (GuiService.TopbarInset), screen width
function TopBar.frame(screenW, freeMinX, freeMaxX, rowH)
	local pad = 10
	local cx = screenW / 2
	local half = math.min(TopBar.MAX_W / 2, cx - freeMinX - pad, freeMaxX - pad - cx)
	if half * 2 < 420 then
		-- too tight to stay centred on the screen: fill the free part of the row instead
		local w = math.clamp(freeMaxX - freeMinX - 2 * pad, TopBar.MIN_W, TopBar.MAX_W)
		return { cx = freeMinX + pad + w / 2, w = w, h = math.max(rowH, 52) + 6 }
	end
	return { cx = cx, w = half * 2, h = math.max(rowH, 52) + 6 }
end

function TopBar.build(parent, f, stops)
	local r = { pips = {} }
	local w, h = f.w, f.h
	-- the wood runs 14 above the screen edge so only its bottom corners are round: it sits flush on the top
	local panel = W.wood(parent, "Journey", UDim2.new(0, f.cx, 0, -14), UDim2.new(0, w, 0, h + 14), { anchor = V2(0.5, 0), corner = 14, z = 2 })
	r.panel = panel
	local body = W.box(panel, "Body", UDim2.new(0, 0, 0, 14), UDim2.new(1, 0, 0, h), T.ink, { tr = 1, z = 3 })
	r.body = body
	r.region = W.text(body, "Region", UDim2.new(0, 16, 0, 5), UDim2.new(0.3, 0, 0, 20), "THE SAND ROAD", { font = T.label, size = 14, color = T.gold, z = 4, strokeThick = 2 })
	r.status = W.text(body, "Status", UDim2.new(0.5, 0, 0, 5), UDim2.new(0.44, 0, 0, 20), "", { font = T.body, size = 14, color = T.cream, alignX = Center, anchor = V2(0.5, 0), z = 4, strokeThick = 2, rich = true })
	if w < 580 then
		-- narrow (phones): no region name, the next place on the left, km on the right
		r.region.Visible = false
		r.status.AnchorPoint = V2(0, 0)
		r.status.Position = UDim2.new(0, 16, 0, 5)
		r.status.Size = UDim2.new(1, -130, 0, 20)
		r.status.TextXAlignment = E.Enum.TextXAlignment.Left
	end
	r.km = W.text(body, "Km", UDim2.new(1, -16, 0, 4), UDim2.new(0.26, 0, 0, 22), "0.0 km", { font = T.num, size = 17, alignX = E.Enum.TextXAlignment.Right, anchor = V2(1, 0), z = 4, strokeThick = 2 })
	local x0, tw = 30, w - 60
	local track = W.box(body, "Track", UDim2.new(0, x0, 0, 31), UDim2.new(0, tw, 0, 8), T.track, { corner = 4, z = 4 })
	W.stroke(track, T.ink, 1.5)
	r.fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 1, 0), T.saffronTop, { corner = 4, z = 5 })
	local last = stops[#stops].km
	for i, st in stops do
		local fr = st.km / math.max(last, 1)
		local pip = W.box(track, "Pip" .. i, UDim2.new(fr, 0, 0.5, 0), UDim2.new(0, 14, 0, 14), T.track, { anchor = V2(0.5, 0.5), corner = 7, z = 6 })
		W.stroke(pip, T.ink, 2)
		local name = W.text(track, "Stop" .. i, UDim2.new(fr, 0, 1, 4), UDim2.new(0, 70, 0, 14), st.name, { font = T.label, size = 11, color = T.muted, alignX = Center, anchor = V2(0.5, 0), z = 6, strokeThick = 1.5 })
		r.pips[i] = { pip = pip, name = name, km = st.km }
	end
	r.marker = W.box(track, "Marker", UDim2.new(0, 0, 0.5, 0), UDim2.new(0, 20, 0, 20), T.saffronBottom, { anchor = V2(0.5, 0.5), corner = 10, z = 8 })
	W.stroke(r.marker, T.ink, 2)
	W.box(r.marker, "Dot", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, 8, 0, 8), T.cream, { anchor = V2(0.5, 0.5), corner = 4, z = 9 })
	r.total = last
	r.bottom = h
	r.cx = f.cx
	return r
end

-- notifications -------------------------------------------------------------------------------------------

TopBar.KIND = {
	info = { color = T.indigo, glyph = "i" },
	good = { color = T.green, glyph = "+" },
	warn = { color = T.madder, glyph = "!" },
	item = { color = T.saffronBottom, glyph = "+" },
	water = { color = T.water, glyph = "~" },
	silver = { color = T.brass, glyph = "$" },
	place = { color = T.teal, glyph = ">" },
}

-- the stack under the bar: newest on top, the rest slide down
function TopBar.stack(parent, cx, y, width)
	local box = W.box(parent, "Notices", UDim2.new(0, cx, 0, y), UDim2.new(0, width, 0, 220), T.ink, { anchor = V2(0.5, 0), tr = 1, z = 20 })
	local list = W.new("UIListLayout", {
		SortOrder = E.Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = E.Enum.HorizontalAlignment.Center,
		Padding = E.UDim.new(0, 6),
	}, box)
	return box, list
end

-- one notice: { title, text?, kind?, icon? (Theme.IMG key) }; the client animates it in and out
function TopBar.banner(parent, o, order)
	local k = TopBar.KIND[o.kind or "info"] or TopBar.KIND.info
	local hasText = o.text and o.text ~= ""
	local h = if hasText then 54 else 40
	local holder = W.box(parent, "Notice", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, h), T.ink, { tr = 1, z = 20 })
	holder.LayoutOrder = order or 0
	local b = W.box(holder, "Card", UDim2.new(0.5, 0, 0, 0), UDim2.new(1, 0, 1, 0), T.woodBottom, { anchor = V2(0.5, 0), corner = 12, z = 21 })
	W.gradient(b, T.woodTop, T.woodBottom, 90)
	W.stroke(b, T.ink, 3)
	W.trim(b, 2, 10, 22, k.color)
	local edge = W.box(b, "Edge", UDim2.new(0, 4, 0, 6), UDim2.new(0, 5, 1, -12), k.color, { corner = 3, z = 23 })
	local d = h - 14
	local disc = W.box(b, "Icon", UDim2.new(0, 16, 0.5, 0), UDim2.new(0, d, 0, d), k.color, { anchor = V2(0, 0.5), corner = d, z = 23 })
	W.stroke(disc, T.ink, 2)
	if o.icon and T.IMG[o.icon] then
		W.image(disc, "Img", o.icon, UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, d - 6, 0, d - 6), { anchor = V2(0.5, 0.5), z = 24 })
	else
		W.text(disc, "Glyph", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), k.glyph, { font = T.num, size = math.floor(d * 0.62), alignX = Center, z = 24, strokeThick = 2 })
	end
	local x = 16 + d + 10
	local title = W.text(b, "Title", UDim2.new(0, x, 0, if hasText then 6 else 0), UDim2.new(1, -x - 12, 0, if hasText then 22 else h), o.title or "", { font = T.label, size = 16, color = T.cream, z = 23, strokeThick = 2, rich = true })
	local line
	if hasText then
		line = W.text(b, "Text", UDim2.new(0, x, 0, 28), UDim2.new(1, -x - 12, 0, 18), o.text, { font = T.body, size = 13, color = T.sub, z = 23, strokeThick = 1.5, rich = true })
	end
	return holder, b, { title = title, text = line, edge = edge, disc = disc }
end

-- the big place banner: "WELL OASIS" with a line under it, centre top, a short while
function TopBar.announce(parent, y, title, sub, color)
	local box = W.box(parent, "Announce", UDim2.new(0.5, 0, 0, y), UDim2.new(0, 620, 0, 96), T.ink, { anchor = V2(0.5, 0), tr = 1, z = 30 })
	local t = W.text(box, "Title", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 56), title, { font = T.title, size = 50, color = color or T.gold, alignX = Center, z = 31, strokeThick = 4 })
	W.box(box, "RuleL", UDim2.new(0.5, -12, 0, 60), UDim2.new(0, 150, 0, 3), color or T.gold, { anchor = V2(1, 0.5), z = 31 })
	W.box(box, "RuleR", UDim2.new(0.5, 12, 0, 60), UDim2.new(0, 150, 0, 3), color or T.gold, { anchor = V2(0, 0.5), z = 31 })
	W.box(box, "Gem", UDim2.new(0.5, 0, 0, 60), UDim2.new(0, 10, 0, 10), color or T.gold, { anchor = V2(0.5, 0.5), z = 32 }).Rotation = 45
	local s = W.text(box, "Sub", UDim2.new(0, 0, 0, 68), UDim2.new(1, 0, 0, 26), sub or "", { font = T.body, size = 19, color = T.cream, alignX = Center, z = 31, strokeThick = 3, rich = true })
	return box, t, s
end

-- the tutorial card, top right under the Roblox row: step n/N, what to do, a skip button
function TopBar.objective(parent, right, y, touch)
	local w = if touch then 250 else 300
	local r = {}
	local card = W.wood(parent, "Tutorial", UDim2.new(1, -right, 0, y), UDim2.new(0, w, 0, 86), { anchor = V2(1, 0), corner = 12, z = 15 })
	W.trim(card, 3, 10, 16, T.saffronBottom)
	r.card = card
	r.step = W.text(card, "Step", UDim2.new(0, 14, 0, 8), UDim2.new(1, -90, 0, 16), "TUTORIAL  1 / 7", { font = T.label, size = 12, color = T.gold, z = 17, strokeThick = 2 })
	r.text = W.text(card, "Goal", UDim2.new(0, 14, 0, 26), UDim2.new(1, -28, 0, 40), "", { font = T.body, size = if touch then 14 else 15, color = T.cream, z = 17, strokeThick = 2, rich = true, wrap = true })
	local skip = W.box(card, "Skip", UDim2.new(1, -10, 0, 6), UDim2.new(0, 56, 0, 20), T.tabOff, { anchor = V2(1, 0), corner = 6, z = 17, button = true })
	W.stroke(skip, T.ink, 1.5)
	W.text(skip, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "SKIP", { font = T.label, size = 11, color = T.muted, alignX = Center, z = 18 })
	r.skip = skip
	local track = W.box(card, "Track", UDim2.new(0, 14, 1, -12), UDim2.new(1, -28, 0, 5), T.track, { corner = 3, z = 17 })
	r.fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 1, 0), T.saffronTop, { corner = 3, z = 18 })
	return r
end

function TopBar.setObjective(r, n, total, text)
	r.step.Text = string.format("TUTORIAL  %d / %d", n, total)
	r.text.Text = text
	r.fill.Size = UDim2.new(math.clamp((n - 1) / total, 0, 1), 0, 1, 0)
end

return TopBar
