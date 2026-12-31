--!strict
local Conga = { Need = 8, From = 4, Step = 27, Close = 7, Wide = 10, Wave = 21, Hop = 1.5, Pay = 4 }

function Conga.lane(s: number): number
	return math.sin(s / Conga.Wave) * Conga.Wide
end

function Conga.hop(clock: number, k: number): number
	return math.abs(math.sin(clock * 5.2 + k * 0.9)) * Conga.Hop
end

function Conga.count(line: number, last: number, k: number, how: string): (number, number)
	if how ~= "Land" then
		return line // 2, last
	elseif k <= last or k > 4000 then
		return line, last
	end
	return line + 1, k
end

return Conga
