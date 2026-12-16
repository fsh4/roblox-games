local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

-- Yusuf's CLASSES and CAMELS tabs, laid out like SUPPLIES: picture tiles in a 4-wide grid (under each the price,
-- the rank it needs, or OWNED), and under the grid the chosen one's name, what it does and one big button.
local OutfitPanel = {}

OutfitPanel.MAX = 8

local function tile(parent, i, x, y, S)
	local b = W.box(parent, "Tile" .. i, UDim2.new(0, x, 0, y), UDim2.new(0, S, 0, S), T.content, { corner = 10, z = 24, button = true })
	W.gradient(b, T.content, T.content:Lerp(T.ink, 0.35), 90)
	local outline = W.stroke(b, T.ink, W.OUTLINE)
	local ring = W.trim(b, 3, 7, 25, T.brass):FindFirstChildOfClass("UIStroke")
	local pic = W.box(b, "Pic", UDim2.new(0.5, 0, 0, 6), UDim2.new(0, 80, 0, 78), T.ink, { anchor = V2(0.5, 0), tr = 1, z = 26 })
	local icon = W.image(pic, "Icon", "pin", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), { z = 26 })
	local mark = W.image(b, "Mark", "silver", UDim2.new(0.5, -30, 1, -30), UDim2.new(0, 26, 0, 26), { z = 27 })
	local foot = W.text(b, "Foot", UDim2.new(0.5, -2, 1, -31), UDim2.new(0, 56, 0, 28), "", { font = T.num, size = 22, z = 27, strokeThick = 2.5 })
	local tick = W.image(b, "Tick", "check", UDim2.new(1, -4, 0, 4), UDim2.new(0, 28, 0, 28), { anchor = V2(1, 0), z = 29 })
	local shade = W.box(b, "Shade", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), T.ink, { corner = 10, tr = 0.5, z = 28 })
	return { button = b, outline = outline, ring = ring, pic = pic, icon = icon, mark = mark, foot = foot, tick = tick, shade = shade }
end

-- parent = the shop panel; P = ShopPanel (sizes); button(...) = ShopPanel's big button maker
function OutfitPanel.build(parent, touch, P, button)
	local refs = { tiles = {}, touch = touch }
	local area = W.box(parent, "OutfitArea", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), T.ink, { tr = 1, z = 22 })
	area.Visible = false
	refs.area = area
	local gx = (P.W - (P.COLS * P.TILE + (P.COLS - 1) * P.GAP)) / 2
	local gy = P.HEAD_H + 14
	for i = 1, OutfitPanel.MAX do
		local c, r = (i - 1) % P.COLS, (i - 1) // P.COLS
		refs.tiles[i] = tile(area, i, gx + c * (P.TILE + P.GAP), gy + r * (P.TILE + P.GAP), P.TILE)
	end
	local dy = gy + 2 * P.TILE + P.GAP + 12
	W.box(area, "Rule2", UDim2.new(0, 16, 0, dy - 7), UDim2.new(1, -32, 0, 2), T.brass, { tr = 0.5, z = 23 })
	refs.title = W.text(area, "Name", UDim2.new(0, gx, 0, dy), UDim2.new(0, 300, 0, 40), "", { font = T.title, size = 30, color = T.gold, z = 24 })
	refs.desc = W.text(area, "Perks", UDim2.new(0, gx, 0, dy + 40), UDim2.new(0, 300, 0, 84), "", { font = T.body, size = 17, color = T.sub, z = 24, stroke = false, wrap = true })
	refs.desc.TextYAlignment = E.Enum.TextYAlignment.Top
	refs.status = W.text(area, "Status", UDim2.new(1, -gx, 0, dy + 4), UDim2.new(0, 200, 0, 26), "", { font = T.label, size = 17, color = T.muted, alignX = E.Enum.TextXAlignment.Right, anchor = V2(1, 0), z = 24 })
	refs.act, refs.actLabel = button(area, "Act", UDim2.new(1, -gx, 1, -18), 186, touch and 66 or 58, "", T.green, touch and 30 or 28, 24)
	return refs
end

local FOOT = {
	buy = function(e)
		return "silver", tostring(e.price), T.cream
	end,
	poor = function(e)
		return "silver", tostring(e.price), T.health
	end,
	rank = function(e)
		return "merit", "R" .. e.rank, T.sub
	end,
	own = function()
		return nil, "OWNED", T.sub
	end,
	on = function()
		return nil, "TAKING", T.green
	end,
	fitted = function()
		return nil, "FITTED", T.green
	end,
}

local ACT = {
	buy = function(e)
		return "BUY  " .. e.price, T.green, true
	end,
	poor = function(e)
		return "NEED " .. e.price, T.green, false
	end,
	rank = function(e)
		return "RANK " .. e.rank, T.tabOff, false
	end,
	own = function()
		return "TAKE", T.indigo, true
	end,
	on = function()
		return "TAKING", T.green, false
	end,
	fitted = function()
		return "FITTED", T.green, false
	end,
}

local STATUS = {
	buy = "For sale",
	poor = "Not enough silver",
	rank = "Needs a higher rank",
	own = "You own this",
	on = "Goes with you",
	fitted = "On every camel",
}

-- entries = { { id, name, perks, icon, camel (bool), price, rank, state, tag }, ... }; index = the chosen one.
-- Each used tile gets .entry. Returns whether the big button does something.
function OutfitPanel.fill(refs, entries, index)
	for i, t in refs.tiles do
		local e = entries[i]
		t.button.Visible = e ~= nil
		t.entry = e
		if e then
			local on = i == index
			t.ring.Color = if on then T.gold else T.brass
			t.ring.Thickness = if on then 4 else 2.5
			t.outline.Color = if on then T.gold else T.ink
			t.icon.Visible = not e.camel
			if not e.camel then
				t.icon.Image = T.IMG[e.icon] or e.icon or ""
			end
			local mark, text, color = FOOT[e.state](e)
			t.mark.Visible = mark ~= nil
			if mark then
				t.mark.Image = T.IMG[mark]
				t.foot.Position = UDim2.new(0.5, -2, 1, -31)
				t.foot.Size = UDim2.new(0, 56, 0, 28)
				t.foot.TextXAlignment = E.Enum.TextXAlignment.Left
				t.foot.TextSize = 22
			else
				t.foot.Position = UDim2.new(0, 0, 1, -31)
				t.foot.Size = UDim2.new(1, 0, 0, 28)
				t.foot.TextXAlignment = E.Enum.TextXAlignment.Center
				t.foot.TextSize = 19
			end
			t.foot.Text, t.foot.TextColor3 = text, color
			t.tick.Visible = e.state == "on" or e.state == "fitted"
			t.shade.Visible = e.state == "rank"
		end
	end
	local e = entries[index]
	if not e then
		return false
	end
	refs.title.Text = e.name
	local lines = {}
	for _, p in e.perks do
		table.insert(lines, "- " .. p)
	end
	refs.desc.Text = table.concat(lines, "\n")
	refs.status.Text = (if e.tag then e.tag .. "  |  " else "") .. STATUS[e.state]
	refs.status.TextColor3 = if e.state == "on" or e.state == "fitted" then T.green elseif e.state == "rank" or e.state == "poor" then T.health else T.muted
	local label, color, can = ACT[e.state](e)
	refs.actLabel.Text = label
	refs.act.BackgroundColor3 = color
	local g = refs.act:FindFirstChildOfClass("UIGradient")
	if g then
		g.Color = E.ColorSequence.new(color, color:Lerp(T.ink, 0.25))
	end
	refs.act.BackgroundTransparency = if can then 0 else 0.4
	return can
end

return OutfitPanel
