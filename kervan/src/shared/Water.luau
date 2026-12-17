--!strict
-- v27 oasis water: the ponds, pools and streams of the journey's stops (parts named "Water"). You can walk into
-- them: you splash, it cools you (by day that is a relief, at night it chills), you stay wet a while after; a
-- camel standing in one drinks its fill and gets a treat once a visit; small birds come down to the edge to drink.
local Water = {}

Water.COOL = 6 -- degrees cooler while you stand in water
Water.WET = 25 -- seconds you stay wet after you come out
Water.WET_COOL = 3 -- degrees cooler while still wet
Water.DRINK = 4 -- camel energy a second while it stands still in water
Water.TREAT = 15 -- energy a camel's first drink at a pond gives at once
Water.MIN_AREA = 30 -- smaller water (a trough, a bucket) is not a pond
Water.BELOW = 2.5 -- a point this far under the surface still counts as in it
Water.ABOVE = 7 -- and this far above (a camel's middle, a player's waist)

-- how much of a part is open water: troughs and buckets are too small to wade in
function Water.area(part: BasePart): number
	if part:IsA("Part") and part.Shape == Enum.PartType.Cylinder then
		local r = part.Size.Y / 2
		return math.pi * r * r
	end
	return part.Size.X * part.Size.Z
end

function Water.big(part: BasePart): boolean
	return part.Name == "Water" and (part:GetAttribute("Pond") ~= nil or Water.area(part) >= Water.MIN_AREA)
end

-- v28: one pond is many marker blocks; a camel's treat and a bird's visit go by the pond, not the block
function Water.pondOf(part: BasePart): any
	return part:GetAttribute("Pond") or part
end

-- the Terrain water for a marker: a little wider than the marker, never above its top
Water.FILL_PAD = 1
function Water.fill(part: BasePart): (CFrame, Vector3)
	return part.CFrame, Vector3.new(part.Size.X + Water.FILL_PAD * 2, part.Size.Y, part.Size.Z + Water.FILL_PAD * 2)
end

-- how the oasis water looks (Terrain's water settings): clear green-blue, small quick ripples
Water.LOOK = {
	color = Color3.fromRGB(34, 128, 128),
	transparency = 0.45,
	reflectance = 0.55,
	waveSize = 0.12,
	waveSpeed = 9,
}

-- the height of the water's surface
function Water.top(part: BasePart): number
	local half = if part:IsA("Part") and part.Shape == Enum.PartType.Cylinder then part.Size.X / 2 else part.Size.Y / 2
	return part.Position.Y + half
end

-- is pos inside the water's footprint (and near its surface)?
function Water.inside(part: BasePart, pos: Vector3, pad: number?): boolean
	local top = Water.top(part)
	if pos.Y < top - Water.BELOW or pos.Y > top + Water.ABOVE then
		return false
	end
	local l = part.CFrame:PointToObjectSpace(pos)
	local edge = pad or 0
	if part:IsA("Part") and part.Shape == Enum.PartType.Cylinder then
		local r = part.Size.Y / 2 + edge
		return l.Y * l.Y + l.Z * l.Z <= r * r
	end
	return math.abs(l.X) <= part.Size.X / 2 + edge and math.abs(l.Z) <= part.Size.Z / 2 + edge
end

-- the water part pos stands in, if any
function Water.find(list: { [BasePart]: any }, pos: Vector3): BasePart?
	for part in list do
		if part.Parent and Water.inside(part, pos) then
			return part
		end
	end
	return nil
end

-- degrees of cooling for someone in water or still wet
function Water.cool(inWater: boolean, wet: boolean): number
	if inWater then
		return Water.COOL
	elseif wet then
		return Water.WET_COOL
	end
	return 0
end

-- a spot on the edge of a pond (dry ground just outside the water) for a bird to drink from; nil if none found
function Water.edge(list: { [BasePart]: any }, part: BasePart, roll: () -> number): Vector3?
	local top = Water.top(part)
	for _ = 1, 10 do
		local a = roll() * math.pi * 2
		local r = if part:IsA("Part") and part.Shape == Enum.PartType.Cylinder then part.Size.Y / 2 else math.min(part.Size.X, part.Size.Z) / 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local at = Vector3.new(part.Position.X, top, part.Position.Z) + dir * (r - 0.6)
		local out = at + dir * 1.6
		if Water.find(list, out + Vector3.new(0, 0.5, 0)) == nil then
			return at
		end
	end
	return nil
end

return Water
