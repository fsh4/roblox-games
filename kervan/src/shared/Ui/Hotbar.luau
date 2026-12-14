local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")
local Items = require(if script then script.Parent.Parent.Items else "../Items")
local Cargo = require(if script then script.Parent.Parent.Cargo else "../Cargo")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

-- the hotbar (v8, 99 Nights sack / Roblox backpack): bottom centre, small. Your bag's 4 slots and the CAMEL
-- button. 1-4 / tap a slot holds that thing (it rises and turns gold); again puts it away. Above the bar one
-- action row for what you hold: its name, HOLD to use (with what it does) and DROP. Carrying something heavy
-- shows CARRYING there instead.
local Hotbar = {}

Hotbar.SLOT = 56
Hotbar.GAP = 6
Hotbar.ROW = 32

local function slot(parent, name, x, size, key)
	local b = W.box(parent, name, UDim2.new(0, x, 1, 0), UDim2.new(0, size, 0, size), T.ink, { anchor = V2(0, 1), tr = 0.35, corner = 10, z = 4, button = true })
	local outline = W.stroke(b, T.ink, 2.5)
	local strip = W.slotDress(b, 7)
	local ring = W.trim(b, 2, 8, 5, T.brass)
	local icon = W.box(b, "Icon", UDim2.new(0, 3, 0, 2), UDim2.new(1, -6, 1, -6), T.ink, { tr = 1, z = 6 })
	local label = W.text(b, "Name", UDim2.new(0, 0, 0.5, 0), UDim2.new(1, 0, 0, 16), "", { font = T.label, size = 11, alignX = E.Enum.TextXAlignment.Center, anchor = V2(0, 0.5), z = 8, strokeThick = 2 })
	local badge
	if key then
		badge = W.text(b, "Key", UDim2.new(0, 5, 0, 1), UDim2.new(0, 16, 0, 14), key, { font = T.num, size = 11, color = T.gold, z = 9, strokeThick = 2 })
	end
	return { button = b, ring = ring:FindFirstChildOfClass("UIStroke"), outline = outline, strip = strip, icon = icon, label = label, badge = badge, x = x }
end

local function pill(parent, name, w, color, text, z)
	local b = W.box(parent, name, UDim2.new(0, 0, 0, 0), UDim2.new(0, w, 1, 0), color, { corner = 10, z = z, button = true, clip = true })
	W.stroke(b, T.ink, 2.5)
	local t = W.text(b, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), text, { font = T.label, size = 13, alignX = E.Enum.TextXAlignment.Center, z = z + 3, strokeThick = 2, rich = true })
	return b, t
end

function Hotbar.build(parent, touch, bottom)
	local S, G = if touch then 72 else Hotbar.SLOT, Hotbar.GAP
	local refs = { slot = {} }
	local width = 4 * S + 3 * G + 3 * G + S
	local root = W.box(parent, "Hotbar", UDim2.new(0.5, 0, 1, -bottom), UDim2.new(0, width, 0, S), T.ink, { anchor = V2(0.5, 1), tr = 1, z = 3 })
	refs.root = root
	refs.tray = W.wood(root, "Tray", UDim2.new(0, -7, 0, -7), UDim2.new(1, 14, 1, 14), { corner = 13, z = 2 })
	local x = 0
	for s = 1, Cargo.HOLDERS.Bag.slots do
		refs.slot[s] = slot(root, "Slot" .. s, x, S, if touch then nil else tostring(s))
		x += S + G
	end
	x += 2 * G
	local camel = W.box(root, "CamelButton", UDim2.new(0, x, 1, 0), UDim2.new(0, S, 0, S), T.madderDark, { anchor = V2(0, 1), corner = 10, z = 4, button = true })
	W.gradient(camel, T.madder, T.madderDark, 90)
	W.stroke(camel, T.ink, 2.5)
	refs.camelRing = W.trim(camel, 2, 8, 5, T.brassLight):FindFirstChildOfClass("UIStroke")
	W.image(camel, "Icon", "pack", UDim2.new(0.5, 0, 0, 2), UDim2.new(0, S - 22, 0, S - 22), { anchor = V2(0.5, 0), z = 6 })
	W.text(camel, "Label", UDim2.new(0, 0, 1, -16), UDim2.new(1, 0, 0, 14), "CAMEL", { font = T.label, size = 11, alignX = E.Enum.TextXAlignment.Center, z = 7, strokeThick = 2 })
	if not touch then
		W.text(camel, "Key", UDim2.new(0, 5, 0, 1), UDim2.new(0, 16, 0, 14), "B", { font = T.num, size = 11, color = T.gold, z = 9, strokeThick = 2 })
	end
	refs.camel = camel
	refs.bags = camel

	-- the action row above the bar: [name] [HOLD F  Drink +40 water] [DROP G], laid out in Hotbar.fill
	local row = W.box(root, "Action", UDim2.new(0.5, 0, 0, -16), UDim2.new(0, 0, 0, Hotbar.ROW), T.ink, { anchor = V2(0.5, 1), tr = 1, z = 6 })
	local name = W.box(row, "NameTag", UDim2.new(0, 0, 0, 0), UDim2.new(0, 140, 1, 0), T.woodBottom, { corner = 10, z = 6, tr = 0.1 })
	W.stroke(name, T.ink, 2.5)
	refs.name = W.text(name, "Label", UDim2.new(0, 8, 0, 0), UDim2.new(1, -16, 1, 0), "", { font = T.label, size = 13, color = T.gold, alignX = E.Enum.TextXAlignment.Center, z = 8, strokeThick = 2, rich = true })
	refs.nameTag = name
	local use, useText = pill(row, "UseButton", if touch then 190 else 210, T.green, "", 7)
	refs.useFill = W.box(use, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 1, 0), T.saffronBottom, { z = 8, tr = 0.15 })
	refs.use, refs.useText = use, useText
	local drop, dropText = pill(row, "DropButton", if touch then 64 else 84, T.madder, if touch then "DROP" else "DROP  G", 7)
	refs.drop, refs.dropText = drop, dropText
	refs.action = row
	row.Visible = false
	refs.touch = touch
	refs.width = width
	refs.height = S
	refs.over = Hotbar.ROW + 16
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
	t.button.BackgroundTransparency = if id then 0.05 else 0.45
	local kind = it and T.GROUP[it.group]
	t.ring.Color = if held then T.gold elseif kind then kind:Lerp(E.Color3.new(1, 1, 1), 0.35) else T.brass
	t.ring.Thickness = if held then 3.5 elseif kind then 2.5 else 1.5
	t.button.Position = UDim2.new(0, t.x, 1, if held then -7 else 0)
end

-- state: bag = { ids }, carry = { id }, held = bag slot (0 = none), near = by your camel, icons = the client
-- draws item icons
function Hotbar.fill(refs, state)
	local bag = state.bag or {}
	local carry = state.carry and state.carry[1]
	local held = state.held or 0
	for s, t in refs.slot do
		paint(t, bag[s], state.icons, s == held and bag[s] ~= nil and not carry)
	end
	local id = carry or (held > 0 and bag[held]) or nil
	refs.action.Visible = id ~= nil
	if id then
		local it = Items.BY_ID[id]
		refs.name.Text = if carry then string.format('CARRYING <font color="#FFF3D6">%s</font>', it.name) else it.name
		local nameW = if carry then 210 else 140
		refs.nameTag.Size = UDim2.new(0, nameW, 1, 0)
		local u = Cargo.USE[id]
		refs.use.Visible = u ~= nil
		if u then
			local key = if refs.touch then "HOLD" else "HOLD F"
			refs.useText.Text = string.format('<font color="#F6D27A">%s</font>  %s %s', key, u.verb, u.text)
		end
		local parts = { refs.nameTag }
		if u then
			table.insert(parts, refs.use)
		end
		table.insert(parts, refs.drop)
		local total = -6
		for _, p in parts do
			total += p.Size.X.Offset + 6
		end
		refs.action.Size = UDim2.new(0, total, 0, Hotbar.ROW)
		local x = 0
		for _, p in parts do
			p.Position = UDim2.new(0, x, 0, 0)
			x += p.Size.X.Offset + 6
		end
	end
	refs.camelRing.Color = if state.near then T.gold else T.brassLight
	refs.camelRing.Thickness = if state.near then 3.5 else 2
end

-- the hold-to-use bar inside the USE button, 0..1
function Hotbar.useProgress(refs, f)
	refs.useFill.Size = UDim2.new(math.clamp(f, 0, 1), 0, 1, 0)
end

return Hotbar
