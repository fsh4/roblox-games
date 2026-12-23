--!strict
local Workspace = game:GetService("Workspace")

local Mover = {}
local parts: { BasePart } = {}
local frames: { CFrame } = {}
local n = 0

function Mover.put(part: BasePart, cf: CFrame)
	n += 1
	parts[n] = part
	frames[n] = cf
end

function Mover.flush()
	if n > 0 then
		local items, spots = parts, frames
		parts, frames, n = {}, {}, 0
		Workspace:BulkMoveTo(items, spots, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Mover
