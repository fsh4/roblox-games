local process = require("@lune/process")
local Play = require("./play")
local Worlds, Sim = Play.shared("Worlds"), Play.shared("Sim")
local skill = tonumber(process.args[1] or 0.6)
for world = 1, 6 do
	local start = Worlds.List[world].From
	local trained = ({ 300, 2500, 9000, 34000, 110000, 420000 })[world]
	local low, before, count, far, time, leaps, over = 0, 0, 0, {}, 0, 0, 0
	for seed = 1, 24 do
		local step, last, wait, held, worst = Sim.step, nil, nil, 0, 1e9
		Sim.step = function(self, dt, steer)
			local phase = self.Phase
			if phase == "Drag" then
				last = self.VS
			end
			step(self, dt, steer)
			over = math.max(over, self.Top - self.Start - self.Clock * 175)
			if phase == "Leap" and self.Phase == "Drag" then
				wait, held, worst = 1.2, last or 0, 1e9
			elseif wait and self.Phase == "Drag" then
				wait -= dt
				worst = math.min(worst, self.VS)
				if wait <= 0 then
					wait = nil
					if held > 5 then
						low += worst
						before += held
						count += 1
					end
				end
			else
				wait = nil
			end
		end
		local sim = Play.run(seed, skill, { trained = trained, tails = { Pig = 1, Cow = 1, Zebra = 1 }, glove = "Bare" }, start, false)
		Sim.step = step
		table.insert(far, sim.Top - start)
		time += sim.Clock / 24
		leaps += sim.Leaps / 24
	end
	table.sort(far)
	print(string.format("%-8s far %d..%d..%d  time %.0f  leaps %.1f  speed kept after a swap %.0f%%  over cap %.0f", Worlds.List[world].Name, far[3], far[12], far[22], time, leaps, low / math.max(before, 1) * 100, over))
end
