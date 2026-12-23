--!strict
local Guard = { Count = 0, Last = "" }
local seen: { [string]: number } = {}

local function note(name: string, why: any)
	local text = name .. ": " .. tostring(why)
	Guard.Count += 1
	Guard.Last = text
	local count = (seen[text] or 0) + 1
	seen[text] = count
	if count == 1 then
		warn("[Guard] " .. text)
	end
end

function Guard.run(name: string, fn: (...any) -> ...any, ...: any): boolean
	local ok, why = pcall(fn, ...)
	if not ok then
		note(name, why)
	end
	return ok
end

return Guard
