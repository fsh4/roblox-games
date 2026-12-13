-- D2 / D3 / D4 / E1: the route of one journey. Hand-made chunks (ServerStorage.JourneyKit) are laid end to end in a
-- seeded order; each chunk is straight in its own frame (road from z = 0 to z = -Length) and the road turns a few
-- degrees at every joint. The spine is the polyline through the joints: s = studs travelled along the road.
local ok, lune = pcall(require, "@lune/roblox")
local CFrame = if ok then lune.CFrame else CFrame
local Vector3 = if ok then lune.Vector3 else Vector3

local Journey = {
	KM = 275,
	REGION_LEN = 5500,
	REGION_NAME = "Oasis Shore",
	ROAD_W = 16,
	GAP = 10, -- studs between camels in the katar
	WAIT_SLOW = 120, -- D4: a player this far from the caravan slows it ...
	WAIT_STOP = 200, -- ... and this far stops it
	NOWAIT_TIME = 90, -- "go on without waiting" lasts this long
	DEPART_TIME = 20,
	REST_TIME = 25,
	HEAD_ACCEL = 6,
	MAX_TURN = 8, -- degrees at a joint
	ORIGIN = CFrame.new(3000, 0, 0),
}

local function lcg(seed)
	local state = math.max(1, math.floor(seed) % 2147483647)
	return function()
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end
Journey.rng = lcg

-- templates: { {id, length, fixed = "first" | "last" | nil} } -> ids in the order of this run
function Journey.order(templates, seed)
	local first, last, middle = nil, nil, {}
	for _, t in templates do
		if t.fixed == "first" then
			first = t
		elseif t.fixed == "last" then
			last = t
		else
			table.insert(middle, t)
		end
	end
	table.sort(middle, function(a, b)
		return a.id < b.id
	end)
	local r = lcg(seed)
	for i = #middle, 2, -1 do
		local j = math.floor(r() * i) + 1
		middle[i], middle[j] = middle[j], middle[i]
	end
	local out = {}
	if first then
		table.insert(out, first)
	end
	for _, t in middle do
		table.insert(out, t)
	end
	if last then
		table.insert(out, last)
	end
	return out
end

-- ordered templates -> chunks { id, length, s0, s1, cf (entry, road heads along cf.LookVector), turn (deg) }
function Journey.layout(ordered, seed, origin)
	local r = lcg(seed * 7 + 3)
	local cf = origin or Journey.ORIGIN
	local yaw, s = 0, 0
	local chunks = {}
	for i, t in ordered do
		local turn = 0
		if i > 1 then
			turn = math.clamp((r() * 2 - 1) * Journey.MAX_TURN - yaw * 0.35, -Journey.MAX_TURN, Journey.MAX_TURN)
			yaw += turn
			cf = cf * CFrame.Angles(0, math.rad(turn), 0)
		end
		table.insert(chunks, { id = t.id, length = t.length, s0 = s, s1 = s + t.length, cf = cf, turn = turn, yaw = yaw, index = i })
		s += t.length
		cf = cf * CFrame.new(0, 0, -t.length)
	end
	return chunks, s
end

function Journey.chunkAt(chunks, s)
	if s <= 0 then
		return chunks[1]
	end
	for _, c in chunks do
		if s < c.s1 then
			return c
		end
	end
	return chunks[#chunks]
end

-- point and heading on the road centre at distance s
function Journey.pointAt(chunks, s)
	local c = Journey.chunkAt(chunks, s)
	local along = math.clamp(s - c.s0, 0, c.length)
	local p = c.cf * CFrame.new(0, 0, -along)
	return p.Position, c.cf.LookVector, c
end

-- nearest road point to pos: s, signed lateral offset (+ = right of travel), flat distance
function Journey.project(chunks, pos)
	local bestS, bestLat, bestD = 0, 0, math.huge
	for _, c in chunks do
		local rel = c.cf:PointToObjectSpace(pos)
		local along = math.clamp(-rel.Z, 0, c.length)
		local dz = -rel.Z - along
		local d = math.sqrt(rel.X * rel.X + dz * dz)
		if d < bestD then
			bestS, bestLat, bestD = c.s0 + along, rel.X, d
		end
	end
	return bestS, bestLat, bestD
end

-- E1: the katar walks on the road behind the head; slot 1 is the lead camel
function Journey.slotS(headS, index)
	return headS - (index - 1) * Journey.GAP
end

-- D4: caravan speed factor from the worst player distance (1 = full speed, 0 = stopped)
function Journey.waitFactor(dist)
	if dist <= Journey.WAIT_SLOW then
		return 1
	end
	return 1 - math.clamp((dist - Journey.WAIT_SLOW) / (Journey.WAIT_STOP - Journey.WAIT_SLOW), 0, 1)
end

function Journey.km(s)
	return math.floor(s / Journey.KM * 10 + 0.5) / 10
end

Journey.Vector3 = Vector3
return Journey
