-- E3 load rules, shared by the server (what is allowed) and the client (what the bag panel shows).
-- A holder is a list of item ids. Camels count slots (an item takes Items.slots), the hands take 1 big or
-- 2 small things, the backpack 3 small things. Camels may be loaded up to 120% of their limit, slower.
local Items = require(if script then script.Parent.Items else "./Items")

local Cargo = {}

Cargo.HOLDERS = {
	Ride = { slots = 4, limit = 60, label = "YOUR CAMEL", camel = true },
	Pack = { slots = 8, limit = 150, label = "PACK CAMEL", camel = true },
	Hand = { slots = 2, limit = 25, label = "HANDS" },
	Back = { slots = 3, limit = 10, label = "BACKPACK", smallOnly = true },
}
Cargo.ORDER = { "Ride", "Pack", "Hand", "Back" }
Cargo.OVERLOAD = 1.2 -- a camel takes up to 120% of its limit
Cargo.REACH = 16 -- studs from a camel to load or unload it by hand (or riding it)
Cargo.AUTO_LOAD = 7 -- carry a found thing this close to your camel or the pack camel and it goes on its back
Cargo.DRAG_SPEED = 9 -- walk speed while dragging something heavier than the hands can carry
Cargo.LOG_SIZE = 6

function Cargo.size(kind: string, id: string): number
	local it = Items.BY_ID[id]
	if not it then
		return 99
	end
	if kind == "Hand" then
		return if it.small then 1 else 2
	elseif kind == "Back" then
		return 1
	end
	return it.slots
end

function Cargo.used(kind: string, items): number
	local n = 0
	for _, id in items do
		n += Cargo.size(kind, id)
	end
	return n
end

function Cargo.kg(items): number
	local n = 0
	for _, id in items do
		local it = Items.BY_ID[id]
		n += it and it.kg or 0
	end
	return n
end

-- can `id` go into a holder of this kind that already has `items`? -> ok, reason ("item", "small", "room", "heavy")
function Cargo.canAdd(kind: string, items, id: string)
	local h = Cargo.HOLDERS[kind]
	local it = Items.BY_ID[id]
	if not h or not it then
		return false, "item"
	end
	if h.smallOnly and not it.small then
		return false, "small"
	end
	if Cargo.used(kind, items) + Cargo.size(kind, id) > h.slots then
		return false, "room"
	end
	local kg = Cargo.kg(items) + it.kg
	if h.camel then
		if kg > h.limit * Cargo.OVERLOAD then
			return false, "heavy"
		end
	elseif kind == "Hand" then
		-- one heavy thing can be dragged with empty hands; otherwise the hands' limit
		if kg > h.limit and #items > 0 then
			return false, "heavy"
		end
	elseif kg > h.limit then
		return false, "heavy"
	end
	return true, nil
end

Cargo.REASON = {
	item = "That can't be carried",
	small = "Only small things fit in the backpack",
	room = "No room",
	heavy = "Too heavy",
	far = "Too far away",
}

-- E3 speed: up to 50% load no effect, up to 100% 10% slower, above 30% slower
function Cargo.speedFactor(kg: number, limit: number): number
	local r = kg / limit
	if r <= 0.5 then
		return 1
	elseif r <= 1 then
		return 0.9
	end
	return 0.7
end

function Cargo.speedText(kg: number, limit: number): string
	local f = Cargo.speedFactor(kg, limit)
	if f >= 1 then
		return "Full speed"
	end
	return string.format("%d%% slower", math.floor((1 - f) * 100 + 0.5))
end

-- is the hand load a drag (one thing heavier than the hands can carry)?
function Cargo.dragging(hand): boolean
	return Cargo.kg(hand) > Cargo.HOLDERS.Hand.limit
end

function Cargo.encode(items): string
	return table.concat(items, ",")
end

function Cargo.decode(s: string?)
	local out = {}
	if type(s) ~= "string" or s == "" then
		return out
	end
	for id in string.gmatch(s, "[^,]+") do
		if Items.BY_ID[id] then
			table.insert(out, id)
		end
	end
	return out
end

-- where each item sits on a camel's back: slot numbers (a 2-slot item gets the first of its pair).
-- Slots come in pairs on each side (Ride: 1-2 left, 3-4 right; Pack: 1-4 left, 5-8 right); big things first,
-- so any load that fits by count also fits by place.
function Cargo.layout(kind: string, items)
	local h = Cargo.HOLDERS[kind]
	local out = {}
	if not h or not h.camel then
		return out
	end
	local free = {}
	for i = 1, h.slots do
		free[i] = true
	end
	local function place(i, size)
		if size == 2 then
			for s = 1, h.slots - 1, 2 do
				if free[s] and free[s + 1] then
					free[s], free[s + 1] = false, false
					out[i] = s
					return
				end
			end
		else
			for s = 1, h.slots do
				if free[s] then
					free[s] = false
					out[i] = s
					return
				end
			end
		end
	end
	for i, id in items do
		if Cargo.size(kind, id) == 2 then
			place(i, 2)
		end
	end
	for i, id in items do
		if Cargo.size(kind, id) ~= 2 then
			place(i, 1)
		end
	end
	return out
end

-- a slot's place on the camel in its rest pose (origin between the feet, front -Z): x, y (bottom), z.
-- Ride: two bags hanging on each flank behind the saddle. Pack: two on top of each side basket, two on the
-- rump, two on the shoulders. Things lie along the body; a 2-slot thing sits between its pair (1-2, 3-4, ...).
Cargo.SLOTS = {
	Ride = { { -2.15, 4.9, 1.35 }, { -2.15, 4.9, 2.65 }, { 2.15, 4.9, 1.35 }, { 2.15, 4.9, 2.65 } },
	Pack = {
		{ -2.35, 6.8, -0.55 },
		{ -2.35, 6.8, 0.95 },
		{ -0.75, 6.45, 2.5 },
		{ 0.75, 6.45, 2.5 },
		{ 2.35, 6.8, -0.55 },
		{ 2.35, 6.8, 0.95 },
		{ -0.75, 6.45, -2.15 },
		{ 0.75, 6.45, -2.15 },
	},
}
Cargo.SCALE = 0.75

function Cargo.slotPlace(kind: string, slot: number, size: number)
	local s = Cargo.SLOTS[kind][slot]
	if size == 2 then
		local n = Cargo.SLOTS[kind][slot + 1]
		return (s[1] + n[1]) / 2, math.min(s[2], n[2]), (s[3] + n[3]) / 2
	end
	return s[1], s[2], s[3]
end

-- "Ayse put 1 Waterskin on the pack camel"
function Cargo.logLine(who: string, verb: string, id: string, where: string?): string
	local it = Items.BY_ID[id]
	local name = it and it.name or id
	if where and where ~= "" then
		return string.format("%s %s %s %s", who, verb, name, where)
	end
	return string.format("%s %s %s", who, verb, name)
end

Cargo.WHERE = {
	Ride = { to = "on their camel", from = "from their camel" },
	Pack = { to = "on the pack camel", from = "from the pack camel" },
	Hand = { to = "in hand", from = "" },
	Back = { to = "in the backpack", from = "from the backpack" },
}

return Cargo
