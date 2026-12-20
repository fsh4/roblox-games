-- E3 load rules, shared by the server (what is allowed) and the client (hotbar and camel bags).
-- v8 (99 Nights sack / Dusty Trip trunk): a holder is a list of item ids.
--   Bag: 3 slots on the hotbar (v28: was 4), anything you can lift with one hand (under HEAVY kg). Tap a slot to hold it,
--        hold to use it (drink, eat, bandage).
--   Carry: one heavy thing in both arms (barrel, salt, carpet...). Slows you; walk it to your camel and it loads.
--   Camel: 12 slots (a 2-slot thing takes two), up to 120% of its limit, slower.
local Items = require(if script then script.Parent.Items else "./Items")

local Cargo = {}

Cargo.HOLDERS = {
	Camel = { slots = 18, limit = 220, label = "CAMEL", camel = true },
	Carry = { slots = 1, limit = 60, label = "CARRYING", heavyOnly = true },
	Bag = { slots = 3, limit = 40, label = "BAG", lightOnly = true },
}
Cargo.ORDER = { "Camel", "Carry", "Bag" }
Cargo.MAX_CAMEL_SLOTS = 28 -- a Highland Hauler with big saddlebags
Cargo.OVERLOAD = 1.2 -- a camel takes up to 120% of its limit
Cargo.REACH = 16 -- studs from your camel to use its bags (or riding it)
Cargo.AUTO_LOAD = 7 -- walk up to your camel with a heavy thing in your arms and it goes onto the camel
Cargo.HEAVY = 12 -- kg from which a thing is carried in both arms and slows you down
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

-- a holder's rules; a camel model can carry its own size (breed and saddlebags: CamelSlots, CamelKg)
function Cargo.holder(kind: string, model: any?)
	local h = Cargo.HOLDERS[kind]
	if h and h.camel and typeof(model) == "Instance" then
		local slots, kg = model:GetAttribute("CamelSlots"), model:GetAttribute("CamelKg")
		if type(slots) == "number" or type(kg) == "number" then
			return { slots = if type(slots) == "number" then slots else h.slots, limit = if type(kg) == "number" then kg else h.limit, label = h.label, camel = true }
		end
	end
	return h
end

-- can `id` go into a holder of this kind that already has `items`? -> ok, reason ("item", "light", "room", "heavy")
function Cargo.canAdd(kind: string, items, id: string, model: any?)
	local h = Cargo.holder(kind, model)
	local it = Items.BY_ID[id]
	if not h or not it then
		return false, "item"
	end
	if h.lightOnly and it.kg >= Cargo.HEAVY then
		return false, "heavy"
	end
	if h.heavyOnly and it.kg < Cargo.HEAVY then
		return false, "light"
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

function Cargo.isHeavy(id: string): boolean
	local it = Items.BY_ID[id]
	return it ~= nil and it.kg >= Cargo.HEAVY
end

-- where a found thing goes on you: "Bag" or "Carry"
function Cargo.onYou(id: string): string
	return if Cargo.isHeavy(id) then "Carry" else "Bag"
end

-- walk speed while carrying this in the arms (nil = normal)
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
	light = "Only heavy things are carried in your arms",
	room = "No room",
	hands = "Your arms are full",
	heavy = "Too heavy for your bag",
	far = "Too far away",
}

-- E3 speed (v38 lighter): up to 75% load no effect, up to 100% 5% slower, above 12% slower (a saddle cover halves the loss)
function Cargo.speedFactor(kg: number, limit: number, cover: boolean?): number
	local r = kg / limit
	local f = 1
	if r > 1 then
		f = 0.88
	elseif r > 0.75 then
		f = 0.95
	end
	if cover then
		f = 1 - (1 - f) / 2
	end
	return f
end

function Cargo.speedText(kg: number, limit: number, cover: boolean?): string
	local f = Cargo.speedFactor(kg, limit, cover)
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
-- flank, 3-4 right flank, 5-6 on the rump, 7-8 on top of the rump load, 9-10 behind on the rump, 11-12 on top
-- of those; big things first, so any load that fits by count also fits by place.
function Cargo.layout(kind: string, items, model: any?)
	local h = Cargo.holder(kind, model)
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
-- Bags hang two high on each flank behind the saddle, more sits on the rump, stacked up to three.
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
		{ -0.75, 6.3, 3.8 },
		{ 0.75, 6.3, 3.8 },
		{ -0.7, 7.3, 3.8 },
		{ 0.7, 7.3, 3.8 },
		{ -2.1, 6.05, 1.35 },
		{ -2.1, 6.05, 2.65 },
		{ 2.1, 6.05, 1.35 },
		{ 2.1, 6.05, 2.65 },
		{ -0.7, 8.3, 3.15 },
		{ 0.7, 8.3, 3.15 },
		{ -2.05, 7.15, 1.35 },
		{ -2.05, 7.15, 2.65 },
		{ 2.05, 7.15, 1.35 },
		{ 2.05, 7.15, 2.65 },
		{ -0.75, 5.95, 4.75 },
		{ 0.75, 5.95, 4.75 },
		{ -0.7, 6.95, 4.75 },
		{ 0.7, 6.95, 4.75 },
		{ -0.7, 9.15, 3.15 },
		{ 0.7, 9.15, 3.15 },
	},
}
Cargo.SCALE = 0.75

function Cargo.slotPlace(kind: string, slot: number, size: number)
	local list = Cargo.SLOTS[kind]
	local s = list[slot] or list[#list]
	if size == 2 then
		local n = list[slot + 1] or s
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
	Camel = { to = "on their camel", from = "from their camel" },
	Carry = { to = "in their arms", from = "" },
	Bag = { to = "in their bag", from = "from their bag" },
}

-- hold-to-use: what a thing does when you hold it and keep the button down. text is shown on the button.
-- stat Fire lights a fire at your feet or feeds the one you stand by (amount = seconds it burns, Camp.FUEL);
-- stat Tent pitches the tent in front of you.
Cargo.USE = {
	Waterskin = { verb = "Drink", stat = "Thirst", amount = 40, text = "+40 water" },
	WaterBarrel = { verb = "Drink", stat = "Thirst", amount = 100, text = "full water" },
	Dates = { verb = "Eat", stat = "Health", amount = 15, text = "+15 health" },
	DriedMeat = { verb = "Eat", stat = "Health", amount = 30, text = "+30 health" },
	Cheese = { verb = "Eat", stat = "Health", amount = 20, text = "+20 health" },
	Honey = { verb = "Eat", stat = "Health", amount = 12, text = "+12 health" },
	Bandage = { verb = "Bandage", stat = "Health", amount = 35, text = "+35 health" },
	Firewood = { verb = "Burn", stat = "Fire", amount = 150, text = "fire 2:30" },
	Brushwood = { verb = "Burn", stat = "Fire", amount = 45, text = "fire 0:45" },
	DryGrass = { verb = "Burn", stat = "Fire", amount = 20, text = "fire 0:20" },
	Tent = { verb = "Pitch", stat = "Tent", amount = 0, text = "a roof and a bed" },
	GoldSkin = { verb = "Drink", stat = "Thirst", amount = 100, text = "full water, fills again", keep = true, cooldown = 90 },
}

-- tap to play: a thing in hand that does something on each click (the darbuka beats, the whip cracks)
Cargo.PLAY = {
	Darbuka = { word = "PLAY", gap = 0.16 },
	Whip = { word = "WHIP", gap = 0.85, plain = true },
	Shovel = { word = "DIG", gap = 0.75, plain = true },
	Map = { word = "MAP", gap = 0.3, plain = true, client = true },
	Binoculars = { word = "LOOK", gap = 0.3, plain = true, client = true },
	CactusTap = { word = "TAP", gap = 1.2, plain = true },
}
-- v49 the cactus tap: what one cactus gives (thirst for you, the camel's bar when it stands near) and how near to stand
Cargo.TAP = { reach = 11, thirst = 35, camel = 40, camelNear = 35 }

-- the nearest cactus not yet tapped, from the journey's site folder (roadside sites are named "NNN_Cactus")
function Cargo.cactusNear(sites: Instance?, pos: Vector3): Model?
	if not sites then
		return nil
	end
	local best, bd = nil, Cargo.TAP.reach
	for _, m in sites:GetChildren() do
		if m:IsA("Model") and string.sub(m.Name, -7) == "_Cactus" and m:GetAttribute("Tapped") ~= true then
			local at = m:GetPivot().Position
			local d = math.sqrt((at.X - pos.X) ^ 2 + (at.Z - pos.Z) ^ 2)
			if d < bd then
				best, bd = m, d
			end
		end
	end
	return best
end
-- the darbuka beat pattern on repeated taps (doum in the middle of the head, tek on the rim); a pause starts it again
Cargo.BEATS = { "doum", "tek", "tek", "doum", "tek", "doum", "tek", "tek" }
Cargo.BEAT_RESET = 1.2
Cargo.WHIP = { reach = 17, damage = 34, scare = 2.6, spur = 1.2, spurFor = 3 }
-- v43 a friend in the lash's reach takes no damage: they yelp, leap like a cartoon and turn round to glare (once per
-- rest, when the crack lands)
Cargo.YELP = { rest = 1.8, delay = 0.24, time = 1.9 }
-- a held light keeps jackals off like a torch
Cargo.LIGHTS = { Torch = true, OilLamp = true }
Cargo.USE_TIME = 0.8

-- what your camel eats and drinks (both fill its one bar): hold it by the camel and press FEED / WATER
Cargo.CAMEL_FOOD = {
	FeedSack = { stat = "Feed", amount = 45, word = "FEED" },
	DryGrass = { stat = "Feed", amount = 15, word = "FEED" },
	Dates = { stat = "Feed", amount = 8, word = "FEED" },
	Waterskin = { stat = "Feed", amount = 30, word = "WATER" },
	WaterBarrel = { stat = "Feed", amount = 70, word = "WATER" },
	Medicine = { stat = "Wound", amount = 60, word = "TREAT" },
	Padlock = { stat = "Lock", amount = 3, word = "LOCK" },
	Bell = { stat = "Bell", amount = 1.5, word = "HANG" },
}

-- does the camel want this (stat "Feed": not full; "Wound": hurt; "Lock" / "Bell": not wearing one yet)
function Cargo.camelWants(feed: number?, wound: number?, stat: string, camel: Instance?): boolean
	if stat == "Wound" then
		return (wound or 0) > 3
	elseif stat == "Lock" then
		return camel ~= nil and camel:GetAttribute("Locked") ~= true
	elseif stat == "Bell" then
		return camel ~= nil and camel:GetAttribute("Belled") ~= true
	end
	return (feed or 100) < 97
end

-- one line for a held thing: "Hold to drink  +40 water"
function Cargo.useText(id: string?): string?
	local u = id and Cargo.USE[id]
	if not u then
		return nil
	end
	if u.stat == "Fire" then
		return "Hold to make a fire  " .. u.text
	end
	return string.format("Hold to %s  %s", string.lower(u.verb), u.text)
end

return Cargo
