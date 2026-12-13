local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")
local Items = require(if script then script.Parent.Parent.Items else "../Items")
local Cargo = require(if script then script.Parent.Parent.Cargo else "../Cargo")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

-- the bag panel (heybe ekrani, C4): one walnut window. A row per holder (your camel, the pack camel, hands,
-- backpack): name, weight bar with the 50% and 100% marks and what the load does to speed, then a tile per slot
-- (a 2-slot thing takes two). Pick a thing, then a button sends it somewhere or drops it. The log is bottom right.
local BagPanel = {}

BagPanel.W = 820
BagPanel.H = 588
BagPanel.HEAD_H = 66
BagPanel.TILE = 62
BagPanel.GAP = 6
BagPanel.ROW_H = 84
BagPanel.TILES_X = 236
BagPanel.BAR_W = 190
BagPanel.ACTIONS = { "Ride", "Pack", "Hand", "Back", "Drop" }
BagPanel.ACTION_TEXT = { Ride = "TO YOUR CAMEL", Pack = "TO PACK CAMEL", Hand = "TO HANDS", Back = "TO BACKPACK", Drop = "DROP" }

local function button(parent, name, text, color, z)
	local b = W.box(parent, name, UDim2.new(0, 0, 0, 0), UDim2.new(0, 150, 0, 50), color, { corner = 10, z = z, button = true })
	W.gradient(b, color, color:Lerp(T.ink, 0.25), 90)
	W.stroke(b, T.ink, W.OUTLINE)
	W.trim(b, 3, 7, z + 1, T.brassLight)
	W.text(b, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), text, { font = T.label, size = 15, alignX = E.Enum.TextXAlignment.Center, z = z + 2 })
	return b
end

local function tile(parent, i, x, y)
	local S = BagPanel.TILE
	local b = W.box(parent, "Slot" .. i, UDim2.new(0, x, 0, y), UDim2.new(0, S, 0, S), T.track, { corner = 9, z = 24, button = true })
	local stroke = W.stroke(b, T.ink, W.OUTLINE)
	local ring = W.trim(b, 2, 7, 25, T.brass)
	local icon = W.box(b, "Icon", UDim2.new(0, 4, 0, 2), UDim2.new(1, -8, 1, -14), T.ink, { tr = 1, z = 26 })
	local kg = W.text(b, "Kg", UDim2.new(1, -4, 1, -2), UDim2.new(0, 50, 0, 18), "", { font = T.num, size = 13, alignX = E.Enum.TextXAlignment.Right, anchor = V2(1, 1), z = 28, strokeThick = 2 })
	local short = W.text(b, "Short", UDim2.new(0, 0, 0.5, 0), UDim2.new(1, 0, 0, 22), "", { font = T.label, size = 12, alignX = E.Enum.TextXAlignment.Center, anchor = V2(0, 0.5), z = 27, strokeThick = 2 })
	return { button = b, ring = ring:FindFirstChildOfClass("UIStroke"), outline = stroke, icon = icon, kg = kg, short = short, x = x }
end

function BagPanel.build(parent, touch)
	local P = BagPanel
	local refs = { rows = {}, actions = {} }
	local panel = W.wood(parent, "Bag", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, P.W, 0, P.H), { anchor = V2(0.5, 0.5), corner = 12, z = 21, top = T.panelTop, bottom = T.panelBottom })
	refs.panel = panel
	W.text(panel, "Title", UDim2.new(0, 22, 0, 6), UDim2.new(0, 220, 0, 56), "Pack", { font = T.title, size = 44, strokeThick = 3.5, z = 24 })
	refs.hint = W.text(panel, "Hint", UDim2.new(0, 150, 0, 22), UDim2.new(0, 560, 0, 26), if touch then "Tap a thing, then where it goes" else "Click a thing, then where it goes  ·  Tab closes", { font = T.body, size = 16, color = T.muted, z = 24, stroke = false })
	refs.close = W.close(panel, "Close", UDim2.new(1, -60, 0, 12), 44, 30)
	W.box(panel, "Rule", UDim2.new(0, 16, 0, P.HEAD_H - 2), UDim2.new(1, -32, 0, 3), T.brass, { z = 23 })

	for r, kind in Cargo.ORDER do
		local h = Cargo.HOLDERS[kind]
		local y = P.HEAD_H + 12 + (r - 1) * P.ROW_H
		local row = { kind = kind, tiles = {}, slotItem = {} }
		row.label = W.text(panel, kind .. "Label", UDim2.new(0, 22, 0, y), UDim2.new(0, 210, 0, 30), h.label, { font = T.title, size = 26, color = T.gold, z = 24 })
		local track = W.box(panel, kind .. "Track", UDim2.new(0, 22, 0, y + 34), UDim2.new(0, P.BAR_W, 0, 12), T.track, { corner = 6, z = 24 })
		W.stroke(track, T.ink, 2)
		row.fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 1, 0), T.green, { corner = 6, z = 25 })
		if h.camel then
			-- marks at 50% and 100% of the limit (the bar runs to 120%)
			for _, m in { 0.5, 1 } do
				W.box(track, "Mark", UDim2.new(m / Cargo.OVERLOAD, -1, 0, -3), UDim2.new(0, 3, 1, 6), T.cream, { z = 26 })
			end
		end
		row.track = track
		row.info = W.text(panel, kind .. "Info", UDim2.new(0, 22, 0, y + 50), UDim2.new(0, 210, 0, 22), "", { font = T.body, size = 15, color = T.sub, z = 24, stroke = false })
		for s = 1, h.slots do
			row.tiles[s] = tile(panel, kind .. s, P.TILES_X + (s - 1) * (P.TILE + P.GAP), y + 4)
		end
		row.far = W.text(panel, kind .. "Far", UDim2.new(0, P.TILES_X + h.slots * (P.TILE + P.GAP) + 6, 0, y + 22), UDim2.new(0, 200, 0, 26), "", { font = T.body, size = 15, color = T.muted, z = 24, stroke = false })
		refs.rows[kind] = row
	end

	local dy = P.HEAD_H + 12 + 4 * P.ROW_H + 2
	W.box(panel, "Rule2", UDim2.new(0, 16, 0, dy - 6), UDim2.new(1, -32, 0, 2), T.brass, { tr = 0.5, z = 23 })
	refs.title = W.text(panel, "ItemName", UDim2.new(0, 22, 0, dy), UDim2.new(0, 380, 0, 36), "", { font = T.title, size = 30, color = T.gold, z = 24 })
	refs.stats = W.text(panel, "Stats", UDim2.new(0, 22, 0, dy + 36), UDim2.new(0, 380, 0, 24), "", { font = T.body, size = 16, color = T.sub, z = 24, stroke = false })
	refs.log = {}
	for i = 1, 4 do
		refs.log[i] = W.text(panel, "Log" .. i, UDim2.new(0, 420, 0, dy + (i - 1) * 17), UDim2.new(0, 378, 0, 17), "", { font = T.body, size = 13, color = T.muted, z = 24, stroke = false, alignX = E.Enum.TextXAlignment.Right })
	end
	for _, a in BagPanel.ACTIONS do
		refs.actions[a] = button(panel, "Do" .. a, BagPanel.ACTION_TEXT[a], if a == "Drop" then T.madder else T.indigo, 24)
		refs.actions[a].Visible = false
	end
	refs.actionsY = P.H - 64
	return refs
end

-- where each item of a holder sits: camels by Cargo.layout, hands and backpack in order
function BagPanel.slots(kind, items)
	if Cargo.HOLDERS[kind].camel then
		return Cargo.layout(kind, items)
	end
	local out, s = {}, 1
	for i, id in items do
		out[i] = s
		s += Cargo.size(kind, id)
	end
	return out
end

local function shortName(id)
	local it = Items.BY_ID[id]
	local n = it and it.name or id
	return (string.match(n, "^(%S+)") or n)
end

-- state: holders[kind] = { items, reach }, sel = { kind, index }?, log = { lines }
-- Fills every row and the chosen thing; returns nothing. refs.rows[kind].slotItem[s] = item index in that tile.
function BagPanel.fill(refs, state)
	local P = BagPanel
	for _, kind in Cargo.ORDER do
		local row = refs.rows[kind]
		local h = Cargo.HOLDERS[kind]
		local hs = state.holders[kind] or { items = {}, reach = false }
		local items = hs.items
		local kg = Cargo.kg(items)
		local cap = if h.camel then h.limit * Cargo.OVERLOAD else h.limit
		row.fill.Size = UDim2.new(math.clamp(kg / cap, 0, 1), 0, 1, 0)
		local ratio = kg / h.limit
		row.fill.BackgroundColor3 = if ratio <= 0.5 then T.green elseif ratio <= 1 then T.stamina else T.health
		if h.camel then
			row.info.Text = string.format("%d / %d kg  ·  %s", kg, h.limit, Cargo.speedText(kg, h.limit))
		elseif kind == "Hand" and Cargo.dragging(items) then
			row.info.Text = string.format("%d / %d kg  ·  dragging", kg, h.limit)
		else
			row.info.Text = string.format("%d / %d kg", kg, h.limit)
		end
		row.far.Text = if hs.reach then "" elseif hs.missing then "" else "too far away"
		local slotOf = BagPanel.slots(kind, items)
		table.clear(row.slotItem)
		for s, t in row.tiles do
			t.button.Visible = not hs.missing
			t.button.Size = UDim2.new(0, P.TILE, 0, P.TILE)
			t.button.BackgroundColor3 = T.track
			t.kg.Text = ""
			t.short.Text = ""
			t.ring.Color = T.brass
			t.ring.Thickness = 2
			t.outline.Color = T.ink
			t.button.BackgroundTransparency = if hs.reach then 0 else 0.45
		end
		for i, id in items do
			local s = slotOf[i]
			local t = s and row.tiles[s]
			if t then
				row.slotItem[s] = i
				local size = Cargo.size(kind, id)
				if size == 2 and row.tiles[s + 1] then
					t.button.Size = UDim2.new(0, 2 * P.TILE + P.GAP, 0, P.TILE)
					row.tiles[s + 1].button.Visible = false
				end
				t.button.BackgroundColor3 = T.content
				t.kg.Text = tostring(Items.BY_ID[id].kg)
				t.short.Text = if state.icons then "" else shortName(id)
				local on = state.sel and state.sel.kind == kind and state.sel.index == i
				t.ring.Color = if on then T.gold else T.brass
				t.ring.Thickness = if on then 4 else 2
				t.outline.Color = if on then T.gold else T.ink
			end
		end
		row.slotOf = slotOf
	end

	local sel = state.sel
	local holder = sel and state.holders[sel.kind]
	local id = holder and holder.items[sel.index]
	local it = id and Items.BY_ID[id]
	for _, b in refs.actions do
		b.Visible = false
	end
	if not it then
		refs.title.Text = ""
		refs.stats.Text = "Pick something to move it"
	else
		refs.title.Text = it.name
		refs.stats.Text = string.format("%d kg  ·  %d slot%s  ·  %s%s", it.kg, it.slots, if it.slots > 1 then "s" else "", Items.valueText(id), if it.small then "  ·  small" else "")
		local x = 22
		for _, a in BagPanel.ACTIONS do
			local target = state.holders[a]
			local show = a ~= sel.kind and (a == "Drop" or (target and not target.missing))
			if show then
				local b = refs.actions[a]
				b.Position = UDim2.new(0, x, 0, refs.actionsY)
				b.Visible = true
				local ok = a == "Drop" or (target.reach and Cargo.canAdd(a, target.items, id))
				b.BackgroundTransparency = if ok then 0 else 0.5
				x += 158
			end
		end
	end
	local lines = state.log or {}
	for i = 1, 4 do
		refs.log[i].Text = lines[#lines - 4 + i] or ""
	end
end

return BagPanel
