-- v45 sand mounds: low drifts of sand beside the road with an old stake in them. A traveller with a shovel in hand
-- digs one open with a few strokes (the DIG button) and finds what the sand kept. A shovel lasts a few mounds.
-- The plan comes from the journey seed, so every server of the same caravan sees the same mounds.
local Mound = {}

Mound.FIRST_KM = 3
Mound.LAST_KM = 56
Mound.EVERY_KM = 5 -- one mound about this often
Mound.JITTER_KM = 1.6
Mound.LAT = { 13, 26 } -- studs from the road's centre line
Mound.STROKES = 3 -- strokes to dig one open
Mound.WEAR = 3 -- mounds a shovel digs before it breaks
Mound.REACH = 9 -- stand this close to dig
Mound.EXTRA = 0.25 -- chance of a second find

Mound.LOOT = {
	{ "Spice", 20 },
	{ "Waterskin", 14 },
	{ "Dates", 12 },
	{ "SilverPlate", 12 },
	{ "Ammo", 10 },
	{ "Lapis", 8 },
	{ "Medicine", 8 },
	{ "Pottery", 8 },
	{ "GoldCup", 3 },
	{ "CaravanSeal", 3 },
	{ "OldSword", 2 },
}

-- road distances (studs) and sides of the mounds; km = studs per km, rng returns 0..1
function Mound.plan(km: number, rng: () -> number): { { s: number, lat: number } }
	local out = {}
	local at = Mound.FIRST_KM
	while at <= Mound.LAST_KM do
		local k = at + (rng() * 2 - 1) * Mound.JITTER_KM
		local side = if rng() < 0.5 then -1 else 1
		local lat = Mound.LAT[1] + rng() * (Mound.LAT[2] - Mound.LAT[1])
		table.insert(out, { s = k * km, lat = side * lat })
		at += Mound.EVERY_KM
	end
	return out
end

-- one find from the loot table; r in 0..1
function Mound.find(r: number): string
	local total = 0
	for _, e in Mound.LOOT do
		total += e[2]
	end
	local x = r * total
	for _, e in Mound.LOOT do
		x -= e[2]
		if x <= 0 then
			return e[1]
		end
	end
	return Mound.LOOT[1][1]
end

return Mound
