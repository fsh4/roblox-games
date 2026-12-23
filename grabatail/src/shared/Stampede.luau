--!strict
local EVERY, LAST = 480, 90

local Stampede = { Every = EVERY, Last = LAST }

function Stampede.at(now: number): (boolean, number)
	local t = now % EVERY
	if t < LAST then
		return true, LAST - t
	end
	return false, EVERY - t
end

return Stampede
