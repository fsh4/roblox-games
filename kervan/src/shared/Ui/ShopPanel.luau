local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

-- the merchant scene: speech box at the bottom (his name + the line he is saying), the action buttons under
-- it, and in shop mode an item card on the right (name, use, price, how many you carry)
local ShopPanel = {}

local function button(parent, name, pos, w, h, text, color, size)
	local b = W.box(parent, name, pos, UDim2.new(0, w, 0, h), color, { anchor = V2(0.5, 0), corner = 12, z = 6, button = true })
	W.gradient(b, color, color:Lerp(T.ink, 0.25), 90)
	W.stroke(b, T.ink, W.OUTLINE)
	W.trim(b, 3, 9, 7, T.brassLight)
	local l = W.text(b, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), text, { font = T.title, size = size, alignX = E.Enum.TextXAlignment.Center, z = 8, rich = true })
	return b, l
end

function ShopPanel.build(parent, touch)
	local bw = touch and 640 or 600
	local bh = touch and 132 or 118
	local bH = touch and 74 or 56
	local gap = 12
	local root = W.box(parent, "ShopScene", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), T.ink, { tr = 1, z = 4 })

	-- speech box
	local speech = W.wood(root, "Speech", UDim2.new(0.5, 0, 1, -(18 + bH + gap)), UDim2.new(0, bw, 0, bh), { anchor = V2(0.5, 1), corner = 14, z = 5 })
	local tag = W.box(speech, "NameTag", UDim2.new(0, 22, 0, -20), UDim2.new(0, 270, 0, 40), T.madder, { corner = 10, z = 8 })
	W.gradient(tag, T.madder, T.madderDark, 90)
	W.stroke(tag, T.ink, 3)
	local name = W.text(tag, "Name", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "Yusuf the Merchant", { font = T.title, size = 26, alignX = E.Enum.TextXAlignment.Center, color = T.gold, z = 9 })
	local line = W.text(speech, "Line", UDim2.new(0, 26, 0, 24), UDim2.new(1, -52, 1, -34), "", { font = T.body, size = touch and 26 or 23, z = 7 })
	line.TextWrapped = true
	line.TextYAlignment = E.Enum.TextYAlignment.Top

	-- talk buttons
	local row = UDim2.new(0.5, 0, 1, -(14 + bH))
	local talk = W.box(root, "TalkButtons", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), T.ink, { tr = 1, z = 5 })
	local shopB = button(talk, "Shop", row + UDim2.new(0, -(touch and 120 or 100), 0, 0), touch and 220 or 180, bH, "SHOP", T.green, touch and 34 or 30)
	local leaveB = button(talk, "Leave", row + UDim2.new(0, touch and 120 or 100, 0, 0), touch and 220 or 180, bH, "LEAVE", T.madder, touch and 34 or 30)

	-- browse buttons
	local browse = W.box(root, "BrowseButtons", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), T.ink, { tr = 1, z = 5 })
	browse.Visible = false
	local aw = touch and 84 or 64
	local buyW = touch and 250 or 220
	local backW = touch and 160 or 140
	local bx = (backW + 2 * gap) / 2
	local prevB = button(browse, "Prev", row + UDim2.new(0, bx - (buyW / 2 + gap + aw / 2), 0, 0), aw, bH, "&lt;", T.indigo, touch and 40 or 34)
	local buyB, buyL = button(browse, "Buy", row + UDim2.new(0, bx, 0, 0), buyW, bH, "BUY", T.green, touch and 32 or 28)
	local nextB = button(browse, "Next", row + UDim2.new(0, bx + buyW / 2 + gap + aw / 2, 0, 0), aw, bH, "&gt;", T.indigo, touch and 40 or 34)
	local backB = button(browse, "Back", row + UDim2.new(0, bx - (buyW / 2 + gap + aw + 2 * gap + backW / 2), 0, 0), backW, bH, "BACK", T.madder, touch and 30 or 26)

	-- your purse, top right while browsing
	local purse, purseText = W.plaque(browse, "Purse", UDim2.new(1, -24, 0, 18), 160, "silver", "0", T.cream, false, 6)
	purse.AnchorPoint = V2(1, 0)

	-- item card (right side, centred vertically)
	local cw, ch = touch and 330 or 340, touch and 210 or 220
	local card = W.wood(browse, "Card", UDim2.new(1, -24, 0.42, 0), UDim2.new(0, cw, 0, ch), { anchor = V2(1, 0.5), corner = 14, z = 5 })
	local title = W.text(card, "Title", UDim2.new(0, 20, 0, 12), UDim2.new(1, -40, 0, 44), "Water Skin", { font = T.title, size = 36, color = T.gold, z = 7 })
	local desc = W.text(card, "Desc", UDim2.new(0, 20, 0, 58), UDim2.new(1, -40, 0, 70), "", { font = T.body, size = 20, color = T.sub, z = 7 })
	desc.TextWrapped = true
	desc.TextYAlignment = E.Enum.TextYAlignment.Top
	W.image(card, "Coin", "silver", UDim2.new(0, 18, 1, -66), UDim2.new(0, 44, 0, 44), { z = 7 })
	local price = W.text(card, "Price", UDim2.new(0, 68, 1, -66), UDim2.new(0, 120, 0, 44), "10", { font = T.num, size = 32, color = T.cream, z = 7 })
	local owned = W.text(card, "Owned", UDim2.new(1, -20, 1, -66), UDim2.new(0, 150, 0, 44), "You have 0/5", { font = T.label, size = 18, color = T.muted, alignX = E.Enum.TextXAlignment.Right, anchor = V2(1, 0), z = 7 })
	local dots = W.text(card, "Dots", UDim2.new(0, 0, 1, -18), UDim2.new(1, 0, 0, 14), "", { font = T.label, size = 14, color = T.muted, alignX = E.Enum.TextXAlignment.Center, z = 7, stroke = false })

	return {
		root = root,
		speech = speech,
		name = name,
		line = line,
		talk = talk,
		shop = shopB,
		leave = leaveB,
		browse = browse,
		prev = prevB,
		buy = buyB,
		buyLabel = buyL,
		nextB = nextB,
		back = backB,
		card = card,
		title = title,
		desc = desc,
		price = price,
		owned = owned,
		dots = dots,
		purse = purseText,
	}
end

-- the small line at the bottom of the screen when the merchant calls out to you outside the scene:
-- one dark pill, his name in gold, the words in cream (fades in and out, never covers the middle)
function ShopPanel.subtitle(parent, touch)
	local pill = W.box(parent, "Subtitle", UDim2.new(0.5, 0, 1, touch and -150 or -120), UDim2.new(0, 10, 0, touch and 46 or 40), T.ink, { anchor = V2(0.5, 1), corner = 20, tr = 0.25, z = 3 })
	pill.AutomaticSize = E.Enum.AutomaticSize.X
	W.stroke(pill, T.brass, 1.5, 0.35)
	local pad = W.new("UIPadding", { PaddingLeft = E.UDim.new(0, 18), PaddingRight = E.UDim.new(0, 18) }, pill)
	local text = W.text(pill, "Text", UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 1, 0), "", { font = T.body, size = touch and 22 or 20, z = 4, rich = true, stroke = false })
	text.AutomaticSize = E.Enum.AutomaticSize.X
	pill.Visible = false
	return { pill = pill, text = text, pad = pad }
end

function ShopPanel.subtitleText(name, line)
	return string.format('<font color="#F6D27A">%s:</font>  %s', name, line)
end

-- card text for one item; returns the BUY label too (greyed when the purse or the pack says no)
function ShopPanel.fill(refs, item, have, max, silver, index, count)
	refs.title.Text = item.name
	refs.desc.Text = item.text
	refs.price.Text = tostring(item.price)
	refs.owned.Text = string.format("You have %d/%d", have, max)
	local d = {}
	for i = 1, count do
		d[i] = i == index and "●" or "○"
	end
	refs.dots.Text = table.concat(d, " ")
	refs.purse.Text = tostring(silver)
	local can = have < max and silver >= item.price
	refs.buyLabel.Text = if have >= max then "FULL" else "BUY"
	refs.buy.BackgroundTransparency = if can then 0 else 0.35
	refs.price.TextColor3 = if silver >= item.price then T.cream else T.health
	return can
end

return ShopPanel
