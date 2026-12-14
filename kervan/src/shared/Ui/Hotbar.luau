local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")
local Items = require(if script then script.Parent.Parent.Items else "../Items")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

-- the hotbar (v5, journey): bottom centre above the vitals. HAND (what you hold), pockets 1-4, BAGS (your
-- camel's bags, lit when you stand by it). 1-4 / tap a pocket takes it in hand; G / DROP puts the hand thing
-- down; tap HAND puts a small thing back in a pocket.
local Hotbar = {}

Hotbar.HAND = 78
Hotbar.POCKET = 62
Hotbar.GAP = 8
Hotbar.H = 78

local function slot(parent, name, x, size, key)
	local b = W.box(parent, name, UDim2.new(0, x, 1, 0), UDim2.new(0, size, 0, size), T.ink, { anchor = V2(0, 1), tr = 0.35, corner = 12, z = 4, button = true })
	local outline = W.stroke(b, T.ink, 3)
	local strip = W.slotDress(b, 7)
	local ring = W.trim(b, 2, 10, 5, T.brass)
	local icon = W.box(b, "Icon", UDim2.new(0, 5, 0, 4), UDim2.new(1, -10, 1, -10), T.ink, { tr = 1, z = 6 })
	local label = W.text(b, "Name", UDim2.new(0, 0, 0.5, 0), UDim2.new(1, 0, 0, 18), "", { font = T.label, size = 13, alignX = E.Enum.TextXAlignment.Center, anchor = V2(0, 0.5), z = 8, strokeThick = 2 })
	local badge
	if key then
		badge = W.text(b, "Key", UDim2.new(0, 6, 0, 2), UDim2.new(0, 20, 0, 18), key, { font = T.num, size = 14, color = T.gold, z = 9, strokeThick = 2 })
	end
	return { button = b, ring = ring:FindFirstChildOfClass("UIStroke"), outline = outline, strip = strip, icon = icon, label = label, badge = badge }
end

function Hotbar.build(parent, touch, bottom)
	local H = if touch then { HAND = 92, POCKET = 80, GAP = 8, H = 92 } else Hotbar
	local refs = { pocket = {} }
	local width = H.HAND + H.GAP * 2 + 4 * H.POCKET + 3 * H.GAP + H.GAP * 2 + H.HAND
	local root = W.box(parent, "Hotbar", UDim2.new(0.5, 0, 1, -bottom), UDim2.new(0, width, 0, H.H), T.ink, { anchor = V2(0.5, 1), tr = 1, z = 3 })
	refs.root = root
	-- one wooden tray under every slot (ForgeGUI reference): the bar reads as one thing, not loose boxes
	refs.tray = W.wood(root, "Tray", UDim2.new(0, -10, 0, -10), UDim2.new(1, 20, 1, 20), { corner = 16, z = 2 })
	refs.hand = slot(root, "HandSlot", 0, H.HAND, nil)
	W.text(refs.hand.button, "HandTag", UDim2.new(0.5, 0, 0, -12), UDim2.new(1, 0, 0, 16), "HAND", { font = T.label, size = 12, color = T.gold, alignX = E.Enum.TextXAlignment.Center, anchor = V2(0.5, 1), z = 9, strokeThick = 2 })
	local x = H.HAND + H.GAP * 2
	for s = 1, 4 do
		refs.pocket[s] = slot(root, "Pocket" .. s, x, H.POCKET, if touch then nil else tostring(s))
		x += H.POCKET + H.GAP
	end
	x += H.GAP
	local bags = W.box(root, "BagsButton", UDim2.new(0, x, 1, 0), UDim2.new(0, H.HAND, 0, H.HAND), T.madderDark, { anchor = V2(0, 1), corner = 12, z = 4, button = true })
	W.gradient(bags, T.madder, T.madderDark, 90)
	W.stroke(bags, T.ink, 3)
	refs.bagsRing = W.trim(bags, 2, 10, 5, T.brassLight):FindFirstChildOfClass("UIStroke")
	W.image(bags, "Icon", "pack", UDim2.new(0.5, 0, 0, 2), UDim2.new(0, 50, 0, 50), { anchor = V2(0.5, 0), z = 6 })
	W.text(bags, "Label", UDim2.new(0, 0, 1, -22), UDim2.new(1, 0, 0, 20), "BAGS", { font = T.label, size = 14, alignX = E.Enum.TextXAlignment.Center, z = 7, strokeThick = 2 })
	if not touch then
		W.text(bags, "Key", UDim2.new(0, 6, 0, 2), UDim2.new(0, 20, 0, 18), "B", { font = T.num, size = 14, color = T.gold, z = 9, strokeThick = 2 })
	end
	refs.bags = bags
	-- DROP: only while something is in the hand, a small pill left of the hand slot
	local drop = W.box(root, "DropButton", UDim2.new(0, -10, 1, -H.HAND / 2), UDim2.new(0, if touch then 74 else 92, 0, 38), T.madder, { anchor = V2(1, 0.5), corner = 19, z = 6, button = true })
	W.gradient(drop, T.madder, T.madderDark, 90)
	W.stroke(drop, T.ink, 3)
	W.text(drop, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), if touch then "DROP" else "DROP  G", { font = T.label, size = 14, alignX = E.Enum.TextXAlignment.Center, z = 7, strokeThick = 2 })
	drop.Visible = false
	refs.drop = drop
	refs.width = width
	refs.height = H.H
	return refs
end

local function shortName(id)
	local it = Items.BY_ID[id]
	local n = it and it.name or id
	return (string.match(n, "^(%S+)") or n)
end

local function paint(t, id, icons, held)
	t.label.Text = if id and not icons then shortName(id) else ""
	local it = id and Items.BY_ID[id]
	W.slotPaint(t.button, t.strip, it and it.group, T.ink)
	t.button.BackgroundTransparency = if id then 0.05 else 0.4
	local kind = it and T.GROUP[it.group]
	t.ring.Color = if held then T.gold elseif kind then kind:Lerp(E.Color3.new(1, 1, 1), 0.35) else T.brass
	t.ring.Thickness = if held then 3.5 elseif kind then 3 else 2
end

-- state: hand = { id }, pocket = { ids }, near = by your camel, icons = the client draws item icons
function Hotbar.fill(refs, state)
	local held = state.hand and state.hand[1]
	paint(refs.hand, held, state.icons, held ~= nil)
	for s, t in refs.pocket do
		paint(t, state.pocket and state.pocket[s], state.icons, false)
	end
	refs.drop.Visible = held ~= nil
	refs.bags.BackgroundTransparency = 0
	refs.bagsRing.Color = if state.near then T.gold else T.brassLight
	refs.bagsRing.Thickness = if state.near then 4 else 2.5
end

return Hotbar
