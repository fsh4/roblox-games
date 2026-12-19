local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

-- the merchant's window, built like Settings: one walnut panel on the right (the merchant stays in view on the
-- left), title + purse + close in the header, the goods as picture tiles (price under each, how many you
-- carry in the corner), and under them the chosen item's name, use and the BUY button
local ShopPanel = {}

ShopPanel.W = 600
ShopPanel.H = 486
ShopPanel.HEAD_H = 66
ShopPanel.TILE = 116
ShopPanel.GAP = 12
ShopPanel.COLS = 4
ShopPanel.TABS = { "Supplies", "Classes", "Camels" }
ShopPanel.SHARE = { phone = 0.5, tablet = 0.42 } -- on touch screens the window takes at most this much of the width, so the stage stays in view

-- the UIScale of the shop layer: the HUD's scale, held down on touch screens to SHARE of the width (phones a little
-- more, so the text stays readable)
function ShopPanel.scale(hud: number, width: number, height: number, touch: boolean): number
	if not touch then
		return hud
	end
	local t = math.clamp((math.min(width, height) - 420) / 300, 0, 1)
	local share = ShopPanel.SHARE.phone + (ShopPanel.SHARE.tablet - ShopPanel.SHARE.phone) * t
	return math.min(hud, share * width / (ShopPanel.W + 36))
end

local function button(parent, name, pos, w, h, text, color, size, z)
	local b = W.box(parent, name, pos, UDim2.new(0, w, 0, h), color, { anchor = V2(1, 1), corner = 12, z = z, button = true })
	W.gradient(b, color, color:Lerp(T.ink, 0.25), 90)
	W.stroke(b, T.ink, W.OUTLINE)
	W.trim(b, 3, 9, z + 1, T.brassLight)
	local l = W.text(b, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), text, { font = T.title, size = size, alignX = E.Enum.TextXAlignment.Center, z = z + 2, rich = true })
	return b, l
end

local function tile(parent, i, item, x, y)
	local S = ShopPanel.TILE
	local b = W.box(parent, "Tile" .. i, UDim2.new(0, x, 0, y), UDim2.new(0, S, 0, S), T.content, { corner = 10, z = 24, button = true })
	W.gradient(b, T.content, T.content:Lerp(T.ink, 0.35), 90)
	local stroke = W.stroke(b, T.ink, W.OUTLINE)
	local ring = W.trim(b, 3, 7, 25, T.brass)
	local icon = W.image(b, "Icon", "item_" .. item.id, UDim2.new(0.5, 0, 0, 6), UDim2.new(0, 78, 0, 78), { anchor = V2(0.5, 0), z = 26 })
	W.image(b, "Coin", "silver", UDim2.new(0.5, -30, 1, -30), UDim2.new(0, 26, 0, 26), { z = 26 })
	local price = W.text(b, "Price", UDim2.new(0.5, -2, 1, -31), UDim2.new(0, 50, 0, 28), tostring(item.price), { font = T.num, size = 22, z = 27, strokeThick = 2.5 })
	local badge = W.box(b, "Have", UDim2.new(1, -6, 0, 6), UDim2.new(0, 30, 0, 24), T.indigo, { anchor = V2(1, 0), corner = 8, z = 28 })
	W.stroke(badge, T.ink, 2)
	local have = W.text(badge, "N", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "0", { font = T.num, size = 16, alignX = E.Enum.TextXAlignment.Center, z = 29, strokeThick = 2 })
	return { button = b, ring = ring:FindFirstChildOfClass("UIStroke"), outline = stroke, icon = icon, price = price, badge = badge, have = have }
end

ShopPanel.bigButton = button

-- items: Shop.ITEMS (id, name, text, price)
function ShopPanel.build(parent, touch, items)
	local P = ShopPanel
	local refs = { tiles = {} }
	local panel = W.wood(parent, "Shop", UDim2.new(1, -36, 0.5, 0), UDim2.new(0, P.W, 0, P.H), { anchor = V2(1, 0.5), corner = 12, z = 21, top = T.panelTop, bottom = T.panelBottom })
	refs.panel = panel
	refs.tabs = {}
	local tx = 16
	for _, name in ShopPanel.TABS do
		local w = if name == "Supplies" then 112 else 100
		local b = W.box(panel, "Tab" .. name, UDim2.new(0, tx, 0, 12), UDim2.new(0, w, 0, 42), T.tabOff, { corner = 10, z = 24, button = true })
		local st = W.stroke(b, T.ink, W.OUTLINE)
		local l = W.text(b, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), string.upper(name), { font = T.title, size = 19, alignX = E.Enum.TextXAlignment.Center, z = 26, strokeThick = 2 })
		refs.tabs[name] = { button = b, label = l, stroke = st }
		tx += w + 6
	end
	local purse, purseText = W.plaque(panel, "Purse", UDim2.new(1, -78, 0, 8), 120, "silver", "0", T.cream, false, 24)
	purse.AnchorPoint = V2(1, 0)
	refs.purse = purseText
	refs.close = W.close(panel, "Close", UDim2.new(1, -60, 0, 12), 44, 30)
	W.box(panel, "Rule", UDim2.new(0, 16, 0, P.HEAD_H - 2), UDim2.new(1, -32, 0, 3), T.brass, { z = 23 })

	local area = W.box(panel, "SupplyArea", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), T.ink, { tr = 1, z = 22 })
	refs.supply = area
	local gx = (P.W - (P.COLS * P.TILE + (P.COLS - 1) * P.GAP)) / 2
	local gy = P.HEAD_H + 14
	for i, item in items do
		local c = (i - 1) % P.COLS
		local r = (i - 1) // P.COLS
		local inRow = math.min(P.COLS, #items - r * P.COLS)
		local ox = (P.COLS - inRow) * (P.TILE + P.GAP) / 2
		refs.tiles[i] = tile(area, i, item, gx + ox + c * (P.TILE + P.GAP), gy + r * (P.TILE + P.GAP))
	end

	local dy = gy + 2 * P.TILE + P.GAP + 12
	W.box(area, "Rule2", UDim2.new(0, 16, 0, dy - 7), UDim2.new(1, -32, 0, 2), T.brass, { tr = 0.5, z = 23 })
	refs.title = W.text(area, "ItemName", UDim2.new(0, gx, 0, dy), UDim2.new(0, 300, 0, 40), "", { font = T.title, size = 32, color = T.gold, z = 24 })
	refs.desc = W.text(area, "Desc", UDim2.new(0, gx, 0, dy + 40), UDim2.new(0, 290, 0, 50), "", { font = T.body, size = 18, color = T.sub, z = 24, stroke = false })
	refs.desc.TextWrapped = true
	refs.desc.TextYAlignment = E.Enum.TextYAlignment.Top
	refs.owned = W.text(area, "Owned", UDim2.new(1, -gx, 0, dy + 4), UDim2.new(0, 170, 0, 26), "", { font = T.label, size = 17, color = T.muted, alignX = E.Enum.TextXAlignment.Right, anchor = V2(1, 0), z = 24 })
	refs.buy, refs.buyLabel = button(area, "Buy", UDim2.new(1, -gx, 1, -18), 186, touch and 66 or 58, "BUY", T.green, touch and 32 or 30, 24)
	return refs
end

-- the open tab: gold and lit; the others dark
function ShopPanel.setTab(refs, name)
	for n, t in refs.tabs do
		local on = n == name
		t.button.BackgroundColor3 = if on then T.content else T.tabOff
		t.stroke.Color = if on then T.gold else T.ink
		t.label.TextColor3 = if on then T.gold else T.sub
	end
	refs.supply.Visible = name == "Supplies"
end

-- the merchant's words: one dark pill near the bottom of the screen, his name in gold, the words in cream
-- (outside the scene it fades in and out under the middle; in the scene it sits under him, left of the panel)
function ShopPanel.subtitle(parent, touch)
	local pill = W.box(parent, "Subtitle", UDim2.new(0.5, 0, 1, touch and -150 or -120), UDim2.new(0, 10, 0, touch and 46 or 40), T.ink, { anchor = V2(0.5, 1), corner = 20, tr = 0.25, z = 3 })
	pill.AutomaticSize = E.Enum.AutomaticSize.XY
	W.stroke(pill, T.brass, 1.5, 0.35)
	local pad = W.new("UIPadding", { PaddingLeft = E.UDim.new(0, 18), PaddingRight = E.UDim.new(0, 18), PaddingTop = E.UDim.new(0, 8), PaddingBottom = E.UDim.new(0, 8) }, pill)
	local text = W.text(pill, "Text", UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 0, touch and 30 or 24), "", { font = T.body, size = touch and 22 or 20, z = 4, rich = true, stroke = false })
	text.AutomaticSize = E.Enum.AutomaticSize.XY
	text.TextWrapped = true
	text.TextXAlignment = E.Enum.TextXAlignment.Left
	-- the line wraps inside this width (the free part of the screen left of the shop panel)
	local max = W.new("UISizeConstraint", { MaxSize = E.Vector2.new(4000, 4000) }, text)
	pill.Visible = false
	return { pill = pill, text = text, pad = pad, max = max }
end

function ShopPanel.subtitleText(name, line)
	return string.format('<font color="#FFCC40">%s:</font>  %s', name, line)
end

-- refresh every tile and the chosen item; have(id) -> how many the player carries. Returns whether BUY works.
function ShopPanel.fill(refs, items, index, have, max, silver)
	for i, item in items do
		local t = refs.tiles[i]
		local n = have(item.id)
		local on = i == index
		t.ring.Color = if on then T.gold else T.brass
		t.ring.Thickness = if on then 4 else 2.5
		t.outline.Color = if on then T.gold else T.ink
		t.badge.Visible = n > 0
		t.have.Text = tostring(n)
		t.price.TextColor3 = if silver >= item.price then T.cream else T.health
		t.icon.ImageTransparency = if n >= max then 0.45 else 0
	end
	local item = items[index]
	local n = have(item.id)
	refs.title.Text = item.name
	refs.desc.Text = item.text
	refs.owned.Text = string.format("You have %d/%d", n, max)
	refs.purse.Text = tostring(silver)
	local can = n < max and silver >= item.price
	refs.buyLabel.Text = if n >= max then "FULL" elseif silver < item.price then "NEED " .. item.price else "BUY  " .. item.price
	refs.buy.BackgroundTransparency = if can then 0 else 0.4
	return can
end

return ShopPanel
