local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

-- Yusuf's other two tabs (step 8d): CLASSES and CAMELS (camels, then camel gear). One scrolling list of cards in
-- the shop panel under the header: picture on the left (an icon, or a turning camel for a breed), name and what
-- it does, and one button on the right that says what can be done: BUY with the price, RANK n while locked,
-- TAKE for one you own, or a green TAKING for the one you will ride / play on the road.
local OutfitPanel = {}

OutfitPanel.ROW_H = 104
OutfitPanel.GAP = 10
OutfitPanel.PIC = 84

-- parent = the shop panel; top = where the list starts (under the header)
function OutfitPanel.build(parent, touch, top: number)
	local refs = { rows = {}, touch = touch }
	local area = W.box(parent, "OutfitArea", UDim2.new(0, 0, 0, top), UDim2.new(1, 0, 1, -top), T.ink, { tr = 1, z = 22 })
	area.Visible = false
	refs.area = area
	local scroll = W.new("ScrollingFrame", {
		Name = "List",
		Position = UDim2.new(0, 12, 0, 8),
		Size = UDim2.new(1, -24, 1, -20),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = T.brassLight,
		ScrollingDirection = E.Enum.ScrollingDirection.Y,
		ClipsDescendants = true,
		ZIndex = 23,
	}, area)
	refs.scroll = scroll
	return refs
end

local function section(parent, y, text)
	W.text(parent, "Section", UDim2.new(0, 6, 0, y), UDim2.new(1, -12, 0, 26), text, { font = T.label, size = 17, color = T.gold, z = 24, strokeThick = 2 })
	return y + 30
end

-- entry = { id, name, perks = {...}, icon (key) or camel = true, price, rank, state = "buy" | "rank" | "poor" |
-- "own" | "on" | "fitted" }
local function card(parent, y, w, entry, touch)
	local P = OutfitPanel
	local row = W.box(parent, "Row_" .. entry.id, UDim2.new(0, 0, 0, y), UDim2.new(0, w, 0, P.ROW_H), T.content, { corner = 10, z = 24 })
	W.gradient(row, T.content, T.content:Lerp(T.ink, 0.35), 90)
	local outline = W.stroke(row, if entry.state == "on" or entry.state == "fitted" then T.gold else T.ink, if entry.state == "on" or entry.state == "fitted" then 3 else W.OUTLINE)
	local pic = W.box(row, "Pic", UDim2.new(0, 10, 0.5, 0), UDim2.new(0, P.PIC, 0, P.PIC), T.track, { anchor = V2(0, 0.5), corner = 10, z = 25, tr = 0.3 })
	local view
	if entry.camel then
		view = W.new("ViewportFrame", {
			Name = "View",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			Ambient = E.Color3.fromRGB(170, 160, 150),
			LightColor = E.Color3.fromRGB(255, 240, 220),
			LightDirection = E.Vector3.new(-0.6, -1, -0.4),
			ZIndex = 26,
		}, pic)
	else
		W.image(pic, "Icon", entry.icon or "pin", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, 64, 0, 64), { anchor = V2(0.5, 0.5), z = 26 })
	end
	local locked = entry.state == "rank"
	local tx = 10 + P.PIC + 12
	local btnW = if touch then 132 else 122
	local name = W.text(row, "Name", UDim2.new(0, tx, 0, 8), UDim2.new(1, -tx - btnW - 16, 0, 30), entry.name, { font = T.title, size = 24, color = if locked then T.muted else T.cream, z = 25, strokeThick = 2.5 })
	local perks = W.text(row, "Perks", UDim2.new(0, tx, 0, 38), UDim2.new(1, -tx - btnW - 16, 0, P.ROW_H - 46), "", { font = T.body, size = 16, color = if locked then T.muted else T.sub, z = 25, stroke = false, wrap = true, rich = true })
	perks.TextYAlignment = E.Enum.TextYAlignment.Top
	local lines = {}
	for _, p in entry.perks do
		table.insert(lines, "\u{2022} " .. p)
	end
	perks.Text = table.concat(lines, "\n")

	local color, label
	if entry.state == "on" then
		color, label = T.green, "TAKING"
	elseif entry.state == "fitted" then
		color, label = T.green, "FITTED"
	elseif entry.state == "own" then
		color, label = T.indigo, "TAKE"
	elseif entry.state == "rank" then
		color, label = T.tabOff, "RANK " .. entry.rank
	elseif entry.state == "poor" then
		color, label = T.tabOff, tostring(entry.price)
	else
		color, label = T.green, "BUY " .. entry.price
	end
	local h = if touch then 56 else 48
	local b = W.button(row, "Act", UDim2.new(1, -12, 0.5, 0), UDim2.new(0, btnW, 0, h), color, { anchor = V2(1, 0.5), corner = 12, z = 26 })
	local l = W.text(b, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), label, { font = T.title, size = if touch then 24 else 22, alignX = E.Enum.TextXAlignment.Center, z = 29 })
	if entry.state == "poor" or entry.state == "buy" then
		l.Position = UDim2.new(0, 14, 0, 0)
		W.image(b, "Coin", "silver", UDim2.new(0, 8, 0.5, 0), UDim2.new(0, 26, 0, 26), { anchor = V2(0, 0.5), z = 29 })
		if entry.state == "poor" then
			l.TextColor3 = T.health
		end
	end
	if entry.state == "rank" then
		W.image(b, "Lock", "merit", UDim2.new(0, 6, 0.5, 0), UDim2.new(0, 24, 0, 24), { anchor = V2(0, 0.5), z = 29 })
		l.Position = UDim2.new(0, 12, 0, 0)
		l.TextColor3 = T.sub
	end
	if entry.state == "on" or entry.state == "fitted" then
		W.image(row, "Tick", "check", UDim2.new(0, 4, 0, 4), UDim2.new(0, 26, 0, 26), { z = 28 })
	end
	return { row = row, button = b, view = view, entry = entry, outline = outline, name = name }
end

-- groups = { { title, entries }, ... }; returns the cards (refs.rows, each with .button and .entry)
function OutfitPanel.fill(refs, groups)
	local P = OutfitPanel
	for _, r in refs.rows do
		r.row:Destroy()
	end
	for _, c in refs.scroll:GetChildren() do
		if c.Name == "Section" then
			c:Destroy()
		end
	end
	table.clear(refs.rows)
	local w = refs.scroll.AbsoluteSize.X - 14
	if w < 100 then
		w = 510
	end
	local y = 0
	for _, g in groups do
		if g.title then
			y = section(refs.scroll, y, g.title)
		end
		for _, entry in g.entries do
			table.insert(refs.rows, card(refs.scroll, y, w, entry, refs.touch))
			y += P.ROW_H + P.GAP
		end
		y += 6
	end
	refs.scroll.CanvasSize = UDim2.new(0, 0, 0, y)
	return refs.rows
end

return OutfitPanel
