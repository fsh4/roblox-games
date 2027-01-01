--!strict
export type Kind = { Name: string, Line: string, Color: string, Icon: string, Lane: string, Rate: number, Long: number }
export type Live = { Kind: number, Left: number, Till: number, Id: number, Called: boolean }
export type Call = { Kind: number, From: number, Till: number, Id: number, Mute: boolean }
type Lane = { Every: number, Shift: number, Seed: number }

local WEEK, SATURDAY, PARTY = 604800, 2 * 86400 + 17 * 3600, 5

local Stampede = {}
Stampede.Attribute = "EventCalls"
Stampede.Lanes = {
	Road = { Every = 480, Shift = 0, Seed = 11 },
	Sky = { Every = 1200, Shift = 60, Seed = 23 },
	Lobby = { Every = 1200, Shift = 360, Seed = 37 },
} :: { [string]: Lane }

Stampede.Kinds = {
	{ Name = "Lucky Stampede", Line = "3x rare looks", Color = "8dff3a", Icon = "EvLucky", Lane = "Road", Rate = 40, Long = 90 },
	{ Name = "Golden Stampede", Line = "2x ride coins", Color = "ffcf2e", Icon = "EvGold", Lane = "Road", Rate = 35, Long = 90 },
	{ Name = "Giant Stampede", Line = "3x big animals", Color = "ff5fa2", Icon = "EvGiant", Lane = "Road", Rate = 25, Long = 90 },
	{ Name = "Meteor Shower", Line = "Catch the glowing one", Color = "9a6bff", Icon = "EvMeteor", Lane = "Sky", Rate = 40, Long = 180 },
	{ Name = "Saturday Stampede", Line = "Everything at once", Color = "ff9a2e", Icon = "EvParty", Lane = "Admin", Rate = 0, Long = 1800 },
	{ Name = "Thunder Storm", Line = "5x Shocked pets", Color = "ffd21f", Icon = "EvStorm", Lane = "Sky", Rate = 35, Long = 180 },
	{ Name = "Black Hole", Line = "5x Void pets", Color = "c04bff", Icon = "EvHole", Lane = "Sky", Rate = 25, Long = 180 },
	{ Name = "Pet Escape", Line = "Throw them back on the road!", Color = "ff9427", Icon = "EvEscape", Lane = "Lobby", Rate = 22, Long = 120 },
	{ Name = "Coin Jar", Line = "Fill it together, everyone earns!", Color = "ffbe33", Icon = "EvJar", Lane = "Admin", Rate = 0, Long = 120 },
	{ Name = "Tail Tug", Line = "Pull it out together!", Color = "ff7a4a", Icon = "EvTug", Lane = "Lobby", Rate = 22, Long = 120 },
	{ Name = "Conga Line", Line = "8 leaps in a row = shiny pet", Color = "ff6fd0", Icon = "EvConga", Lane = "Road", Rate = 35, Long = 90 },
	{ Name = "Pet Race", Line = "Race your own pet!", Color = "39c8ff", Icon = "EvRace", Lane = "Lobby", Rate = 32, Long = 120 },
	{ Name = "Sleeping Giant", Line = "Sneak past it, grab an egg!", Color = "a58bff", Icon = "EvGiantNap", Lane = "Lobby", Rate = 24, Long = 120 },
	{ Name = "Yin Yang", Line = "10x Yin Yang pets", Color = "f4f1ff", Icon = "YinYang", Lane = "Sky", Rate = 12, Long = 180 },
	{ Name = "Gym Party", Line = "Train together: 2x Grip!", Color = "ffb02e", Icon = "EvPower", Lane = "Lobby", Rate = 26, Long = 180 },
	{ Name = "Slumber Party", Line = "Rare pets asleep on the road", Color = "8fb4ff", Icon = "EvSlumber", Lane = "Road", Rate = 30, Long = 90 },
	{ Name = "Bubble Bath", Line = "5x Candy pets, 5x potions", Color = "ff9ad5", Icon = "EvBath", Lane = "Sky", Rate = 40, Long = 180 },
} :: { Kind }
Stampede.Escape, Stampede.Jar, Stampede.Meteor, Stampede.Tug, Stampede.Conga = 8, 9, 4, 10, 11
Stampede.Race, Stampede.Heist, Stampede.Duo, Stampede.Power, Stampede.Slumber = 12, 13, 14, 15, 16
Stampede.Bath = 17

local LUCKY = { [1] = true, [PARTY] = true }
local COINS = { [2] = true, [PARTY] = true }
local GIANT = { [3] = true, [PARTY] = true }
Stampede.Look = { [6] = 9, [7] = 11, [14] = 10, [17] = 5 } :: { [number]: number }
Stampede.Heat = { [6] = 5, [7] = 5, [14] = 10, [17] = 5 } :: { [number]: number }

local text: string?
local calls: { Call } = {}
local pools: { [string]: { number } } = {}
for index, kind in Stampede.Kinds do
	if Stampede.Lanes[kind.Lane] and kind.Rate > 0 then
		pools[kind.Lane] = pools[kind.Lane] or {}
		table.insert(pools[kind.Lane], index)
	end
end

function Stampede.pack(list: { Call }): string
	local out = {}
	for _, call in list do
		table.insert(out, string.format("%d,%.2f,%.2f,%d,%d", call.Kind, call.From, call.Till, call.Id, if call.Mute then 1 else 0))
	end
	return table.concat(out, "|")
end

function Stampede.unpack(line: string): { Call }
	local out: { Call } = {}
	for row in string.gmatch(line, "[^|]+") do
		local kind, from, till, id, mute = string.match(row, "^(%d+),([%d%.]+),([%d%.]+),(%d+),([01])$")
		local k = tonumber(kind)
		if k and (Stampede.Kinds[k] or (k == 0 and mute == "1")) then
			table.insert(out, { Kind = k, From = tonumber(from) :: number, Till = tonumber(till) :: number, Id = tonumber(id) :: number, Mute = mute == "1" })
		end
	end
	return out
end

local function called(): { Call }
	local line = workspace:GetAttribute(Stampede.Attribute)
	if line ~= text then
		text = line :: any
		calls = if type(line) == "string" then Stampede.unpack(line) else {}
	end
	return calls
end

local function roll(lane: string, round: number): (number, number)
	local rng = Random.new(Stampede.Lanes[lane].Seed * 1000003 + round)
	rng:NextNumber()
	local first, second = rng:NextNumber(), rng:NextNumber()
	local function pick(dice: number, skip: number?): number
		local sum = 0
		for _, index in pools[lane] do
			sum += if index == skip then 0 else Stampede.Kinds[index].Rate
		end
		local edge = 0
		for _, index in pools[lane] do
			edge += if index == skip then 0 else Stampede.Kinds[index].Rate
			if dice * sum < edge then
				return index
			end
		end
		return pools[lane][1]
	end
	local main = pick(first)
	return main, if #pools[lane] > 1 then pick(second, main) else main
end

local picked: { [string]: { Round: number, Kind: number } } = {}
function Stampede.pick(lane: string, round: number): number
	local old = picked[lane]
	if old and old.Round == round then
		return old.Kind
	end
	local main, other = roll(lane, round)
	local kind = if main == roll(lane, round - 1) then other else main
	picked[lane] = { Round = round, Kind = kind }
	return kind
end

function Stampede.rides(kind: number): boolean
	return Stampede.Kinds[kind].Lane ~= "Lobby" and kind ~= Stampede.Jar
end

function Stampede.weekend(now: number): number
	return (now - SATURDAY) % WEEK
end

local seen = { At = -1, Text = nil :: string?, List = {} :: { Live } }
function Stampede.live(now: number): { Live }
	local rows = called()
	if seen.At == now and seen.Text == text then
		return seen.List
	end
	local best: { [number]: Live } = {}
	local muted: { [number]: number } = {}
	for _, call in rows do
		if call.Mute and now >= call.From and now < call.Till then
			muted[call.Kind] = math.max(muted[call.Kind] or 0, call.Id)
		end
	end
	local function put(kind: number, till: number, id: number, byHand: boolean)
		local mute = math.max(muted[0] or -1, muted[kind] or -1)
		if (if byHand then id >= mute else mute < 0) and (not best[kind] or best[kind].Till < till) then
			best[kind] = { Kind = kind, Left = till - now, Till = till, Id = id, Called = byHand }
		end
	end
	for lane, info in Stampede.Lanes do
		local t = now - info.Shift
		local round = t // info.Every
		local kind = Stampede.pick(lane, round)
		local from = round * info.Every + info.Shift
		if now - from < Stampede.Kinds[kind].Long then
			put(kind, from + Stampede.Kinds[kind].Long, from, false)
		end
	end
	local since = Stampede.weekend(now)
	if since < Stampede.Kinds[PARTY].Long then
		put(PARTY, now - since + Stampede.Kinds[PARTY].Long, math.floor(now - since + 0.5), false)
	end
	for _, call in rows do
		if not call.Mute and now >= call.From and now < call.Till then
			put(call.Kind, call.Till, call.Id, true)
		end
	end
	local list: { Live } = {}
	for kind = 1, #Stampede.Kinds do
		if best[kind] then
			table.insert(list, best[kind])
		end
	end
	seen = { At = now, Text = text, List = list }
	return list
end

function Stampede.find(now: number, kind: number): Live?
	for _, item in Stampede.live(now) do
		if item.Kind == kind then
			return item
		end
	end
	return nil
end

function Stampede.next(now: number, lane: string): (number, number)
	local info = Stampede.Lanes[lane]
	local round = (now - info.Shift) // info.Every + 1
	local main, other = roll(lane, round)
	return if main == roll(lane, round - 1) then other else main, round * info.Every + info.Shift - now
end

function Stampede.mask(now: number): number
	local value = 0
	for _, item in Stampede.live(now) do
		if Stampede.rides(item.Kind) then
			value += 2 ^ (item.Kind - 1)
		end
	end
	return value
end

function Stampede.has(mask: number?, kind: number): boolean
	return mask ~= nil and (mask // 2 ^ (kind - 1)) % 2 == 1
end

local function any(mask: number?, set: { [number]: boolean }): boolean
	if mask and mask > 0 then
		for kind in set do
			if Stampede.has(mask, kind) then
				return true
			end
		end
	end
	return false
end

function Stampede.lucky(mask: number?): boolean
	return any(mask, LUCKY)
end

function Stampede.coins(mask: number?): boolean
	return any(mask, COINS)
end

function Stampede.giant(mask: number?): boolean
	return any(mask, GIANT)
end

function Stampede.conga(mask: number?): boolean
	return Stampede.has(mask, Stampede.Conga)
end

function Stampede.slumber(mask: number?): boolean
	return Stampede.has(mask, Stampede.Slumber)
end

function Stampede.heat(mask: number?, look: number): number
	if mask and mask > 0 then
		for kind, index in Stampede.Look do
			if index == look and Stampede.has(mask, kind) then
				return Stampede.Heat[kind]
			end
		end
	end
	return 1
end

return Stampede
