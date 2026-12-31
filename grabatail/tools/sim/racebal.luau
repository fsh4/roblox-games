local Play = require("./play")
local Race = Play.shared("Race")
local wins, times, all = { 0, 0, 0 }, { 0, 0, 0 }, {}
for seed = 1, 400 do
	local course = Race.course(seed * 131)
	local rows = {}
	for seat = 1, 6 do
		local trait = (seat + seed) % 3 + 1
		local racer = Race.start(seat, trait)
		Race.run(racer, course, Race.bot(seed, seat, course, trait, 0.85), Race.Limit / Race.Step)
		rows[seat] = { Seat = seat, Racer = racer, Trait = trait }
		times[trait] += racer.Done or 99999
	end
	wins[rows[Race.order(rows)[1]].Trait] += 1
end
print("wins per trait", wins[1], wins[2], wins[3], "mean time", times[1] / 800 / 30, times[2] / 800 / 30, times[3] / 800 / 30)
for _, skill in { 0, 0.4, 0.6, 0.8, 1 } do
	local sum, low, high = 0, 1e9, 0
	for seed = 1, 100 do
		local course = Race.course(seed * 131)
		local racer = Race.start(3, 1)
		Race.run(racer, course, Race.bot(seed, 3, course, 1, skill), Race.Limit / Race.Step)
		local t = (racer.Done or 1e5) / 30
		sum += t; low = math.min(low, t); high = math.max(high, t)
	end
	print("skill", skill, "mean", sum / 100, low, high)
end
local racer = Race.start(3, 1)
Race.run(racer, Race.course(9), {}, 1800)
print("idle", (racer.Done or 0) / 30, "rows", #Race.course(9).Rows, "items", #Race.course(9).Items)
