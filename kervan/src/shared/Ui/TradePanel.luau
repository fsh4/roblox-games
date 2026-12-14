local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

-- the oasis trader's window: one walnut panel on the right, title + purse + close in the header, SELL / BUY
-- tabs, a scrolling list of rows (picture, name, where it is, price, one button), and under the SELL list a
-- wide SELL ALL GOODS button. Rows are made once and reused; fill() shows the server's latest state.
local TradePanel = {}

TradePanel.W = 560
TradePanel.H = 500
TradePanel.HEAD_H = 66
TradePanel.ROW = 64
TradePanel.ROWS = 24
TradePanel.FROM = { Carry = "in your arms", Bag = "in your bag", Camel = "on your camel" }

local function button(parent, name, pos, size, text, color, textSize, z, anchor)
	local b = W.button(parent, name, pos, size, color, { corner = 10, z = z, anchor = anchor })
	local l = W.text(b, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), text, { font = T.title, size = textSize, alignX = E.Enum.TextXAlignment.Center, z = z + 2 })
	return b, l
end

local function row(list, i, touch)
	local P = TradePanel
	local r = W.box(list, "Row" .. i, UDim2.new(0, 0, 0, (i - 1) * (P.ROW + 6)), UDim2.new(1, -10, 0, P.ROW), T.content, { corner = 10, z = 24 })
	W.stroke(r, T.ink, 2)
	local pic = W.box(r, "Pic", UDim2.new(0, 6, 0.5, 0), UDim2.new(0, 52, 0, 52), T.panelBottom, { anchor = V2(0, 0.5), corner = 8, z = 25 })
	local name = W.text(r, "Name", UDim2.new(0, 68, 0, 6), UDim2.new(0, 250, 0, 28), "", { font = T.title, size = 22, z = 25 })
	local from = W.text(r, "From", UDim2.new(0, 68, 0, 33), UDim2.new(0, 250, 0, 22), "", { font = T.body, size = 16, color = T.muted, z = 25, stroke = false })
	W.image(r, "Coin", "silver", UDim2.new(1, -196, 0.5, 0), UDim2.new(0, 26, 0, 26), { anchor = V2(0, 0.5), z = 25 })
	local price = W.text(r, "Price", UDim2.new(1, -166, 0.5, 0), UDim2.new(0, 56, 0, 30), "0", { font = T.num, size = 24, anchor = V2(0, 0.5), z = 25 })
	local act, actLabel = button(r, "Act", UDim2.new(1, -8, 0.5, 0), UDim2.new(0, 96, 0, touch and 50 or 44), "SELL", T.green, 22, 26, V2(1, 0.5))
	return { frame = r, pic = pic, name = name, from = from, price = price, act = act, actLabel = actLabel }
end

function TradePanel.build(parent, touch)
	local P = TradePanel
	local refs = { rows = {} }
	local panel = W.wood(parent, "Trade", UDim2.new(1, -36, 0.5, 0), UDim2.new(0, P.W, 0, P.H), { anchor = V2(1, 0.5), corner = 12, z = 21, top = T.panelTop, bottom = T.panelBottom })
	refs.panel = panel
	refs.title = W.text(panel, "Title", UDim2.new(0, 22, 0, 6), UDim2.new(0, 300, 0, 56), "Trader", { font = T.title, size = 36, strokeThick = 3.5, z = 24 })
	local purse, purseText = W.plaque(panel, "Purse", UDim2.new(1, -78, 0, 8), 120, "silver", "0", T.cream, false, 24)
	purse.AnchorPoint = V2(1, 0)
	refs.purse = purseText
	refs.close = W.close(panel, "Close", UDim2.new(1, -60, 0, 12), 44, 30)
	refs.tabSell = W.tab(panel, "TabSell", UDim2.new(0, 16, 0, P.HEAD_H), "SELL", true, 23)
	refs.tabBuy = W.tab(panel, "TabBuy", UDim2.new(0, 196, 0, P.HEAD_H), "BUY", false, 23)
	local area = W.box(panel, "Area", UDim2.new(0, 12, 0, P.HEAD_H + 50), UDim2.new(1, -24, 1, -(P.HEAD_H + 50) - 80), T.panelBottom, { corner = 10, z = 22 })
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
	refs.empty = W.text(area, "Empty", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(1, -40, 0, 60), "", { font = T.body, size = 20, color = T.muted, alignX = E.Enum.TextXAlignment.Center, anchor = V2(0.5, 0.5), z = 24, wrap = true, stroke = false })
	refs.note = W.text(panel, "Note", UDim2.new(0, 22, 1, -46), UDim2.new(0, 250, 0, 40), "", { font = T.body, size = 16, color = T.muted, z = 24, wrap = true, stroke = false })
	refs.all, refs.allLabel = button(panel, "SellAll", UDim2.new(1, -16, 1, -14), UDim2.new(0, 250, 0, touch and 58 or 52), "SELL ALL GOODS", T.green, 24, 24, V2(1, 1))
	return refs
end

-- state: the server's TradeService.state; tab: "sell" | "buy"; name(id) -> item name; icon(frame, id) draws it.
-- Returns the rows shown, each { kind, from, index, id, price } for the buttons.
function TradePanel.fill(refs, state, tab, name, icon, goodsTotal)
	local P = TradePanel
	W.setTab(refs.tabSell, tab == "sell")
	W.setTab(refs.tabBuy, tab == "buy")
	refs.title.Text = state.title or "Trader"
	refs.purse.Text = tostring(state.silver or 0)
	local entries = if tab == "sell" then state.sell or {} else state.buy or {}
	local shown = {}
	for i = 1, P.ROWS do
		local r = refs.rows[i]
		local e = entries[i]
		r.frame.Visible = e ~= nil
		if e then
			r.name.Text = name(e.id)
			icon(r.pic, e.id)
			r.price.Text = tostring(e.price)
			if tab == "sell" then
				r.from.Text = P.FROM[e.from] or ""
				r.actLabel.Text = "SELL"
				r.act.BackgroundColor3 = T.green
				r.price.TextColor3 = T.gold
			else
				local can = (state.silver or 0) >= e.price
				r.from.Text = ""
				r.actLabel.Text = if can then "BUY" else "NEED"
				r.act.BackgroundColor3 = if can then T.indigo else T.brass
				r.price.TextColor3 = if can then T.cream else T.health
			end
			shown[i] = { kind = tab, from = e.from, index = e.index, id = e.id, price = e.price }
		end
	end
	refs.list.CanvasSize = UDim2.new(0, 0, 0, math.min(#entries, P.ROWS) * (P.ROW + 6))
	refs.empty.Text = if #entries > 0 then "" elseif tab == "sell" then "Nothing to sell. Bring your camel close to sell its load." else ""
	refs.all.Visible = tab == "sell"
	refs.allLabel.Text = if (goodsTotal or 0) > 0 then "SELL ALL GOODS  " .. goodsTotal else "SELL ALL GOODS"
	refs.all.BackgroundTransparency = if (goodsTotal or 0) > 0 then 0 else 0.45
	refs.note.Text = if tab == "sell" then (if state.camel then "The city pays more. Sell here to be safe." else "Your camel is not here: only what you carry.") else "Feed and water keep your camel going."
	return shown
end

return TradePanel
