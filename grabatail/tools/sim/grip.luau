local Play = require("./play")
local Sim = Play.shared("Sim")
local grab, step = Sim.grab, Sim.step
local saves, first, early, late, n, frames, inside = {}, {}, {}, {}, 0, 0, 0
Sim.grab = function(self, mount, how, miss)
	if how == "Land" then
		table.insert(first, mount.S - mount.Rear - self.S)
		n += 1
	end
	if how ~= "Land" then
		table.insert(saves, mount.S - mount.Rear - self.S)
	end
	grab(self, mount, how, miss)
end
Sim.step = function(self, dt, steer)
	step(self, dt, steer)
	if self.Phase == "Drag" and self.Mount then
		frames += 1
		if self.Rope < 1.5 then
			inside += 1
		end
	end
end
for seed = 1, 20 do
	Play.run(seed, 0.6, { trained = 9000, tails = {}, glove = "Bare" }, 0, false)
end
table.sort(first)
local function at(p) return first[math.max(1, math.floor(#first * p))] end
print(string.format("landings %d gap to the tail p5 %.1f p25 %.1f p50 %.1f p75 %.1f p95 %.1f max %.1f", n, at(0.05), at(0.25), at(0.5), at(0.75), at(0.95), at(1)))
print(string.format("rope under 1.5 studs in %.1f%% of the ride", inside / frames * 100))
table.sort(saves)
local bad = 0
for _, gap in saves do bad += if gap < 0.5 then 1 else 0 end
print(string.format("saves %d, tail still behind the hands in %d, worst %.1f", #saves, bad, saves[1] or 0))
