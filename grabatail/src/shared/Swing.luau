--!strict
type Stage = { Half: number, Count: number }

local Swing = { Perfect = 0.38, Good = 0.74, Lead = 0.36 }

local STAGES: { Stage } = { { Half = 0.8, Count = 2 }, { Half = 0.57, Count = 2 }, { Half = 0.43, Count = 3 } }
local CALM: { Stage } = { { Half = 1.1, Count = 4 }, { Half = 0.85, Count = 2 }, { Half = 0.65, Count = 2 } }
local LATE = 0.05

function Swing.at(time: number, calm: boolean?): (number, number, number, boolean)
	local t = math.max(0, time - Swing.Lead)
	local beat = 0
	for level, stage in if calm then CALM else STAGES do
		for _ = 1, stage.Count do
			beat += 1
			if t < stage.Half then
				local x = -math.cos(t / stage.Half * math.pi)
				return if beat % 2 == 1 then x else -x, level, beat, false
			end
			t -= stage.Half
		end
	end
	return 0, 1, beat + 1, true
end

function Swing.judge(time: number, calm: boolean?): (string, number)
	local x, level, beat = Swing.at(time, calm)
	local was, _, old = Swing.at(time - LATE, calm)
	local miss = math.abs(x)
	if old == beat then
		miss = if was * x <= 0 then 0 else math.min(miss, math.abs(was))
	end
	return if miss < Swing.Perfect then "Perfect" elseif miss < Swing.Good then "Good" else "Slip", level
end

function Swing.reward(level: number, perfect: boolean): (number, number)
	local power = (level - 1) * 0.5 + (if perfect then 0.5 else 0)
	return 0.35 + power * 0.4, 1.2 + power * 0.9
end

return Swing
