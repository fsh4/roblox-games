-- E3 load rules, shared by the server (what is allowed) and the client (hotbar and camel bags).
-- A holder is a list of item ids. Every player has one camel: its bags count slots (an item takes Items.slots)
-- and may be loaded up to 120% of the limit, slower. The hands hold one thing of any size (heavy ones slow
-- you down); the pockets hold 4 small things.
local Items = require(if script then script.Parent.Items else "./Items")

local Cargo = {}

Cargo.HOLDERS = {
	Camel = { slots = 8, limit = 150, label = "CAMEL BAGS", camel = true },
	Hand = { slots = 1, limit = 60, label = "HANDS" },
	Pocket = { slots = 4, limit = 12, label = "POCKETS", smallOnly = true },
}
Cargo.ORDER = { "Camel", "Hand", "Pocket" }
Cargo.OVERLOAD = 1.2 -- a camel takes up to 120% of its limit
Cargo.REACH = 16 -- studs from your camel to use its bags (or riding it)
Cargo.AUTO_LOAD = 7 -- walk up to your camel with a found thing in your hands and it goes into the bags
Cargo.HEAVY = 12 -- kg in the hands that slows you down
Cargo.DRAG = 30 -- kg in the hands that makes it a drag
Cargo.LOG_SIZE = 6

function Cargo.size(kind: string, id: string): number
	local it = Items.BY_ID[id]
	if not it then
		return 99
	end
	if kind == "Camel" then
		return it.slots
	end
	return 1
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
	elseif kg > h.limit then
		return false, "heavy"
	end
	return true, nil
end

-- walk speed while carrying this in the hands (nil = normal)
function Cargo.carrySpeed(hand): number?
	local kg = Cargo.kg(hand)
	if kg >= Cargo.DRAG then
		return 9
	elseif kg >= Cargo.HEAVY then
		return 12
	end
	return nil
end

Cargo.REASON = {
	item = "That can't be carried",
	small = "Only small things fit in your pockets",
	room = "No room",
	hands = "Your hands are full",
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

function Cargo.dragging(hand): boolean
	return Cargo.kg(hand) >= Cargo.DRAG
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

-- where each item sits on the camel: slot numbers (a 2-slot item gets the first of its pair). Pairs: 1-2 left
-- flank, 3-4 right flank, 5-6 on the rump, 7-8 on top of the rump load; big things first, so any load that
-- fits by count also fits by place.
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
-- Bags hang on each flank behind the saddle, more sits on the rump, stacked once.
Cargo.SLOTS = {
	Camel = {
		{ -2.15, 4.9, 1.35 },
		{ -2.15, 4.9, 2.65 },
		{ 2.15, 4.9, 1.35 },
		{ 2.15, 4.9, 2.65 },
		{ -0.75, 6.45, 2.5 },
		{ 0.75, 6.45, 2.5 },
		{ -0.7, 7.45, 2.5 },
		{ 0.7, 7.45, 2.5 },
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

-- "Ayse put Waterskin in their camel bags"
function Cargo.logLine(who: string, verb: string, id: string, where: string?): string
	local it = Items.BY_ID[id]
	local name = it and it.name or id
	if where and where ~= "" then
		return string.format("%s %s %s %s", who, verb, name, where)
	end
	return string.format("%s %s %s", who, verb, name)
end

Cargo.WHERE = {
	Camel = { to = "in their camel bags", from = "from their camel bags" },
	Hand = { to = "in hand", from = "" },
	Pocket = { to = "in their pocket", from = "from their pocket" },
}

return Cargo
