local Play = require("./play")
local Random = require("./engine").Random
local Story, Animals = Play.shared("Story"), Play.shared("Animals")
local count, N, odd = {}, 200000, 0
local rng = Random.new(7)
for _ = 1, N do
	local name = Story.call(rng, Story.Star, 1, 0, 1)
	count[name] = (count[name] or 0) + 1
end
local sum = 0
for _, row in Story.Stars do
	sum += row.Odds
	local got = (count[row.Pet] or 0) / N
	local ok = math.abs(got - row.Odds) < 0.01 and Animals.ByName[row.Pet].Called ~= nil
	odd += if ok then 0 else 1
	print(if ok then "ok  " else "FAIL", row.Pet, string.format("want %.1f%% got %.1f%% index 1 in %d", row.Odds * 100, got * 100, 1 / Animals.ByName[row.Pet].Called + 0.5))
end
print("stars sum", sum, "problems", if math.abs(sum - 1) < 1e-9 then odd else odd + 1)
