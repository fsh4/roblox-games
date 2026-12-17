local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")
local Items = require(if script then script.Parent.Parent.Items else "../Items")
local Cargo = require(if script then script.Parent.Parent.Cargo else "../Cargo")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

-- your camel (v8, Dusty Trip trunk): one small walnut window, opened next to your camel (B / CAMEL).
-- Top: the camel's slots (18 to 28 by breed and gear) in a scrolling grid (a 2-slot thing takes two), with its load and speed.
-- Bottom: YOU - your 3 bag slots and your arms (heavy things). Tap a thing: it flies to the other side.
local BagPanel = {}

BagPanel.W = 470
BagPanel.H = 486
BagPanel.TILE = 82
BagPanel.GAP = 10
BagPanel.COLS = 4
BagPanel.LEFT = 30
BagPanel.SMALL = 68
BagPanel.VIEW = 2.45 -- rows of camel tiles in view; the rest scrolls

local function tile(parent, name, x, y, w, h, z)
	z = z or 24
	local b = W.box(parent, name, UDim2.new(0, x, 0, y), UDim2.new(0, w, 0, h), T.track, { corner = 10, z = z, button = true })
	local outline = W.stroke(b, T.ink, 2.5)
	local strip = W.slotDress(b, z + 3)
	local ring = W.trim(b, 2, 8, z + 1, T.brass)
	local icon = W.box(b, "Icon", UDim2.new(0, 5, 0, 3), UDim2.new(1, -10, 1, -22), T.ink, { tr = 1, z = z + 2 })
	local label = W.text(b, "Name", UDim2.new(0, 2, 1, -3), UDim2.new(1, -4, 0, 16), "", { font = T.label, size = 14, alignX = E.Enum.TextXAlignment.Center, anchor = V2(0, 1), z = z + 4, strokeThick = 1.5 })
	label.TextTruncate = E.Enum.TextTruncate.AtEnd
	local kg = W.text(b, "Kg", UDim2.new(1, -5, 0, 2), UDim2.new(0, 44, 0, 14), "", { font = T.num, size = 13, color = T.sub, alignX = E.Enum.TextXAlignment.Right, anchor = V2(1, 0), z = z + 4, strokeThick = 2 })
	local empty = W.text(b, "Empty", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "empty", { font = T.body, size = 13, color = T.muted, alignX = E.Enum.TextXAlignment.Center, z = z + 2, stroke = false })
	return { button = b, ring = ring:FindFirstChildOfClass("UIStroke"), outline = outline, strip = strip, icon = icon, label = label, kg = kg, empty = empty, x = x, y = y, w = w, h = h }
end

function BagPanel.build(parent, touch)
	local P = BagPanel
	local refs = { camel = {}, bag = {}, carry = nil, map = {} }
	local panel = W.wood(parent, "Bag", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, P.W, 0, P.H), { anchor = V2(0.5, 0.5), corner = 14, z = 21, top = T.panelTop, bottom = T.panelBottom })
	refs.panel = panel
	W.text(panel, "Title", UDim2.new(0, 22, 0, 6), UDim2.new(0, 300, 0, 44), "Your Camel", { font = T.title, size = 34, strokeThick = 3, z = 24 })
	refs.close = W.close(panel, "Close", UDim2.new(1, -52, 0, 10), 38, 30)

	-- load: bar to 120% with a mark at 100%, kg and speed
	local track = W.box(panel, "Track", UDim2.new(0, P.LEFT, 0, 56), UDim2.new(0, 170, 0, 12), T.track, { corner = 6, z = 24 })
	W.stroke(track, T.ink, 2)
	refs.fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 1, 0), T.green, { corner = 6, z = 25 })
	W.box(track, "Mark", UDim2.new(1 / Cargo.OVERLOAD, -1, 0, -3), UDim2.new(0, 3, 1, 6), T.cream, { z = 26 })
	refs.info = W.text(panel, "Info", UDim2.new(0, P.LEFT + 182, 0, 50), UDim2.new(0, 250, 0, 24), "", { font = T.body, size = 17, color = T.sub, z = 24, stroke = false })

	W.text(panel, "CamelLabel", UDim2.new(0, P.LEFT, 0, 78), UDim2.new(0, 300, 0, 18), "ON YOUR CAMEL  ·  tap to take", { font = T.label, size = 15, color = T.gold, z = 24, strokeThick = 2 })
	refs.count = W.text(panel, "Count", UDim2.new(1, -P.LEFT, 0, 78), UDim2.new(0, 120, 0, 18), "", { font = T.num, size = 15, color = T.sub, alignX = E.Enum.TextXAlignment.Right, anchor = V2(1, 0), z = 24, strokeThick = 2 })

	local S, G = P.TILE, P.GAP
	local rows = math.ceil(Cargo.MAX_CAMEL_SLOTS / P.COLS)
	local viewH = math.floor(P.VIEW * (S + G))
	local scroll = W.new("ScrollingFrame", {
		Name = "CamelGrid",
		Position = UDim2.new(0, P.LEFT - 6, 0, 100),
		Size = UDim2.new(1, -2 * (P.LEFT - 6), 0, viewH),
		BackgroundColor3 = T.track,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(0, 0, 0, rows * (S + G) + G),
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = T.brassLight,
		ScrollingDirection = E.Enum.ScrollingDirection.Y,
		ClipsDescendants = true,
		ZIndex = 23,
	}, panel)
	W.corner(scroll, 10)
	refs.scroll = scroll
	for s = 1, Cargo.MAX_CAMEL_SLOTS do
		local col = (s - 1) % P.COLS
		local row = (s - 1) // P.COLS
		refs.camel[s] = tile(scroll, "Camel" .. s, 6 + col * (S + G), G + row * (S + G), S, S)
	end
	refs.far = W.text(panel, "Far", UDim2.new(0.5, 0, 0, 100 + viewH / 2), UDim2.new(1, -40, 0, 40), "Walk to your camel to use it", { font = T.title, size = 24, color = T.gold, alignX = E.Enum.TextXAlignment.Center, anchor = V2(0.5, 0.5), z = 34, strokeThick = 3 })
	refs.more = W.text(panel, "More", UDim2.new(0.5, 0, 0, 100 + viewH + 2), UDim2.new(0, 200, 0, 14), "scroll for more", { font = T.body, size = 13, color = T.muted, alignX = E.Enum.TextXAlignment.Center, anchor = V2(0.5, 0), z = 24, stroke = false })

	local y2 = 100 + viewH + 22
	W.box(panel, "Rule", UDim2.new(0, 18, 0, y2), UDim2.new(1, -36, 0, 2), T.brass, { z = 23 })
	W.text(panel, "YouLabel", UDim2.new(0, P.LEFT, 0, y2 + 6), UDim2.new(0, 330, 0, 18), "YOU  ·  tap to load onto your camel", { font = T.label, size = 15, color = T.gold, z = 24, strokeThick = 2 })
	local s2 = P.SMALL
	local ty = y2 + 28
	for s = 1, Cargo.HOLDERS.Bag.slots do
		refs.bag[s] = tile(panel, "Bag" .. s, P.LEFT + (s - 1) * (s2 + 8), ty, s2, s2)
	end
	local ax = P.LEFT + Cargo.HOLDERS.Bag.slots * (s2 + 8) + 18
	W.box(panel, "Split", UDim2.new(0, ax - 13, 0, ty + 6), UDim2.new(0, 2, 0, s2 - 12), T.brass, { z = 23, tr = 0.3 })
	refs.carry = tile(panel, "Arms", ax, ty, P.W - P.LEFT - ax, s2)
	W.text(panel, "BagTag", UDim2.new(0, P.LEFT, 0, ty + s2 + 3), UDim2.new(0, Cargo.HOLDERS.Bag.slots * (s2 + 8), 0, 14), "BAG  (light things)", { font = T.label, size = 13, color = T.muted, alignX = E.Enum.TextXAlignment.Center, z = 24, strokeThick = 1.5 })
	W.text(panel, "ArmsTag", UDim2.new(0, ax, 0, ty + s2 + 3), UDim2.new(0, P.W - P.LEFT - ax, 0, 14), "ARMS  (heavy)", { font = T.label, size = 13, color = T.muted, alignX = E.Enum.TextXAlignment.Center, z = 24, strokeThick = 1.5 })
	refs.hint = W.text(panel, "Hint", UDim2.new(0.5, 0, 1, -8), UDim2.new(1, -40, 0, 18), if touch then "Tap a thing to move it" else "Click a thing to move it  ·  B closes", { font = T.body, size = 15, color = T.muted, alignX = E.Enum.TextXAlignment.Center, anchor = V2(0.5, 1), z = 24, stroke = false })
	return refs
end

local function shortName(id)
	local it = Items.BY_ID[id]
	local n = it and it.name or id
	if #n <= 13 then
		return n
	end
	return (string.match(n, "^(%S+)") or n)
end

local function clear(t, dim)
	t.button.Visible = true
	t.button.Size = UDim2.new(0, t.w, 0, t.h)
	W.slotPaint(t.button, t.strip, nil)
	t.button.BackgroundTransparency = if dim then 0.5 else 0.15
	t.label.Text = ""
	t.kg.Text = ""
	t.empty.Visible = true
	t.ring.Color = T.brass
	t.ring.Thickness = 1.5
end

local function show(t, id)
	local it = Items.BY_ID[id]
	W.slotPaint(t.button, t.strip, it.group)
	t.button.BackgroundTransparency = 0
	t.empty.Visible = false
	t.ring.Color = if it.group == "Relic" then T.gold else (T.GROUP[it.group] and T.GROUP[it.group]:Lerp(E.Color3.new(1, 1, 1), 0.35) or T.brass)
	t.ring.Thickness = 2.5
	t.label.Text = shortName(id)
	t.kg.Text = tostring(it.kg) .. " kg"
end

-- state: camel = { items, reach, missing }, bag = { ids }, carry = { id }
-- refs.map[button] = { kind, index, id } of the thing in that tile (nil = empty)
function BagPanel.fill(refs, state)
	local P = BagPanel
	local camel = state.camel or { items = {}, reach = false }
	local items = camel.items
	local h = Cargo.holder("Camel", camel.model)
	local kg = Cargo.kg(items)
	refs.fill.Size = UDim2.new(math.clamp(kg / (h.limit * Cargo.OVERLOAD), 0, 1), 0, 1, 0)
	local ratio = kg / h.limit
	refs.fill.BackgroundColor3 = if ratio <= 0.5 then T.green elseif ratio <= 1 then T.stamina else T.health
	local cover = camel.model ~= nil and camel.model:GetAttribute("Cover") == true
	refs.info.Text = string.format("%d / %d kg  ·  %s", kg, h.limit, Cargo.speedText(kg, h.limit, cover))
	refs.count.Text = string.format("%d / %d slots", Cargo.used("Camel", items), h.slots)
	refs.far.Visible = not camel.reach
	table.clear(refs.map)

	local slotOf = Cargo.layout("Camel", items, camel.model)
	for s, t in refs.camel do
		clear(t, not camel.reach)
		t.button.Visible = s <= h.slots
	end
	refs.scroll.CanvasSize = UDim2.new(0, 0, 0, math.ceil(h.slots / P.COLS) * (P.TILE + P.GAP) + P.GAP)
	for i, id in items do
		local s = slotOf[i]
		local t = s and refs.camel[s]
		if t then
			if Cargo.size("Camel", id) == 2 and refs.camel[s + 1] then
				t.button.Size = UDim2.new(0, 2 * P.TILE + P.GAP, 0, P.TILE)
				refs.camel[s + 1].button.Visible = false
			end
			show(t, id)
			refs.map[t.button] = { kind = "Camel", index = i, id = id }
		end
	end
	refs.camelSlot = slotOf

	clear(refs.carry, false)
	local carried = state.carry and state.carry[1]
	if carried then
		show(refs.carry, carried)
		refs.map[refs.carry.button] = { kind = "Carry", index = 1, id = carried }
	end
	for s, t in refs.bag do
		clear(t, false)
		local id = state.bag and state.bag[s]
		if id then
			show(t, id)
			refs.map[t.button] = { kind = "Bag", index = s, id = id }
		end
	end
end

-- where a tapped thing goes: from the camel to your bag (heavy things to your arms), from you to the camel
function BagPanel.target(entry, state)
	if not entry then
		return nil
	end
	if entry.kind == "Camel" then
		return Cargo.onYou(entry.id)
	end
	return "Camel"
end

-- the tile a thing sits in after a move (for the flying icon): kind, index -> tile refs
function BagPanel.tileOf(refs, kind, id)
	if kind == "Carry" then
		return refs.carry
	end
	if kind == "Bag" then
		for _, t in refs.bag do
			local e = refs.map[t.button]
			if e and e.id == id then
				return t
			end
		end
		return refs.bag[1]
	end
	local found
	for _, t in refs.camel do
		local e = refs.map[t.button]
		if e and e.id == id then
			found = t
		end
	end
	return found or refs.camel[1]
end

return BagPanel
