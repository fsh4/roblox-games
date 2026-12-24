--!strict
export type Track = { T: { number }, V: { any }, M: { any }, Solid: boolean }

local Track = {}

local function slope(a: number, b: number, before: number, after: number): number
	if a * b <= 0 then
		return 0
	end
	local wide, thin = 2 * after + before, after + 2 * before
	return (wide + thin) / (wide / a + thin / b)
end

function Track.new(keys: { { any } }): Track
	local track = { T = {}, V = {}, M = {}, Solid = typeof(keys[1][2]) == "Vector3" }
	local count = #keys
	for index, key in keys do
		track.T[index], track.V[index] = key[1], key[2]
	end
	for index, key in keys do
		local flow = key[3]
		if flow == nil then
			if index == 1 or index == count then
				flow = if track.Solid then Vector3.zero else 0
			else
				local before, after = track.T[index] - track.T[index - 1], track.T[index + 1] - track.T[index]
				local a, b = (track.V[index] - track.V[index - 1]) / before, (track.V[index + 1] - track.V[index]) / after
				flow = if track.Solid then Vector3.new(slope(a.X, b.X, before, after), slope(a.Y, b.Y, before, after), slope(a.Z, b.Z, before, after)) else slope(a, b, before, after)
			end
		end
		track.M[index] = flow
	end
	return track
end

function Track.at(track: Track, t: number): any
	local times, values = track.T, track.V
	local count = #times
	if t <= times[1] then
		return values[1]
	elseif t >= times[count] then
		return values[count]
	end
	local index = 1
	while t >= times[index + 1] do
		index += 1
	end
	local long = times[index + 1] - times[index]
	local x = (t - times[index]) / long
	local x2, x3 = x * x, x * x * x
	return values[index] * (2 * x3 - 3 * x2 + 1) + track.M[index] * ((x3 - 2 * x2 + x) * long) + values[index + 1] * (3 * x2 - 2 * x3) + track.M[index + 1] * ((x3 - x2) * long)
end

function Track.flow(track: Track, t: number): any
	return (Track.at(track, t + 0.01) - Track.at(track, t - 0.01)) / 0.02
end

function Track.cam(eye: { { any } }, look: { { any } }, fov: { { any } }, roll: { { any } }?, follow: ((number) -> Vector3)?): (number) -> (Vector3, Vector3, number, number)
	local a, b, c, d = Track.new(eye), Track.new(look), Track.new(fov), Track.new(roll or { { 0, 0 }, { 1, 0 } })
	return function(t: number)
		local base = if follow then follow(t) else Vector3.zero
		return base + Track.at(a, t), base + Track.at(b, t), Track.at(c, t), Track.at(d, t)
	end
end

return Track
