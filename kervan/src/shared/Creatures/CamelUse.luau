-- Which camel controls make sense for a traveller right now. Pure rules over the attributes every camel carries
-- (server: CamelService), used by the client's prompts and phone button and unit tested in tests/step35_buttons.
local Config = require(script.Parent.Parent.Config)

local C = Config.CAMEL
local CamelUse = {}

local function flatGap(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
CamelUse.flatGap = flatGap

local function num(model: Instance, name: string): number
	return (model:GetAttribute(name) :: number?) or 0
end

-- your own camel with its saddle free, or a friend's with the seat behind the rider free
function CamelUse.canBoard(model: Instance, userId: number): boolean
	local owner = num(model, "OwnerId")
	if owner == 0 or model:GetAttribute("Down") or not model:FindFirstChild("Pillion") then
		return false
	end
	if owner == userId then
		return num(model, "RiderId") == 0
	end
	return num(model, "GuestId") == 0
end

-- the phone's camel button for someone standing at pos: "ride" and the camel, "call" and yours, or nil (hidden).
-- Between two camels in reach yours wins; CALL shows only from where the camel can hear you.
function CamelUse.button(folder: Instance, camelName: string?, userId: number, pos: Vector3): (string?, Instance?)
	local best, bestRank = nil, math.huge
	local mine, gap = nil, math.huge
	for _, m in folder:GetChildren() do
		local root = m:FindFirstChild("Root") :: BasePart?
		if root then
			local d = flatGap(root.Position, pos)
			if m.Name == camelName then
				mine, gap = m, d
			end
			local rank = if num(m, "OwnerId") == userId then d - 4 else d
			if d <= C.RIDE_NEAR and rank < bestRank and CamelUse.canBoard(m, userId) then
				best, bestRank = m, rank
			end
		end
	end
	if best then
		return "ride", best
	end
	if mine and not mine:GetAttribute("Down") and gap >= C.CALL_NEAR then
		local hears = C.WHISTLE_RANGE * ((mine:GetAttribute("CallMul") :: number?) or 1)
		if gap <= hears then
			return "call", mine
		end
	end
	return nil, nil
end

-- Lead is for the rope: it shows once another traveller's camel is near enough to tie on to, on a camel whose
-- owner is away, and on the camel you already hold (to let it go). ownerAt = where a living owner stands, or nil.
function CamelUse.leadFits(model: Instance, userId: number, ownerAt: Vector3?): boolean
	if num(model, "LeaderId") == userId then
		return true
	end
	local root = model:FindFirstChild("Root") :: BasePart?
	if not root or num(model, "LeaderId") ~= 0 or num(model, "TiedTo") ~= 0 or model:GetAttribute("Down") then
		return false
	end
	if num(model, "OwnerId") ~= userId then
		return ownerAt == nil or flatGap(ownerAt, root.Position) > C.LEAD_FOR_LINE
	end
	for _, other in if model.Parent then model.Parent:GetChildren() else {} do
		local r = other:FindFirstChild("Root") :: BasePart?
		if other ~= model and r and num(other, "OwnerId") ~= 0 and flatGap(r.Position, root.Position) <= C.LEAD_FOR_LINE then
			return true
		end
	end
	return false
end

return CamelUse
