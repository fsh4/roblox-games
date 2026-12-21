-- The daily gift: one small thing per day, seven in a row, then it starts over. A missed day never resets anything,
-- the next gift simply waits. Pure data and rules, shared by the server (pays) and the client (draws).
local Daily = {}

Daily.NUDGE_AFTER = 20 -- seconds in the lobby before the one quiet line that says it is ready
Daily.COOLDOWN = 1

-- silver, or lobby supplies (ids from Shop.ITEMS)
Daily.GIFTS = {
	{ silver = 40 },
	{ silver = 60 },
	{ item = "bandage", n = 2 },
	{ silver = 80 },
	{ item = "torch", n = 2 },
	{ silver = 120 },
	{ silver = 250 },
}

function Daily.day(t: number): number
	return math.floor(t / 86400)
end

-- which of the seven comes next after `count` claims
function Daily.slot(count: number): number
	return count % #Daily.GIFTS + 1
end

function Daily.ready(lastDay: number, now: number): boolean
	return Daily.day(now) > lastDay
end

-- seconds until the next gift (midnight UTC)
function Daily.left(now: number): number
	return 86400 - now % 86400
end

function Daily.leftText(now: number): string
	local m = math.ceil(Daily.left(now) / 60)
	return if m >= 60 then string.format("%dh %dm", m // 60, m % 60) else string.format("%dm", m)
end

-- take today's gift out of a profile's data; returns its slot, or nil when it was taken already
function Daily.claim(d, now: number, maxEach: number): number?
	if not Daily.ready(d.DailyDay, now) then
		return nil
	end
	local slot = Daily.slot(d.DailyCount)
	local g = Daily.GIFTS[slot]
	d.DailyDay = Daily.day(now)
	d.DailyCount += 1
	if g.silver then
		d.Silver += g.silver
	else
		d.Supplies[g.item] = math.min((d.Supplies[g.item] or 0) + g.n, maxEach)
	end
	return slot
end

return Daily
