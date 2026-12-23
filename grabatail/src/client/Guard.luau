--!strict
local Guard = { Count = 0, Last = "", Tell = nil :: ((string) -> ())? }
local seen: { [string]: number } = {}

function Guard.note(name: string, why: any)
	local text = name .. ": " .. tostring(why)
	Guard.Count += 1
	Guard.Last = text
	local count = (seen[text] or 0) + 1
	seen[text] = count
	if count == 1 then
		warn("[Guard] " .. text)
		local tell = Guard.Tell
		if tell then
			tell(text)
		end
	end
end

function Guard.run(name: string, fn: (...any) -> ...any, ...: any): boolean
	local ok, why = pcall(fn, ...)
	if not ok then
		Guard.note(name, why)
	end
	return ok
end

return Guard
