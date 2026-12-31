--!strict
local Mover = require(script.Parent.Mover)
local Rope = require(script.Parent.Rope)

local BigTail = {}
BigTail.__index = BigTail
local COUNT, BAND = 22, 3
local LONG, SWAY, CURL = 15, 2.6, 4.8
local away = CFrame.new(0, -4000, 0)

function BigTail.new(parent: Instance)
	local parts: { Part } = {}
	for index = 1, COUNT do
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.Material = Enum.Material.Plastic
		part.TopSurface = Enum.SurfaceType.Studs
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.CFrame = away
		part.Parent = parent
		parts[index] = part
	end
	return setmetatable({ Parts = parts, Thick = 2, Shown = false, Ages = {} :: { number } }, BigTail)
end

export type Tail = typeof(BigTail.new(workspace))

function BigTail.dress(self: Tail, name: string, thick: number)
	local a, b = Rope.tint(name, 1)
	self.Thick = thick
	for index, part in self.Parts do
		part.Color = if (index - 1) // BAND % 2 == 0 then a else b
	end
end

function BigTail.point(hole: Vector3, hand: number, last: number, u: number, thick: number, clock: number, calm: number): Vector3
	local straight = hole.X - last
	local s = u * (straight + LONG)
	if s < straight then
		return Vector3.new(hole.X - s, hand, hole.Z)
	end
	local k = (s - straight) / LONG
	local drop = math.clamp(k / 0.3, 0, 1)
	local low = hand + (thick * 0.5 - hand) * drop * drop * (3 - 2 * drop)
	local tip = math.clamp((k - 0.68) / 0.32, 0, 1)
	local side = math.sin(k * 8.2 - clock * 1.7) * SWAY * math.min(k * 2.4, 1) * calm
	return Vector3.new(last - k * LONG * 0.8, low + tip * tip * CURL, hole.Z + side)
end

function BigTail.draw(self: Tail, hole: Vector3, hand: number, last: number, clock: number, pulse: number, calm: number)
	local before = BigTail.point(hole, hand, last, 0, self.Thick, clock, calm)
	for index, part in self.Parts do
		local u = index / COUNT
		local after = BigTail.point(hole, hand, last, u, self.Thick, clock, calm)
		local gap = after - before
		local far = gap.Magnitude
		if far > 0.01 then
			local bump = math.max(0, 1 - math.abs(u - pulse) * 7) * 0.24
			local body = 1 - 0.34 * math.max(0, u - 0.45) / 0.55
			local wide = self.Thick * (if index >= COUNT - 1 then 1.12 else body) * (1 + bump)
			local size = Vector3.new(wide, wide, far + wide * 0.5)
			if (part.Size - size).Magnitude > 0.03 then
				part.Size = size
			end
			Mover.put(part, CFrame.lookAt((before + after) / 2, after))
		end
		before = after
	end
	self.Shown = true
end

function BigTail.hide(self: Tail)
	if self.Shown then
		self.Shown = false
		for _, part in self.Parts do
			Mover.put(part, away)
		end
	end
end

return BigTail
