local Play = require("./play")
local Race = Play.shared("Race")
local course = { Items = {} }
local racer = Race.start(3, 2)
for _ = 1, 60 do Race.tick(racer, course, {}) end
racer.U = -10
local begun, from = racer.Step, racer.U
local turns = { { Step = begun + 1, Code = Race.code(2, false) }, { Step = begun + 25, Code = Race.code(-2, false) } }
racer.Turn = 1
local move, back
local top, peak = 0, -99
for _ = 1, 60 do
	Race.tick(racer, course, turns)
	local t = (racer.Step - begun) * Race.Step
	if not move and racer.U - from > 3 then move = t end
	if racer.U > peak then peak = racer.U elseif not back and racer.Step > begun + 25 then back = t - 24 * Race.Step end
	top = math.max(top, racer.W)
end
print(string.format("first 3 studs after %.2f s, turns back after %.2f s, far %.1f, lean %.2f", move or -1, back or -1, peak - from, top))
