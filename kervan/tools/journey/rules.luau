-- Offline check of the journey plan rules over many seeds: lune run tools/journey/rules.luau [count]
local process = require("@lune/process")
local Journey = require("../../src/shared/Journey")
local V = Journey.Vector3
local n = tonumber(process.args[1]) or 30
local bad = {}
for seed = 1, n do
	local sp = Journey.spine(seed * 7919)
	local plan = Journey.plan(sp, seed * 7919)
	for i, st in plan.stops do
		local alat = math.abs(st.place.lat)
		if alat < 60 or alat > 150 then table.insert(bad, "stop lat " .. alat) end
		if i > 1 then
			local gap = (st.s - plan.stops[i - 1].s) / Journey.KM
			if gap < 2 or gap > 5.2 then table.insert(bad, string.format("seed %d stop gap %.1f", seed, gap)) end
		end
	end
	local balat = math.abs(plan.big.lat)
	if balat < 200 or balat > 400 then table.insert(bad, "big lat " .. balat) end
	local big = {}
	for _, p in plan.places do
		local alat = math.abs(p.lat)
		if p.tier == 0 and p.kind ~= "Signpost" and p.kind ~= "Milestone" and Journey.FAR_R[p.kind] == nil and (alat < 10 or alat > 40) then
			table.insert(bad, p.kind .. " roadside lat " .. alat)
		end
		if Journey.FAR_R[p.kind] then
			local _, plat = Journey.project(sp, V.new(p.x, 0, p.z))
			if math.abs(plat) < 140 then table.insert(bad, p.kind .. " far close " .. plat) end
		end
		if p.tier >= 1 or Journey.FAR_R[p.kind] then
			for _, q in big do
				local need = p.r + q.r
				if (p.x - q.x) ^ 2 + (p.z - q.z) ^ 2 < need * need and not (p.tier == 3 or q.tier == 3) then
					table.insert(bad, string.format("seed %d %s(%.0f,%.0f) overlaps %s(%.0f,%.0f)", seed, p.kind, p.s, p.lat, q.kind, q.s, q.lat))
				end
			end
			table.insert(big, p)
		end
	end
end
print(#bad .. " problems")
for i = 1, math.min(#bad, 15) do print(bad[i]) end
