--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rigs = require(Shared.Data.AnimalRigs) :: { [string]: any }

export type Box = { Wide: number, High: number, Long: number, Middle: number }

local Fit = {}
local known: { [string]: Box } = {}

function Fit.box(name: string): Box
	local found = known[name]
	if found then
		return found
	end
	local rig = Rigs[name]
	local wide, high, near, far = 0, 0, math.huge, -math.huge
	for key, part in rig.parts do
		if string.sub(key, 1, 4) ~= "Eyes" then
			local pivot = if key == "Tail" then rig.marks.TailPivot else part.pivot
			local at = pivot + part.centre
			wide = math.max(wide, (math.abs(at.X) + part.size.X / 2) * 2)
			high = math.max(high, at.Y + part.size.Y / 2)
			near = math.min(near, at.Z - part.size.Z / 2)
			far = math.max(far, at.Z + part.size.Z / 2)
		end
	end
	local box = { Wide = wide, High = high, Long = far - near, Middle = (far + near) / 2 }
	known[name] = box
	return box
end

function Fit.scale(name: string, long: number, high: number, wide: number): number
	local box = Fit.box(name)
	return math.min(long / box.Long, high / box.High, wide / box.Wide)
end

return Fit
