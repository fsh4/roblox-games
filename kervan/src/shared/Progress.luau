-- What stays with a traveller between caravans (step 8d): rank from merit, classes and camels bought from Yusuf with
-- silver, camel gear, achievements. Dead Rails sells classes for its run currency in the lobby; A Dusty Trip keeps
-- vehicles in a garage. Here a class is picked before the road (start items + a passive), the camel breed is the
-- one you ride, and gear is fitted to whichever camel you take. Pure data and rules: server, client and tests.
local Progress = {}

Progress.MAX_RANK = 20

-- merit needed to reach rank n (rank 1 at 0)
function Progress.need(n: number): number
	if n <= 1 then
		return 0
	elseif n == 2 then
		return 50
	end
	return math.floor(100 * (n - 1) ^ 1.5)
end

-- rank, merit into this rank, merit this rank spans (0 at the top)
function Progress.rank(merit: number): (number, number, number)
	local r = 1
	while r < Progress.MAX_RANK and merit >= Progress.need(r + 1) do
		r += 1
	end
	if r >= Progress.MAX_RANK then
		return r, 0, 0
	end
	local base = Progress.need(r)
	return r, merit - base, Progress.need(r + 1) - base
end

-- classes -----------------------------------------------------------------------------------------------------

Progress.CLASSES = {
	{
		id = "Traveler", name = "Traveler", price = 0, rank = 1, icon = "pin",
		perks = { "No special skill", "Starts with an extra Waterskin" },
		start = { "Waterskin" },
	},
	{
		id = "Cameleer", name = "Cameleer", price = 150, rank = 2, icon = "camel",
		perks = { "Your camel eats and drinks 25% less", "Your camel hears your call twice as far" },
		start = { "FeedSack" },
		camelNeed = 0.75, camelCall = 2,
	},
	{
		id = "Scout", name = "Scout", price = 250, rank = 3, icon = "eye",
		perks = { "40% more breath for running", "Walks and runs 8% faster" },
		start = { "Torch" },
		stamina = 1.4, speed = 1.08,
	},
	{
		id = "Guard", name = "Guard", price = 250, rank = 4, icon = "shield",
		perks = { "150 health and a scimitar to start", "Loses body heat 30% slower" },
		start = { "Firewood", "Scimitar" },
		health = 150, chill = 0.7,
	},
	{
		id = "Healer", name = "Healer", price = 400, rank = 6, icon = "cross",
		perks = { "Revives without a bandage (costs 40% of your health)", "Bandages heal twice as much" },
		start = { "Bandage", "Bandage" },
		freeRevive = true, bandage = 2,
	},
	{
		id = "Merchant", name = "Merchant", price = 350, rank = 5, icon = "silver",
		perks = { "Sells everything for 20% more silver", "Starts with a Map and a Spice Pouch to trade" },
		start = { "Map", "Spice" },
		sell = 1.2,
	},
	{
		id = "Marksman", name = "Marksman", price = 600, rank = 5, icon = "target",
		perks = { "Starts with a Flintlock and 40 rounds", "Reloads 25% faster, ammo pouches hold 3 more rounds" },
		start = { "Flintlock" },
		rounds = 40, reload = 0.75, pouch = 3,
	},
}

-- camel breeds (the camel you ride on the road) ----------------------------------------------------------------

Progress.CAMELS = {
	{
		id = "Desert", name = "Desert Camel", price = 0, rank = 1,
		perks = { "Steady and hardy", "18 slots, 220 kg" },
	},
	{
		id = "Hejin", name = "Racing Hejin", price = 350, rank = 3,
		perks = { "15% faster", "Tires 20% slower at a gallop", "Lighter load: 14 slots, 160 kg" },
		speed = 1.15, fatigue = 0.8, slots = -4, kg = -60,
		colors = { C1 = "e3c48f", C2 = "f2dbaa", C3 = "cda872", C4 = "ab8352", LP = "c39a68", HL = "9c2a2a", TS = "9c2a2a", CU = "9c2a2a", CP = "2f5f78" },
	},
	{
		id = "Hauler", name = "Highland Hauler", price = 450, rank = 4,
		perks = { "Carries 24 slots, 320 kg", "Thick wool: +4\u{00B0}C to its rider", "8% slower" },
		speed = 0.92, slots = 6, kg = 100, heat = 4,
		colors = { C1 = "7d5537", C2 = "936946", C3 = "68452c", C4 = "50341f", LP = "5e3e27", NS = "3a2618", HL = "3f6b3a", TS = "3f6b3a", CU = "3f6b3a", CP = "a8322d" },
	},
	{
		id = "Royal", name = "White Royal", price = 1500, rank = 7,
		perks = { "8% faster, eats and drinks 20% less", "21 slots, 260 kg" },
		speed = 1.08, need = 0.8, slots = 3, kg = 40,
		colors = { C1 = "eee6d6", C2 = "faf5ea", C3 = "d9cfbd", C4 = "c4b8a2", LP = "d8c2a8", NS = "9a8270", HL = "5a2d7a", TS = "5a2d7a", CU = "e0a83a", CP = "5a2d7a", SD = "3a2a4a" },
	},
}

-- gear: bought once, fitted to every camel you ride -------------------------------------------------------------

Progress.GEAR = {
	{ id = "Bell", name = "Camel Bell", price = 120, rank = 2, icon = "item_bell", perks = { "Your call carries 50% farther" }, call = 1.5 },
	{ id = "Cover", name = "Saddle Cover", price = 200, rank = 3, icon = "pack", perks = { "A heavy load slows your camel half as much" }, cover = true },
	{ id = "Saddlebags", name = "Big Saddlebags", price = 300, rank = 5, icon = "bag", perks = { "+4 camel slots and +40 kg" }, slots = 4, kg = 40 },
}

Progress.KINDS = { Classes = Progress.CLASSES, Camels = Progress.CAMELS, Gear = Progress.GEAR }
Progress.BY = {}
for kind, list in Progress.KINDS do
	Progress.BY[kind] = {}
	for i, it in list do
		it.order = i
		Progress.BY[kind][it.id] = it
	end
end

Progress.BASE_SLOTS, Progress.BASE_KG = 18, 220

-- the profile part this module owns (DataService fills it into old profiles)
function Progress.defaults()
	return {
		Owned = { Classes = { Traveler = true }, Camels = { Desert = true }, Gear = {} },
		Class = "Traveler",
		Camel = "Desert",
		Achieved = {},
	}
end

function Progress.clean(d)
	local base = Progress.defaults()
	if type(d.Owned) ~= "table" then
		d.Owned = base.Owned
	end
	for kind in Progress.KINDS do
		local src = if type(d.Owned[kind]) == "table" then d.Owned[kind] else {}
		local out = {}
		for id, v in src do
			if Progress.BY[kind][id] and v == true then
				out[id] = true
			end
		end
		for id in base.Owned[kind] do
			out[id] = true
		end
		d.Owned[kind] = out
	end
	if type(d.Class) ~= "string" or not d.Owned.Classes[d.Class] then
		d.Class = base.Class
	end
	if type(d.Camel) ~= "string" or not d.Owned.Camels[d.Camel] then
		d.Camel = base.Camel
	end
	local ach = {}
	if type(d.Achieved) == "table" then
		for id, t in d.Achieved do
			if Progress.ACH_BY[id] and type(t) == "number" then
				ach[id] = t
			end
		end
	end
	d.Achieved = ach
	return d
end

-- buying and picking: returns ok, reason ("item", "owned", "rank", "poor")
function Progress.canBuy(d, kind: string, id: any)
	local list = Progress.BY[kind]
	local it = list and type(id) == "string" and list[id]
	if not it then
		return false, "item"
	end
	if d.Owned[kind][id] then
		return false, "owned"
	end
	if Progress.rank(d.Merit or 0) < it.rank then
		return false, "rank"
	end
	if (d.Silver or 0) < it.price then
		return false, "poor"
	end
	return true, it
end

function Progress.canPick(d, kind: string, id: any): boolean
	return (kind == "Classes" or kind == "Camels") and type(id) == "string" and Progress.BY[kind][id] ~= nil and d.Owned[kind][id] == true
end

-- what a profile brings to the road: player effects and camel effects
function Progress.loadout(d)
	local cls = Progress.BY.Classes[d.Class] or Progress.CLASSES[1]
	local breed = Progress.BY.Camels[d.Camel] or Progress.CAMELS[1]
	local camel = {
		breed = breed.id,
		speed = breed.speed or 1,
		need = (breed.need or 1) * (cls.camelNeed or 1),
		fatigue = breed.fatigue or 1,
		call = cls.camelCall or 1,
		slots = Progress.BASE_SLOTS + (breed.slots or 0),
		kg = Progress.BASE_KG + (breed.kg or 0),
		heat = breed.heat or 0,
		cover = false,
	}
	for id in d.Owned.Gear do
		local g = Progress.BY.Gear[id]
		camel.call *= g.call or 1
		camel.slots += g.slots or 0
		camel.kg += g.kg or 0
		camel.cover = camel.cover or g.cover == true
	end
	return {
		class = cls.id,
		health = cls.health or 100,
		stamina = cls.stamina or 1,
		speed = cls.speed or 1,
		chill = cls.chill or 1,
		bandage = cls.bandage or 1,
		freeRevive = cls.freeRevive == true,
		sell = cls.sell or 1,
		rounds = cls.rounds or 0,
		reload = cls.reload or 1,
		pouch = cls.pouch or 0,
		start = cls.start or {},
		camel = camel,
	}
end

-- achievements -------------------------------------------------------------------------------------------------
-- run = this caravan's tally (TallyService), stats = lifetime totals in the profile after this run is added

Progress.ACHIEVEMENTS = {
	{ id = "Apprentice", name = "Apprentice", text = "Finish the first-journey guide", merit = 20, test = function() return false end },
	{ id = "FirstSteps", name = "First Steps", text = "Travel 1 km down the Sand Road", merit = 10, test = function(r) return r.km >= 1 end },
	{ id = "NightOwl", name = "Night Owl", text = "Live through a desert night", merit = 25, test = function(r) return r.nights >= 1 end },
	{ id = "OasisHopper", name = "Oasis Hopper", text = "Reach three oases in one caravan", merit = 40, test = function(r) return r.oases >= 3 end },
	{ id = "BlueDome", name = "Blue Dome", text = "Bring a caravan to the city", merit = 60, test = function(r) return r.arrived end },
	{ id = "Firekeeper", name = "Firekeeper", text = "Light 10 campfires", merit = 25, test = function(_, s) return (s.Fires or 0) >= 10 end },
	{ id = "GoodFriend", name = "Good Friend", text = "Revive a fallen traveller", merit = 30, test = function(r) return r.revives >= 1 end },
	{ id = "Stormwalker", name = "Stormwalker", text = "Travel 2 km through a sandstorm", merit = 30, test = function(r) return r.stormKm >= 2 end },
	{ id = "RichCaravan", name = "Rich Caravan", text = "Earn 500 silver in one caravan", merit = 60, test = function(r) return r.silver >= 500 end },
	{ id = "Trader", name = "Trader", text = "Sell 50 things", merit = 40, test = function(_, s) return (s.Delivered or 0) >= 50 end },
	{ id = "NoOneBehind", name = "No One Left Behind", text = "Reach the city with nobody lost", merit = 50, test = function(r) return r.arrived and r.party >= 2 and r.lost == 0 end },
	{ id = "LoneRider", name = "Lone Rider", text = "Reach the city alone", merit = 80, test = function(r) return r.arrived and r.party == 1 end },
	{ id = "Veteran", name = "Veteran", text = "Reach the city 10 times", merit = 150, test = function(_, s) return (s.Arrivals or 0) >= 10 end },
	{ id = "Drummer", name = "Drummer", text = "Play 50 beats on a darbuka", merit = 20, test = function(r) return (r.beats or 0) >= 50 end },
	{ id = "LuckyMeeting", name = "Lucky Meeting", text = "Trade with the wandering merchant", merit = 30, test = function(r) return (r.wanderer or 0) >= 1 end },
	{ id = "TombRaider", name = "Tomb Raider", text = "Open a chest deep in the Sand King's tomb", merit = 40, test = function(r) return r.kingChest == true end },
	{ id = "Mirage", name = "Mirage", text = "Find the snowman in the desert", merit = 30, test = function(r) return r.snowman == true end },
	{ id = "JackalHunter", name = "Jackal Hunter", text = "Bring down 10 jackals in one caravan", merit = 35, test = function(r) return (r.jackals or 0) >= 10 end },
}
Progress.ACH_BY = {}
for i, a in Progress.ACHIEVEMENTS do
	a.order = i
	Progress.ACH_BY[a.id] = a
end

-- new achievements for this tally: list of ids not yet in `have`
function Progress.newAchievements(have, run, stats)
	local out = {}
	for _, a in Progress.ACHIEVEMENTS do
		if not have[a.id] and a.test(run, stats) then
			table.insert(out, a.id)
		end
	end
	return out
end

-- merit a caravan pays (achievement merit comes on top)
Progress.MERIT = { km = 3, oasis = 15, night = 10, arrive = 60, revive = 20 }
function Progress.meritFor(run): number
	local M = Progress.MERIT
	local m = math.floor(run.km) * M.km + run.oases * M.oasis + run.nights * M.night + run.revives * M.revive
	if run.arrived then
		m += M.arrive
	end
	return m
end

-- return reasons: the first caravan of each (UTC) day pays double merit, travelling with others pays a quarter more
Progress.DAILY_MUL = 2
Progress.PARTY_MUL = 1.25

function Progress.dayOf(t: number): number
	return math.floor(t / 86400)
end

-- merit with the bonuses, and their labels for the summary
function Progress.withBonus(base: number, party: number, firstToday: boolean): (number, { string })
	local m, tags = base, {}
	if base > 0 and party >= 2 then
		m *= Progress.PARTY_MUL
		table.insert(tags, "caravan +25%")
	end
	if base > 0 and firstToday then
		m *= Progress.DAILY_MUL
		table.insert(tags, "daily x2")
	end
	return math.floor(m + 0.5), tags
end

function Progress.newTally()
	return { km = 0, oases = 0, nights = 0, found = 0, sold = 0, silver = 0, best = nil, bestValue = 0, revives = 0, deaths = 0, fires = 0, stormKm = 0, arrived = false, party = 1, lost = 0, time = 0, beats = 0, cracks = 0, wanderer = 0, jackals = 0, kingChest = false, snowman = false }
end

return Progress
