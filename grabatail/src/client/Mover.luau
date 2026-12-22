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
		for i = #parts, n + 1, -1 do
			parts[i] = nil :: any
			frames[i] = nil :: any
		end
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	n = 0
end

return Mover
