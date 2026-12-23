--!strict
local EVERY, LAST = 480, 90

local Stampede = { Every = EVERY, Last = LAST }

Stampede.Kinds = {
	{ Name = "Lucky Stampede", Line = "3x rare looks", Color = "8dff3a", Icon = "Clover" },
	{ Name = "Golden Stampede", Line = "3x road coins", Color = "ffcf2e", Icon = "Coin" },
	{ Name = "Giant Stampede", Line = "3x big animals", Color = "ff5fa2", Icon = "Up" },
}

local function called(now: number): (number?, number)
	local till = workspace:GetAttribute("WildTill")
	if type(till) == "number" and now < till then
		return workspace:GetAttribute("WildKind") :: any, till - now
	end
	return nil, 0
end

function Stampede.at(now: number): (boolean, number)
	local kind, left = called(now)
	if kind then
		return kind > 0, left
	end
	local t = now % EVERY
	if t < LAST then
		return true, LAST - t
	end
	return false, EVERY - t
end

function Stampede.kind(now: number): number
	local kind = called(now)
	if kind and kind > 0 then
		return kind
	end
	local round = now // EVERY + (if now % EVERY < LAST then 0 else 1)
	return round % #Stampede.Kinds + 1
end

return Stampede
