--!strict
local EVERY, LAST, SHOWER, NTH = 480, 90, 180, 14
local WEEK, SATURDAY, LONG = 604800, 2 * 86400 + 17 * 3600, 1800

local Stampede = { Every = EVERY, Last = LAST }

Stampede.Kinds = {
	{ Name = "Lucky Stampede", Line = "3x rare looks", Color = "8dff3a", Icon = "Clover" },
	{ Name = "Golden Stampede", Line = "3x road coins", Color = "ffcf2e", Icon = "Coin" },
	{ Name = "Giant Stampede", Line = "3x big animals", Color = "ff5fa2", Icon = "Up" },
	{ Name = "Meteor Shower", Line = "Catch the glowing one", Color = "9a6bff", Icon = "Star" },
	{ Name = "Saturday Stampede", Line = "Everything at once", Color = "ff9a2e", Icon = "Bull" },
}
Stampede.Luck = { true, false, false, false, true } :: { boolean }
Stampede.Coins = { false, true, false, false, true } :: { boolean }
Stampede.Giant = { false, false, true, false, true } :: { boolean }

local function called(now: number): (number?, number)
	local till = workspace:GetAttribute("WildTill")
	if type(till) == "number" and now < till then
		return workspace:GetAttribute("WildKind") :: any, till - now
	end
	return nil, 0
end

function Stampede.weekend(now: number): number
	return (now - SATURDAY) % WEEK
end

local function shower(round: number): boolean
	return round % NTH == 5
end

function Stampede.at(now: number): (boolean, number)
	local kind, left = called(now)
	if kind then
		return kind > 0, left
	end
	local since = Stampede.weekend(now)
	if since < LONG then
		return true, LONG - since
	end
	local t = now % EVERY
	local last = if shower(now // EVERY) then SHOWER else LAST
	if t < last then
		return true, last - t
	end
	return false, math.min(EVERY - t, WEEK - since)
end

function Stampede.kind(now: number): number
	local kind = called(now)
	if kind and kind > 0 then
		return kind
	end
	local since = Stampede.weekend(now)
	local wild, left = Stampede.at(now)
	if since < LONG or (not wild and WEEK - since <= left + 0.001) then
		return 5
	end
	local round = now // EVERY + (if wild then 0 else 1)
	return if shower(round) then 4 else round % 3 + 1
end

function Stampede.round(now: number): number
	local till = workspace:GetAttribute("WildTill")
	return if type(till) == "number" and now < till then math.floor(till) else now // EVERY
end

return Stampede
