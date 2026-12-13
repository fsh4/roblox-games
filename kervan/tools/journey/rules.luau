-- Offline check of the journey v3 plan rules over many seeds: lune run tools/journey/rules.luau [count]
local process = require("@lune/process")
local Journey = require("../../src/shared/Journey")
local V = Journey.Vector3
local n = tonumber(process.args[1]) or 30
local bad = {}
local total, early, late = 0, 0, 0
for seed = 1, n do
	local sp = Journey.spine(seed * 7919)
	local plan = Journey.plan(sp, seed * 7919)
	for i, l in plan.landmarks do
		local def = Journey.LANDMARKS[i]
		local alat = math.abs(l.place.lat)
		if alat < def.r + 30 or alat > def.r + 55 then table.insert(bad, l.kind .. " lat " .. alat) end
	end
	local solid = {}
	for _, p in plan.places do
		local alat = math.abs(p.lat)
		if p.tier == 1 then
			total += 1
			if p.s < sp.length / 2 then early += 1 else late += 1 end
			if alat < 22 or alat > 70 then table.insert(bad, p.kind .. " building lat " .. alat) end
		elseif p.layer == "small" and p.kind ~= "Signpost" and p.kind ~= "Milestone" and (alat < 12 or alat > 40) then
			table.insert(bad, p.kind .. " roadside lat " .. alat)
		end
		if Journey.FAR_R[p.kind] then
			local _, plat = Journey.project(sp, V.new(p.x, 0, p.z))
			if math.abs(plat) < 200 then table.insert(bad, p.kind .. " far close " .. plat) end
		end
		if p.layer == "solid" then
			for _, q in solid do
				local need = p.r + q.r
				if (p.x - q.x) ^ 2 + (p.z - q.z) ^ 2 < need * need then
					table.insert(bad, string.format("seed %d %s(%.0f,%.0f) overlaps %s(%.0f,%.0f)", seed, p.kind, p.s, p.lat, q.kind, q.s, q.lat))
				end
			end
			table.insert(solid, p)
			if p.tier < 3 then
				local _, plat = Journey.project(sp, V.new(p.x, 0, p.z))
				if math.abs(plat) - p.r < Journey.ROAD_W / 2 + 2 then table.insert(bad, p.kind .. " blocks the road") end
			end
		end
	end
end
print(string.format("%d seeds, %.1f buildings a run (first half %d, second %d), %d problems", n, total / n, early, late, #bad))
for i = 1, math.min(#bad, 15) do
	print("  " .. bad[i])
end
