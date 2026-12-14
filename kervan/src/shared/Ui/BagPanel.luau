local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")
local Items = require(if script then script.Parent.Parent.Items else "../Items")
local Cargo = require(if script then script.Parent.Parent.Cargo else "../Cargo")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

-- camel bags (v5): one small walnut window, opened next to your camel (B / BAGS). The camel's 8 slots on top
-- (a 2-slot thing takes two), your hand and 4 pockets below. Tap a thing and it moves to the other side;
-- nothing else to learn. The weight bar shows what the load does to the camel's speed.
local BagPanel = {}

BagPanel.W = 560
BagPanel.H = 470
BagPanel.TILE = 92
BagPanel.GAP = 12
BagPanel.LEFT = 40

local function tile(parent, name, x, y, size)
	local b = W.box(parent, name, UDim2.new(0, x, 0, y), UDim2.new(0, size, 0, size), T.track, { corner = 12, z = 24, button = true })
	local outline = W.stroke(b, T.ink, W.OUTLINE)
	local strip = W.slotDress(b, 27)
	local ring = W.trim(b, 2, 10, 25, T.brass)
	local icon = W.box(b, "Icon", UDim2.new(0, 6, 0, 4), UDim2.new(1, -12, 1, -26), T.ink, { tr = 1, z = 26 })
	local label = W.text(b, "Name", UDim2.new(0, 0, 1, -3), UDim2.new(1, 0, 0, 20), "", { font = T.label, size = 14, alignX = E.Enum.TextXAlignment.Center, anchor = V2(0, 1), z = 28, strokeThick = 2 })
	local kg = W.text(b, "Kg", UDim2.new(1, -6, 0, 3), UDim2.new(0, 50, 0, 16), "", { font = T.num, size = 13, alignX = E.Enum.TextXAlignment.Right, anchor = V2(1, 0), z = 28, strokeThick = 2 })
	return { button = b, ring = ring:FindFirstChildOfClass("UIStroke"), outline = outline, strip = strip, icon = icon, label = label, kg = kg, x = x, y = y, size = size }
end

function BagPanel.build(parent, touch)
	local P = BagPanel
	local refs = { camel = {}, hand = nil, pocket = {}, map = {} }
	local panel = W.wood(parent, "Bag", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, P.W, 0, P.H), { anchor = V2(0.5, 0.5), corner = 14, z = 21, top = T.panelTop, bottom = T.panelBottom })
	refs.panel = panel
	W.text(panel, "Title", UDim2.new(0, 24, 0, 8), UDim2.new(0, 300, 0, 50), "Camel Bags", { font = T.title, size = 40, strokeThick = 3.5, z = 24 })
	refs.close = W.close(panel, "Close", UDim2.new(1, -62, 0, 12), 46, 30)

	-- weight: bar to 120% with a mark at 100%, kg and speed
	local track = W.box(panel, "Track", UDim2.new(0, P.LEFT, 0, 66), UDim2.new(0, 220, 0, 14), T.track, { corner = 7, z = 24 })
	W.stroke(track, T.ink, 2)
	refs.fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 1, 0), T.green, { corner = 7, z = 25 })
	W.box(track, "Mark", UDim2.new(1 / Cargo.OVERLOAD, -1, 0, -3), UDim2.new(0, 3, 1, 6), T.cream, { z = 26 })
	refs.info = W.text(panel, "Info", UDim2.new(0, P.LEFT + 236, 0, 60), UDim2.new(0, 250, 0, 26), "", { font = T.body, size = 17, color = T.sub, z = 24, stroke = false })

	local S, G = P.TILE, P.GAP
	for s = 1, Cargo.HOLDERS.Camel.slots do
		local col = (s - 1) % 4
		local row = (s - 1) // 4
		refs.camel[s] = tile(panel, "Camel" .. s, P.LEFT + col * (S + G), 96 + row * (S + G), S)
	end
	refs.far = W.text(panel, "Far", UDim2.new(0.5, 0, 0, 96 + S + G / 2), UDim2.new(1, -40, 0, 40), "Walk to your camel to use its bags", { font = T.title, size = 26, color = T.gold, alignX = E.Enum.TextXAlignment.Center, anchor = V2(0.5, 0.5), z = 30, strokeThick = 3 })

	local y2 = 96 + 2 * (S + G) + 14
	W.box(panel, "Rule", UDim2.new(0, 20, 0, y2 - 8), UDim2.new(1, -40, 0, 3), T.brass, { z = 23 })
	W.text(panel, "HandLabel", UDim2.new(0, P.LEFT, 0, y2), UDim2.new(0, S, 0, 22), "HAND", { font = T.label, size = 15, color = T.gold, alignX = E.Enum.TextXAlignment.Center, z = 24, strokeThick = 2 })
	W.text(panel, "PocketLabel", UDim2.new(0, P.LEFT + S + G + 14, 0, y2), UDim2.new(0, 4 * S, 0, 22), "POCKETS", { font = T.label, size = 15, color = T.gold, alignX = E.Enum.TextXAlignment.Left, z = 24, strokeThick = 2 })
	refs.hand = tile(panel, "Hand", P.LEFT, y2 + 24, S)
	for s = 1, Cargo.HOLDERS.Pocket.slots do
		refs.pocket[s] = tile(panel, "Pocket" .. s, P.LEFT + S + G + 14 + (s - 1) * (S * 0.8 + 8), y2 + 24 + S * 0.1, math.floor(S * 0.8))
	end
	refs.hint = W.text(panel, "Hint", UDim2.new(0.5, 0, 1, -10), UDim2.new(1, -40, 0, 24), if touch then "Tap a thing to move it across" else "Click a thing to move it across  ·  B closes", { font = T.body, size = 16, color = T.muted, alignX = E.Enum.TextXAlignment.Center, anchor = V2(0.5, 1), z = 24, stroke = false })
	return refs
end

local function shortName(id)
	local it = Items.BY_ID[id]
	local n = it and it.name or id
	if #n <= 10 then
		return n
	end
	return (string.match(n, "^(%S+)") or n)
end

local function clear(t, dim)
	t.button.Visible = true
	t.button.Size = UDim2.new(0, t.size, 0, t.size)
	W.slotPaint(t.button, t.strip, nil)
	t.button.BackgroundTransparency = if dim then 0.5 else 0
	t.label.Text = ""
	t.kg.Text = ""
	t.ring.Color = T.brass
	t.ring.Thickness = 2
end

local function show(t, id, icons)
	local it = Items.BY_ID[id]
	W.slotPaint(t.button, t.strip, it.group)
	t.ring.Color = T.GROUP[it.group] and T.GROUP[it.group]:Lerp(E.Color3.new(1, 1, 1), 0.35) or T.brass
	t.ring.Thickness = 3
	t.label.Text = shortName(id)
	t.kg.Text = tostring(it.kg) .. "kg"
	if it.group == "Relic" then
		t.ring.Color = T.gold
		t.ring.Thickness = 3
	end
end

-- state: camel = { items, reach, missing }, hand = { id }, pocket = { ids }, icons = bool
-- refs.map[button] = { kind, index } of the thing in that tile (nil = empty)
function BagPanel.fill(refs, state)
	local P = BagPanel
	local camel = state.camel or { items = {}, reach = false }
	local items = camel.items
	local h = Cargo.HOLDERS.Camel
	local kg = Cargo.kg(items)
	refs.fill.Size = UDim2.new(math.clamp(kg / (h.limit * Cargo.OVERLOAD), 0, 1), 0, 1, 0)
	local ratio = kg / h.limit
	refs.fill.BackgroundColor3 = if ratio <= 0.5 then T.green elseif ratio <= 1 then T.stamina else T.health
	refs.info.Text = string.format("%d / %d kg  ·  %s", kg, h.limit, Cargo.speedText(kg, h.limit))
	refs.far.Visible = not camel.reach
	table.clear(refs.map)

	local slotOf = Cargo.layout("Camel", items)
	for _, t in refs.camel do
		clear(t, not camel.reach)
	end
	for i, id in items do
		local s = slotOf[i]
		local t = s and refs.camel[s]
		if t then
			if Cargo.size("Camel", id) == 2 and refs.camel[s + 1] then
				t.button.Size = UDim2.new(0, 2 * P.TILE + P.GAP, 0, P.TILE)
				refs.camel[s + 1].button.Visible = false
			end
			show(t, id, state.icons)
			refs.map[t.button] = { kind = "Camel", index = i, id = id }
		end
	end
	refs.camelSlot = slotOf

	clear(refs.hand, false)
	local held = state.hand and state.hand[1]
	if held then
		show(refs.hand, held, state.icons)
		refs.map[refs.hand.button] = { kind = "Hand", index = 1, id = held }
	end
	for s, t in refs.pocket do
		clear(t, false)
		local id = state.pocket and state.pocket[s]
		if id then
			show(t, id, state.icons)
			refs.map[t.button] = { kind = "Pocket", index = s, id = id }
		end
	end
end

-- where a tapped thing goes: from the camel to the hand (or a pocket if the hand is busy), from you to the camel
function BagPanel.target(entry, state)
	if not entry then
		return nil
	end
	if entry.kind == "Camel" then
		local it = Items.BY_ID[entry.id]
		if #(state.hand or {}) == 0 then
			return "Hand"
		elseif it and it.small and Cargo.canAdd("Pocket", state.pocket or {}, entry.id) then
			return "Pocket"
		end
		return "Hand"
	end
	return "Camel"
end

return BagPanel
