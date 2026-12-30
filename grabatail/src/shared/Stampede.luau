--!strict
local EVERY, LAST, SKY, NTH = 480, 90, 180, 12
local WEEK, SATURDAY, LONG = 604800, 2 * 86400 + 17 * 3600, 1800

local Stampede = { Every = EVERY, Last = LAST }

Stampede.Kinds = {
	{ Name = "Lucky Stampede", Line = "3x rare looks", Color = "8dff3a", Icon = "EvLucky" },
	{ Name = "Golden Stampede", Line = "3x road coins", Color = "ffcf2e", Icon = "EvGold" },
	{ Name = "Giant Stampede", Line = "3x big animals", Color = "ff5fa2", Icon = "EvGiant" },
	{ Name = "Meteor Shower", Line = "Catch the glowing one", Color = "9a6bff", Icon = "EvMeteor" },
	{ Name = "Saturday Stampede", Line = "Everything at once", Color = "ff9a2e", Icon = "EvParty" },
	{ Name = "Thunder Storm", Line = "5x Shocked pets", Color = "ffd21f", Icon = "EvStorm" },
	{ Name = "Black Hole", Line = "5x Void pets", Color = "c04bff", Icon = "EvHole" },
	{ Name = "Pet Escape", Line = "Hold Throw for 2s in the lobby!", Color = "ff9427", Icon = "EscapeBadge" },
	{ Name = "Jar", Line = "Donate at the paw. Everyone shares the pot!", Color = "ffbe33", Icon = "CoinPile" },
}
local skies = { [3] = 6, [7] = 4, [11] = 7 }
Stampede.Luck = { true, false, false, false, true, false, false, false, false } :: { boolean }
Stampede.Coins = { false, true, false, false, true, false, false, false, false } :: { boolean }
Stampede.Look = { [6] = 9, [7] = 11 } :: { [number]: number }
Stampede.Times = 5
Stampede.Giant = { false, false, true, false, true, false, false, false, false } :: { boolean }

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

local function sky(round: number): number?
	return skies[round % NTH]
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
	local last = if sky(now // EVERY) then SKY else LAST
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
	return sky(round) or round % 3 + 1
end

function Stampede.round(now: number): number
	local till = workspace:GetAttribute("WildTill")
	return if type(till) == "number" and now < till then math.floor(till) else now // EVERY
end

return Stampede
