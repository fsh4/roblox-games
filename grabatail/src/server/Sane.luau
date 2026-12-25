--!strict
local Sane = {}

function Sane.finite(value: any): boolean
	return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function sound(value: any, depth: number, left: { number }): boolean
	left[1] -= 1
	if left[1] < 0 then
		return false
	end
	local kind = type(value)
	if kind == "number" then
		return Sane.finite(value)
	elseif kind == "string" then
		return #value <= 300
	elseif kind == "table" then
		if depth <= 0 then
			return false
		end
		for key, item in value do
			if not sound(key, 0, left) or not sound(item, depth - 1, left) then
				return false
			end
		end
	end
	return true
end

function Sane.sound(...: any): boolean
	local count = select("#", ...)
	if count > 8 then
		return false
	end
	local left = { 320 }
	for index = 1, count do
		if not sound((select(index, ...)), 2, left) then
			return false
		end
	end
	return true
end

return Sane
