--!strict
export type Mark = { Id: number, Best: number }

local Week = {}
Week.Prize = { Potion = "Ultra", Minutes = 60, Coins = 10000, Hours = 2 }

local DAY = 86400
local SPAN = 7 * DAY
local MONDAY = 4 * DAY

function Week.at(now: number): number
	return math.floor((now - MONDAY) / SPAN)
end

function Week.from(week: number): number
	return MONDAY + week * SPAN
end

function Week.left(now: number): number
	return Week.from(Week.at(now) + 1) - now
end

function Week.best(mark: Mark?, now: number): number
	return if mark and mark.Id == Week.at(now) then mark.Best else 0
end

function Week.show(now: number): string
	local left = Week.left(now)
	local days, hours = left // DAY, left % DAY // 3600
	return if days > 0 then string.format("Resets in %dd %dh", days, hours) elseif hours > 0 then string.format("Resets in %dh %dm", hours, left % 3600 // 60) else string.format("Resets in %dm", math.max(math.ceil(left / 60), 1))
end

return Week
