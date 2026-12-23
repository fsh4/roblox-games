--!strict
local EVERY, LAST = 480, 90

local Stampede = { Every = EVERY, Last = LAST }

Stampede.Kinds = {
	{ Name = "Lucky Stampede", Line = "3x rare looks", Color = "8dff3a", Icon = "Clover" },
	{ Name = "Golden Stampede", Line = "3x road coins", Color = "ffcf2e", Icon = "Coin" },
	{ Name = "Giant Stampede", Line = "3x big animals", Color = "ff5fa2", Icon = "Up" },
}

function Stampede.at(now: number): (boolean, number)
	local t = now % EVERY
	if t < LAST then
		return true, LAST - t
	end
	return false, EVERY - t
end

function Stampede.kind(now: number): number
	local round = now // EVERY + (if now % EVERY < LAST then 0 else 1)
	return round % #Stampede.Kinds + 1
end

return Stampede
