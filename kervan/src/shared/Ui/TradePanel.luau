local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")
local ItemInfo = require(if script then script.Parent.Parent.ItemInfo else "../ItemInfo")

local UDim2 = E.UDim2
local V2 = E.Vector2.new
local Left = E.Enum.TextXAlignment.Left
local Center = E.Enum.TextXAlignment.Center

-- the oasis trader's window. Header: title, purse, close. Under it SELL / BUY tabs. Left: a scrolling list of
-- compact rows (picture, name, a coloured kind tag, one line of where it is or what it does, price, one quick
-- button). Right: a card for the chosen row that says in full what the thing does for you and your camel, what
-- it weighs, what it costs, with one big button. A receipt line under the card says what just happened.
local TradePanel = {}

TradePanel.W = 820
TradePanel.H = 520
TradePanel.HEAD_H = 66
TradePanel.CARD_W = 290
TradePanel.ROW = 62
TradePanel.GAP = 6
TradePanel.ROWS = 24
TradePanel.FROM = { Carry = "in your arms", Bag = "in your bag", Camel = "on your camel" }
TradePanel.SELECTED = T.gold

local function button(parent, name, pos, size, text, color, textSize, z, anchor)
	local b = W.button(parent, name, pos, size, color, { corner = 10, z = z, anchor = anchor })
	local l = W.text(b, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), text, { font = T.title, size = textSize, alignX = Center, z = z + 2 })
	return b, l
end

local function tag(parent, name, pos, z, w, h)
	local chip = W.box(parent, name, pos, UDim2.new(0, w, 0, h), T.ink, { corner = h // 2, z = z })
	local l = W.text(chip, "Text", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "", { font = T.title, size = h - 7, z = z + 1, stroke = false, alignX = Center })
	return chip, l
end

local function paint(chip, label, info)
	chip.BackgroundColor3 = info.tagColor:Lerp(T.ink, 0.55)
	label.Text = info.tagText
	label.TextColor3 = info.tagColor:Lerp(E.Color3.new(1, 1, 1), 0.25)
end

local function row(list, i, touch)
	local P = TradePanel
	local r = W.box(list, "Row" .. i, UDim2.new(0, 3, 0, 3 + (i - 1) * (P.ROW + P.GAP)), UDim2.new(1, -14, 0, P.ROW), T.content, { corner = 10, z = 24, button = true })
	local edge = W.stroke(r, T.ink, 2)
	local pic = W.box(r, "Pic", UDim2.new(0, 6, 0.5, 0), UDim2.new(0, 50, 0, 50), T.panelBottom, { anchor = V2(0, 0.5), corner = 8, z = 25 })
	local name = W.text(r, "Name", UDim2.new(0, 66, 0, 5), UDim2.new(1, -250, 0, 26), "", { font = T.title, size = 21, z = 25 })
	name.TextTruncate = E.Enum.TextTruncate.AtEnd
	local chip, chipText = tag(r, "Tag", UDim2.new(0, 66, 0, 35), 25, 64, 20)
	local from = W.text(r, "From", UDim2.new(0, 138, 0, 33), UDim2.new(1, -322, 0, 22), "", { font = T.body, size = 15, color = T.sub, z = 25, stroke = false })
	from.TextTruncate = E.Enum.TextTruncate.AtEnd
	W.image(r, "Coin", "silver", UDim2.new(1, -164, 0.5, 0), UDim2.new(0, 22, 0, 22), { anchor = V2(0, 0.5), z = 25 })
	local price = W.text(r, "Price", UDim2.new(1, -138, 0.5, 0), UDim2.new(0, 44, 0, 28), "0", { font = T.num, size = 22, anchor = V2(0, 0.5), z = 25 })
	local act, actLabel = button(r, "Act", UDim2.new(1, -6, 0.5, 0), UDim2.new(0, 86, 0, touch and 48 or 42), "SELL", T.green, 20, 26, V2(1, 0.5))
	return { frame = r, edge = edge, pic = pic, name = name, tag = chip, tagText = chipText, from = from, price = price, act = act, actLabel = actLabel }
end

local function card(panel, touch)
	local P = TradePanel
	local c = {}
	local f = W.box(panel, "Card", UDim2.new(1, -12, 0, P.HEAD_H + 50), UDim2.new(0, P.CARD_W, 1, -(P.HEAD_H + 50) - 12), T.content, { anchor = V2(1, 0), corner = 12, z = 22 })
	W.stroke(f, T.ink, 2)
	c.frame = f
	local well = W.box(f, "Well", UDim2.new(0.5, 0, 0, 12), UDim2.new(1, -24, 0, 112), T.panelBottom, { anchor = V2(0.5, 0), corner = 10, z = 23 })
	c.pic = W.box(well, "Pic", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, 100, 0, 100), T.panelBottom, { anchor = V2(0.5, 0.5), tr = 1, z = 24 })
	c.name = W.text(f, "Name", UDim2.new(0, 14, 0, 130), UDim2.new(1, -28, 0, 30), "", { font = T.title, size = 26, z = 24 })
	c.name.TextTruncate = E.Enum.TextTruncate.AtEnd
	c.tag, c.tagText = tag(f, "Tag", UDim2.new(0, 14, 0, 164), 24, 84, 24)
	c.you = W.text(f, "You", UDim2.new(0, 14, 0, 194), UDim2.new(1, -28, 0, 44), "", { font = T.body, size = 17, color = T.cream, z = 24, wrap = true, stroke = false })
	c.you.TextYAlignment = E.Enum.TextYAlignment.Top
	c.camel = W.text(f, "Camel", UDim2.new(0, 14, 0, 240), UDim2.new(1, -28, 0, 20), "", { font = T.body, size = 16, color = T.saffronTop, z = 24, stroke = false })
	c.weight = W.text(f, "Weight", UDim2.new(0, 14, 0, 262), UDim2.new(1, -28, 0, 20), "", { font = T.body, size = 15, color = T.muted, z = 24, stroke = false })
	local bh = touch and 58 or 52
	c.act, c.actLabel = button(f, "Act", UDim2.new(0.5, 0, 1, -12), UDim2.new(1, -24, 0, bh), "SELL", T.green, 24, 26, V2(0.5, 1))
	W.image(c.act, "Coin", "silver", UDim2.new(1, -70, 0.5, 0), UDim2.new(0, 24, 0, 24), { anchor = V2(0, 0.5), z = 29 })
	c.price = W.text(c.act, "Price", UDim2.new(1, -42, 0.5, 0), UDim2.new(0, 36, 1, 0), "0", { font = T.num, size = 24, anchor = V2(0, 0.5), z = 29 })
	c.receipt = W.text(f, "Receipt", UDim2.new(0, 14, 1, -(bh + 42)), UDim2.new(1, -28, 0, 26), "", { font = T.body, size = 16, color = T.green, z = 24, alignX = Center, stroke = false })
	c.receipt.TextTruncate = E.Enum.TextTruncate.AtEnd
	return c
end

function TradePanel.build(parent, touch)
	local P = TradePanel
	local refs = { rows = {} }
	local panel = W.wood(parent, "Trade", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, P.W, 0, P.H), { anchor = V2(0.5, 0.5), corner = 12, z = 21, top = T.panelTop, bottom = T.panelBottom })
	refs.panel = panel
	refs.title = W.text(panel, "Title", UDim2.new(0, 22, 0, 6), UDim2.new(0, 360, 0, 56), "Trader", { font = T.title, size = 36, strokeThick = 3.5, z = 24 })
	refs.line = W.text(panel, "Line", UDim2.new(0, 384, 0, P.HEAD_H + 4), UDim2.new(1, -404, 0, 40), "", { font = T.body, size = 15, wrap = true, color = T.GROUP.Rare or T.cream, z = 24, stroke = false, alignX = Left })
	local purse, purseText = W.plaque(panel, "Purse", UDim2.new(1, -78, 0, 8), 120, "silver", "0", T.cream, false, 24)
	purse.AnchorPoint = V2(1, 0)
	refs.purse = purseText
	refs.close = W.close(panel, "Close", UDim2.new(1, -60, 0, 12), 44, 30)
	refs.tabSell = W.tab(panel, "TabSell", UDim2.new(0, 16, 0, P.HEAD_H), "SELL", true, 23)
	refs.tabBuy = W.tab(panel, "TabBuy", UDim2.new(0, 196, 0, P.HEAD_H), "BUY", false, 23)
	local footH = touch and 70 or 64
	local area = W.box(panel, "Area", UDim2.new(0, 12, 0, P.HEAD_H + 50), UDim2.new(1, -(P.CARD_W + 36), 1, -(P.HEAD_H + 50) - footH - 8), T.panelBottom, { corner = 10, z = 22 })
	W.stroke(area, T.ink, 2)
	local list = W.new("ScrollingFrame", {
		Name = "List",
		Position = UDim2.new(0, 8, 0, 8),
		Size = UDim2.new(1, -16, 1, -16),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = T.brass,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		ScrollingDirection = E.Enum.ScrollingDirection.Y,
		ZIndex = 23,
	}, area)
	refs.list = list
	for i = 1, P.ROWS do
		refs.rows[i] = row(list, i, touch)
		refs.rows[i].frame.Visible = false
	end
	refs.empty = W.text(area, "Empty", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(1, -40, 0, 60), "", { font = T.body, size = 20, color = T.muted, alignX = Center, anchor = V2(0.5, 0.5), z = 24, wrap = true, stroke = false })
	local footY = -(footH - 2)
	refs.note = W.text(panel, "Note", UDim2.new(0, 22, 1, footY), UDim2.new(0, 210, 0, footH - 16), "", { font = T.body, size = 15, color = T.muted, z = 24, wrap = true, stroke = false, alignX = Left })
	refs.all, refs.allLabel = button(panel, "SellAll", UDim2.new(1, -(P.CARD_W + 24), 1, -10), UDim2.new(0, 250, 0, footH - 14), "SELL ALL GOODS", T.green, 20, 24, V2(1, 1))
	refs.card = card(panel, touch)
	return refs
end

local function costColor(tab, can)
	if tab == "sell" then
		return T.gold
	end
	return if can then T.cream else T.health
end

-- fills the card for one shown entry (or blanks it)
function TradePanel.detail(refs, e, state, name, icon)
	local c = refs.card
	c.frame.Visible = e ~= nil
	if not e then
		return
	end
	local info = ItemInfo.get(e.id)
	c.name.Text = name(e.id)
	icon(c.pic, e.id)
	paint(c.tag, c.tagText, info)
	c.you.Text = info.you or ""
	c.camel.Text = info.camel or ""
	c.weight.Text = info.weight
	c.weight.Position = UDim2.new(0, 14, 0, if info.camel then 262 else 240)
	c.price.Text = tostring(e.price)
	if e.kind == "sell" then
		c.actLabel.Text = "SELL"
		c.act.BackgroundColor3 = T.green
		c.price.TextColor3 = T.cream
	else
		local can = (state.silver or 0) >= e.price
		c.actLabel.Text = if can then "BUY" else "NOT ENOUGH"
		c.act.BackgroundColor3 = if can then T.indigo else T.brass
		c.price.TextColor3 = if can then T.cream else T.health
	end
	c.actLabel.Size = UDim2.new(1, -70, 1, 0)
end

-- state: the server's TradeService.state; tab: "sell" | "buy"; name(id) -> item name; icon(frame, id) draws it;
-- sel: the chosen row (kept in range). Returns the rows shown, each { kind, from, index, id, price }, and the
-- row the card shows.
function TradePanel.fill(refs, state, tab, name, icon, goodsTotal, sel)
	local P = TradePanel
	W.setTab(refs.tabSell, tab == "sell")
	W.setTab(refs.tabBuy, tab == "buy")
	refs.title.Text = state.title or "Trader"
	refs.line.Text = state.line or ""
	refs.purse.Text = tostring(state.silver or 0)
	local entries = if tab == "sell" then state.sell or {} else state.buy or {}
	local count = math.min(#entries, P.ROWS)
	local pick = if count == 0 then 0 else math.clamp(sel or 1, 1, count)
	local shown = {}
	for i = 1, P.ROWS do
		local r = refs.rows[i]
		local e = entries[i]
		r.frame.Visible = e ~= nil
		if e then
			local info = ItemInfo.get(e.id)
			r.name.Text = name(e.id)
			icon(r.pic, e.id)
			paint(r.tag, r.tagText, info)
			r.price.Text = tostring(e.price)
			local can = tab == "sell" or (state.silver or 0) >= e.price
			r.price.TextColor3 = costColor(tab, can)
			if tab == "sell" then
				r.from.Text = P.FROM[e.from] or ""
				r.actLabel.Text = "SELL"
				r.act.BackgroundColor3 = T.green
			else
				r.from.Text = info.camel or info.you or ""
				r.actLabel.Text = if can then "BUY" else "NEED"
				r.act.BackgroundColor3 = if can then T.indigo else T.brass
			end
			local on = i == pick
			r.frame.BackgroundColor3 = if on then T.content:Lerp(T.gold, 0.12) else T.content
			r.edge.Color = if on then P.SELECTED else T.ink
			r.edge.Thickness = if on then 3 else 2
			shown[i] = { kind = tab, from = e.from, index = e.index, id = e.id, price = e.price }
		end
	end
	refs.list.CanvasSize = UDim2.new(0, 0, 0, 6 + count * (P.ROW + P.GAP))
	refs.empty.Text = if #entries > 0 then "" elseif tab == "sell" then (if state.goodsOnly then "He buys only trade goods and relics. Bring your camel close to sell its load." else "Nothing to sell. Bring your camel close to sell its load.") else "This trader has nothing left."
	refs.all.Visible = tab == "sell"
	refs.allLabel.Text = if (goodsTotal or 0) > 0 then "SELL ALL GOODS  " .. goodsTotal else "SELL ALL GOODS"
	refs.all.BackgroundTransparency = if (goodsTotal or 0) > 0 then 0 else 0.45
	refs.note.Text = if tab == "sell" then (if state.goodsOnly then "He pays more than the city for goods." elseif state.camel then "The city pays more. Sell here to be safe." else "Your camel is not here: only what you carry.") else "Tap a row to see what it does."
	TradePanel.detail(refs, shown[pick], state, name, icon)
	return shown, pick
end

-- one line under the card: what just happened
function TradePanel.receipt(refs, text, good)
	if not refs then
		return
	end
	refs.card.receipt.Text = text or ""
	refs.card.receipt.TextColor3 = if good == false then T.health else T.green
end

return TradePanel
