--!strict
export type Season = { Animal: string, Name: string, From: number, Till: number }

local Season = {}

Season.List = {
	{ Animal = "Reindeer", Name = "Winter", From = 1764547200, Till = 1799971200 },
} :: { Season }

function Season.on(now: number): Season?
	for _, row in Season.List do
		if now >= row.From and now < row.Till then
			return row
		end
	end
	return nil
end

function Season.now(now: number): string?
	local row = Season.on(now)
	return if row then row.Animal else nil
end

return Season
