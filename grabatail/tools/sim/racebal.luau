local Play = require("./play")
local Race = Play.shared("Race")
local last = Race.Limit / Race.Step
local wins, times, all = { 0, 0, 0 }, { 0, 0, 0 }, 40
for seed = 1, all do
	local course = Race.course(seed * 131)
	local rows = {}
	for seat = 1, 6 do
		local trait = (seat + seed) % 3 + 1
		local racer = Race.start(seat, trait)
		Race.run(racer, course, Race.bot(seed, seat, course, trait, 0.85), last)
		rows[seat] = { Seat = seat, Racer = racer, Trait = trait }
		times[trait] += racer.Done or 99999
	end
	wins[rows[Race.order(rows)[1]].Trait] += 1
end
print("wins per trait", wins[1], wins[2], wins[3], "mean time", times[1] / all / 60, times[2] / all / 60, times[3] / all / 60)
for _, skill in { 0, 0.4, 0.6, 0.85, 1 } do
	local sum, low, high, many, hits, boosts, tricks = 0, 1e9, 0, 0, 0, 0, 0
	for seed = 1, 30 do
		local course = Race.course(seed * 131)
		local racer = Race.start(3, 1)
		local turns = Race.bot(seed, 3, course, 1, skill)
		Race.run(racer, course, turns, last)
		local t = (racer.Done or 1e5) / 30
		sum += t; low = math.min(low, t); high = math.max(high, t); many += #turns; hits += racer.Hits; boosts += racer.Boosts; tricks += racer.Tricks
	end
	print("skill", skill, string.format("mean %.1f (%.1f to %.1f) turns %d hits %.1f boosts %.1f tricks %.1f", sum / 30, low, high, many / 30, hits / 30, boosts / 30, tricks / 30))
end
local function solo(name, turns, seed, watch)
	local course = Race.course(seed or 9)
	local racer = Race.start(3, 1)
	local walls, tick = 0, 0
	while not racer.Done and racer.Step < last do
		Race.tick(racer, course, turns)
		if racer.LastAt == racer.Step then
			walls += if racer.Last == "Wall" then 1 else 0
			if watch then
				print("  ", racer.Step, math.floor(racer.S), racer.Last, string.format("u %.1f y %.1f v %.0f", racer.U, racer.Y, racer.V))
			end
		end
	end
	print(name, (racer.Done or 0) / 30, "walls", walls, "hits", racer.Hits, "boosts", racer.Boosts)
end
solo("idle", {}, 9, true)
local drift = {}
for step = 40, 1500, 44 do
	table.insert(drift, { Step = step, Code = Race.code(if step % 88 == 40 then 1 else -1, true) })
	table.insert(drift, { Step = step + 26, Code = 2 })
end
solo("snake", drift)
for _, gap in Race.Gaps do
	print("gap", gap[1], gap[2], "lip", Race.height(gap[1]), "land", Race.height(gap[2]))
end
print("items", #Race.course(9).Items)
