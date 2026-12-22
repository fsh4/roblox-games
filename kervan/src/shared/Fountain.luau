-- The courtyard fountain in numbers, shared by the map (stone) and the client (moving water), so the streams always
-- leave from a rim and land in a bowl. Heights are above the floor it stands on, r = distance from its middle.
local Fountain = {}

Fountain.RIM_R = 9.6 -- middle of the pool's rim
Fountain.POOL = { r = 9.5, rim = 9.6, y = 1.75 } -- each water disc reaches under its rim, corners too, and stays inside it
Fountain.LOWER = { r = 3.75, y = 6.15, rim = 3.7 }
Fountain.UPPER = { r = 1.84, y = 9.25, rim = 1.85 }
Fountain.NOZZLE = 10.7

-- streams: from { r, y } to { r, y } through a control point (quadratic), n of them around the middle
Fountain.STREAMS = {
	{ n = 5, from = { 0.12, 10.7 }, to = { 1.25, 9.3 }, ctrl = { 0.55, 13.4 }, width = 0.2, length = 3, into = "UPPER" },
	{ n = 7, from = { 2.12, 9.5 }, to = { 2.95, 6.2 }, ctrl = { 2.65, 9.5 }, width = 0.36, length = 3.4, into = "LOWER" },
	{ n = 10, from = { 4.05, 6.45 }, to = { 5.7, 1.8 }, ctrl = { 5.1, 6.45 }, width = 0.5, length = 4.6, into = "POOL" },
}

-- a point on a stream's path, t from 0 to 1: r, y
function Fountain.at(s, t: number): (number, number)
	local a, b, c = (1 - t) ^ 2, 2 * t * (1 - t), t * t
	return a * s.from[1] + b * s.ctrl[1] + c * s.to[1], a * s.from[2] + b * s.ctrl[2] + c * s.to[2]
end

return Fountain
