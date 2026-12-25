--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local client = script.Parent.Parent
local Cosmos = require(client.Cosmos)
local Fx = require(client.Fx)
local Input = require(client.Input)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Glow = require(script.Parent.Glow)
local Pull = require(script.Parent.Pull)
local Track = require(script.Parent.Track)

local V = Vector3.new
local at = Track.at
local Comet = {}
local DIVE, NIGHT, FIRST, SECOND, CORE, WHITE, CUT = 1.15, 1.6, 2.95, 4, 4.7, 5.5, 5.75
local SHIFT = CUT - Pull.Line
local TOP, TUBE, REACH, STEPS = 1500, 104, 640, 10
local GOLDEN = 2.399963
local PUFFS = { "Billow", "Puff", "Lump", "Billow", "Puff" }
local WHITER = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

local SPEED = Track.new({ { 0, 150 }, { DIVE, 330 }, { NIGHT, 170 }, { FIRST, 190 }, { SECOND, 250 }, { WHITE, 470 }, { CUT, 520 } })
local HEAD = Track.new({ { 0, V(-30, -20, -52) }, { 0.6, V(4, -14, -70) }, { DIVE, V(0, 0, -96) }, { NIGHT, V(20, 9, -86) }, { 2.3, V(9, 3, -72) }, { FIRST, V(3, -4, -62) }, { SECOND, V(-13, -9, -66) }, { CORE, V(-15, -9, -76) }, { WHITE, V(-3, -2, -120) }, { CUT, V(0, 0, -170) } })
local TAIL = Track.new({ { 0, V(-34, -20, 60) }, { DIVE, V(-30, -46, 100) }, { NIGHT, V(-66, -48, 84) }, { 2.3, V(-34, -46, 74) }, { FIRST, V(-7, -44, 62) }, { SECOND, V(-52, -30, 66) }, { CORE, V(-58, -25, 76) }, { WHITE, V(-54, -34, 116) }, { CUT, V(-50, -40, 160) } })
local EYE = Track.new({ { 0, V(-8, 16, 0) }, { DIVE, V(0, 0, 0) }, { NIGHT, V(6, -12, 0) }, { FIRST, V(-4, 6, 0) }, { SECOND, V(8, 4, 0) }, { WHITE, V(0, 0, 0) }, { CUT, V(0, 0, 0) } })
local AIM = Track.new({ { 0, V(3, -15, -120) }, { DIVE, V(0, 0, -120) }, { NIGHT, V(9, 4, -120) }, { FIRST, V(2, 1, -120) }, { SECOND, V(4, 2, -120) }, { WHITE, V(0, 0, -120) }, { CUT, V(0, 0, -120) } })
local FOV = Track.new({ { 0, 66 }, { DIVE, 84 }, { NIGHT, 68 }, { FIRST, 70 }, { SECOND, 74 }, { CORE, 72 }, { WHITE, 88 }, { CUT, 90 } })
local ROLL = Track.new({ { 0, -0.24 }, { DIVE, 0.14 }, { NIGHT, 0.3 }, { FIRST, -0.06 }, { SECOND, 0.12 }, { WHITE, -0.2 }, { CUT, -0.24 } })
local WHIRL = Track.new({ { 0, 0 }, { NIGHT, 0.5 }, { FIRST, 0.9 }, { SECOND, 1.7 }, { CORE, 2.7 }, { WHITE, 5.4 }, { CUT, 6.4 } })

local flown: { number } = { 0 }
for index = 1, math.ceil(CUT * 60) + 2 do
	flown[index + 1] = flown[index] + at(SPEED, index / 60) / 60
end

local function along(t: number): number
	local spot = math.clamp(t * 60, 0, #flown - 2)
	local index = math.floor(spot)
	return flown[index + 1] + (flown[index + 2] - flown[index + 1]) * (spot - index)
end

local GATE = along(DIVE) + 96

local function base(t: number): Vector3
	return V(0, TOP, -along(t))
end

local function shades(dark: string, low: string, high: string): { string }
	local list = {}
	for index = 0, STEPS do
		local k = index / STEPS
		local tone = if k < 0.6 then Util.hex(dark):Lerp(Util.hex(low), k / 0.6) else Util.hex(low):Lerp(Util.hex(high), (k - 0.6) / 0.4)
		list[index + 1] = tone:ToHex()
	end
	return list
end

local function lit(hue: string): (string, string)
	local tone = Util.hex(hue)
	return tone:Lerp(BLACK, 0.34):ToHex(), tone:Lerp(WHITER, 0.3):ToHex()
end

local function night(s: any, root: Vector3?)
	for index, part in s.Night do
		part.CFrame = if root then s.At * CFrame.new(root + V(index * 2036 - 3054, 0, -REACH - 40)) else CFrame.new(0, -4000, 0)
	end
end

local function setup(s: any)
	local trip: Pull.Trip = s.Hero.Trip
	local last = s.Stairs[#s.Stairs][1]
	local a, b = lit(trip.First)
	local c, d = lit(if last == "fff3c4" then "ffcb52" else last)
	s.Trip = trip
	s.Shades = { shades(trip.Dark, trip.Ash, trip.Ash), shades(trip.Dark, a, b), shades(trip.Dark, c, d) }
	s.Hues = { "ffffff", trip.First, last }
	s.Rank = 1
	s.Night = {}
	for index = 1, 2 do
		s.Night[index] = D.solid(s, V(2040, 2040, 1), Util.hex(trip.Dark):Lerp(Util.hex(trip.Ash), 0.35):ToHex())
	end
	night(s, nil)
	s.Glory = 0
	s.Drifts = {}
	for index, name in trip.Drift or {} :: { string } do
		s.Drifts[index] = D.extra(s, name, 0, -900, 0, 1.4 + index % 3 * 0.5)
	end
	s.Ring = {}
	for index = 1, 10 do
		local a2 = index / 10 * math.pi * 2 + 0.2
		local far = 118 + index % 3 * 12
		local rows = D.extra(s, if index % 3 == 0 then "RiftGeode" elseif index % 2 == 0 then "RiftViolet" else "RiftTeal", 0, -900, 0, 3 + index % 3 * 0.6)
		D.move(rows, s.At * CFrame.new(math.sin(a2) * far, TOP + math.cos(a2) * far, -GATE - 6) * CFrame.Angles(0, 0, -a2 + math.pi) * CFrame.new(0, -14, 0))
		s.Ring[index] = rows
	end
end

local function comet(s: any, t: number, dt: number)
	local root = base(t)
	local head = root + at(HEAD, t) + V(math.sin(t * 3.1), math.cos(t * 2.7), 0) * 1.6
	local tail = root + at(TAIL, t)
	local way = (tail - head).Unit
	local side = way:Cross(Vector3.yAxis).Unit
	local up = side:Cross(way).Unit
	local hue = s.Hues[s.Rank]
	local swell = 1 + s.Kick * 0.8 + D.span(t, CORE, WHITE) * 0.6
	local beat = 1 + math.sin(t * 41) * 0.05
	local h, e = s.At * head, s.At * tail
	Glow.strip("ConeHue", h, e, 24 * swell, { Image = "Smear", Color = hue, Clear = 0.5, Bright = 1.3, Speed = -1.4, Taper = 0.05 }, 2)
	Glow.strip("Cone", h, e, 40 * swell, { Image = "Glow", Color = hue, Clear = 0.72, Bright = 1.2 }, 8)
	Glow.strip("Spine", h, e, 9 * swell, { Image = "Silk", Color = "ffffff", Clear = 0.1, Bright = 2, Speed = -2 }, 1.2)
	for index = 1, 3 do
		local a = t * 2.6 + index * 2.1
		local shift = (side * math.cos(a) + up * math.sin(a)) * 7 * swell
		Glow.strip("Veil" .. index, h, s.At * (tail + shift * 1.6), 34 * swell, { Image = if index == 2 then "Scarf" else "Ribbon", Color = if index == 1 then "ffffff" else hue, Clear = 0.5, Bright = 1.3, Taper = 0.04 }, 3)
	end
	Glow.quad("HeadHue", h, 44 * swell * beat, 44 * swell * beat, 0, { Image = "Glow", Color = hue, Clear = 0.65, Bright = 1.3 })
	Glow.quad("Head", h, 9 * swell * beat, 9 * swell * beat, 0, { Image = "Glow", Color = "ffffff", Clear = 0, Bright = 3, Front = 1 })
	Glow.quad("HeadStar", h, 46 * swell * beat, 46 * swell * beat, 0, { Image = "Star", Color = "ffffff", Clear = 0.1, Bright = 2.2, Front = 1 })
	local spots = {}
	for index = 1, 4 do
		local a = t * (7.2 + index * 0.5) + index * math.pi / 2
		local wide = (5 + index * 2.4) * swell
		spots[index] = s.At * (head + (side * math.cos(a) + up * math.sin(a)) * wide + way * (4 + index * 2))
	end
	for index = 5, 6 do
		local a = t * (if index == 5 then 3.4 else -2.9) + index * 2
		local wide = 34 + math.sin(t * 2.3 + index) * 12
		spots[index] = s.At * (head + V(math.cos(a) * wide * 1.35, math.sin(a) * wide * 0.8, -18 + math.sin(a * 1.4) * 26))
	end
	D.wake(s, if t > 0.08 then spots else nil, { "ffffff", hue, "ffffff", hue, "ffffff", hue }, 0.4)
	local hand = head + way * 11 + up * 2.6
	D.cling(s, s.At * hand, -way + up * 0.12, s.Clock)
	if D.tick(s, "Core", 0.05, dt) then
		Fx.burst("Twinkle", s.At * (head + way * math.random(4, 30) + V(math.random(-5, 5), math.random(-5, 5), 0)), 2, hue)
	end
	return head
end

local function pool(s: any, t: number)
	local spot = s.At * V(0, TOP, -GATE)
	local trip: Pull.Trip = s.Trip
	local open = 0.55 + 0.45 * D.out(t / 0.9)
	local gone = D.span(t, DIVE, DIVE + 0.1)
	local pale = Util.hex(trip.Pool):Lerp(WHITER, 0.6):ToHex()
	Glow.quad("PoolDeep", spot, 330, 330, 0, { Image = "Glow", Color = trip.Dark, Clear = 0.05 + gone, Bright = 1, Soft = true })
	Glow.quad("PoolGlow", spot, 300, 300, 0, { Image = "Glow", Color = trip.Pool, Clear = 0.35 + gone, Bright = 1.2 })
	for index, name in { "Vortex", "Spiral", "Swirl", "Arcs" } do
		local wide = (if index == 3 then 250 elseif index == 4 then 300 else 215 - index * 22) * open
		Glow.quad("Pool" .. index, spot, wide, wide, -t * (1.6 + index * 0.55) - index, { Image = name, Color = if index % 2 == 0 then pale else trip.Pool, Clear = 0.12 + index * 0.06 + gone, Bright = 2 })
	end
	Glow.quad("PoolRim", spot, 268 * open, 268 * open, t * 0.9, { Image = "Halo", Color = pale, Clear = 0.05 + gone, Bright = 2.4 })
	Glow.quad("PoolEye", spot, 60 + 90 * D.span(t, 0.5, DIVE), 60 + 90 * D.span(t, 0.5, DIVE), 0, { Image = "Glow", Color = "ffffff", Clear = 0.15 + gone, Bright = 2.6 })
end

local function rush(s: any, t: number)
	local root = base(t)
	local k = (t - DIVE) / (NIGHT + 0.25 - DIVE)
	local fade = 1 - D.span(k, 0.35, 1)
	for index = 1, 12 do
		local a = index * GOLDEN
		local deep = (index * 61 + (t - DIVE) * 900) % 520 - 460
		local spot = root + V(math.cos(a) * 58, math.sin(a) * 44, deep)
		local wide = 150 + index % 3 * 40
		Glow.quad("Rush" .. index, s.At * spot, wide, wide, a, { Image = PUFFS[index % #PUFFS + 1], Color = if index % 3 == 0 then s.Trip.Pool else "ffffff", Clear = 1 - 0.8 * fade * math.clamp((deep + 460) / 120, 0, 1), Bright = 1.6 })
	end
	for index = 1, 6 do
		local a = index / 6 * math.pi * 2 + 0.4
		local out = V(math.cos(a), math.sin(a), 0)
		Glow.strip("Spray" .. index, s.At * (root + out * 26 + V(0, 0, -420)), s.At * (root + out * 64 + V(0, 0, 10)), 74, { Image = "Foam", Color = if index % 2 == 0 then "ffffff" else s.Trip.Pool, Clear = 1 - 0.75 * fade, Bright = 2, Speed = 5, Tile = 190, Taper = 0.15 }, 20)
	end
end

local function clouds(s: any, t: number, head: Vector3)
	local root = base(t)
	local seen = D.span(t, NIGHT - 0.1, 2.5)
	local whirl = at(WHIRL, t)
	local count = if Input.Kind == "Touch" then 40 else 72
	local gap = REACH / count
	local pass = along(t)
	local list = s.Shades[s.Rank]
	night(s, root)
	local glory = s.Glory
	for index = 1, count do
		local deep = REACH - (index * gap + pass * 0.8) % REACH
		local arm = (index % 6) / 6 * math.pi * 2
		local a = arm + deep / REACH * 3.4 - whirl + (index * GOLDEN % 1) * 0.5
		local near = 1 - deep / REACH
		local wide = TUBE * (0.86 + (index * 0.37 % 1) * 0.4) * (0.55 + 0.45 * near)
		local spot = root + V(math.cos(a) * wide, math.sin(a) * wide * 0.86, 16 - deep)
		local off = (spot - head).Magnitude
		local shine = math.clamp(1 - off / (120 + glory * 420), 0, 1) ^ 1.3
		local level = math.clamp(shine * (0.5 + glory * 0.75) + glory * 0.2 + s.Kick * 0.25 + (index % 5) * 0.03, 0, 1)
		local size = (104 + (index * 0.71 % 1) * 66) * (0.62 + 0.38 * near)
		local clear = 1 - seen * math.clamp(deep / 50, 0, 1) * math.clamp((REACH - deep) / 90, 0, 1) * 0.92
		Glow.quad("Cloud" .. index, s.At * spot, size, size, a + math.pi / 2 + index, { Image = PUFFS[index % #PUFFS + 1], Color = list[math.floor(level * STEPS + 0.5) + 1], Clear = clear, Bright = 1 + level * 0.5, Soft = true })
	end
end

local function heart(s: any, t: number, dt: number)
	local root = base(t)
	local hue = s.Hues[s.Rank]
	local far = 560 - 330 * D.span(t, CORE, CUT)
	local spot = s.At * (root + V(26 * (1 - D.span(t, SECOND, WHITE)), 22 * (1 - D.span(t, SECOND, WHITE)), -far))
	local seen = D.span(t, 2.2, 2.8)
	local grow = D.span(t, CORE - 0.2, CUT)
	Glow.quad("Hole", spot, 190, 190, 0, { Image = "Glow", Color = "05050c", Clear = 1 - seen * (1 - grow) * 0.95, Bright = 1, Soft = true })
	Glow.quad("HoleRim", spot, 210, 210, -t * 2.4, { Image = "Vortex", Color = hue, Clear = 1 - seen * (0.25 + s.Glory * 0.4), Bright = 1.4 })
	local wide = 26 * seen + 60 * D.span(t, SECOND, CORE) + grow * grow * 560
	Glow.quad("Star", spot, wide, wide, 0, { Image = "Star", Color = "ffffff", Clear = 1 - seen, Bright = 3 })
	if grow > 0 then
		Glow.quad("StarGlow", spot, wide * 1.7, wide * 1.7, 0, { Image = "Glow", Color = hue, Clear = 0.75 - grow * 0.6, Bright = 2 })
		Glow.quad("StarRays", spot, wide * 2.4, wide * 2.4, t * 0.7, { Image = "Rays", Color = hue, Clear = 0.8 - grow * 0.45, Bright = 1.6 })
		Glow.quad("StarRing", spot, 150 + grow * 260, 150 + grow * 260, t * 1.8, { Image = "Halo", Color = "ffffff", Clear = 0.35, Bright = 2 })
	end
	for index, when in { FIRST, SECOND } do
		local age = t - when
		if age > 0 and age < 0.9 then
			local size = 60 + D.out(age / 0.9) * 420
			local mid = s.At * (root + at(HEAD, t) + V(0, 0, -20))
			Glow.quad("Prism" .. index, mid, size, size, 0.5, { Image = "Prism", Color = "ffffff", Clear = 0.1 + age, Bright = 2.4 })
			Glow.quad("Wave" .. index, mid, size * 0.8, size * 0.8, 0, { Image = "Hoop", Color = s.Hues[index + 1], Clear = 0.1 + age, Bright = 2 })
			Glow.quad("Flare" .. index, mid, 260, 260, age, { Image = "Flare", Color = "ffffff", Clear = 0.1 + age * 1.1, Bright = 2 })
		end
	end
	for index, rows in s.Drifts do
		local deep = (index * 97 + along(t) * 1.5) % 620
		local a = index * GOLDEN + t * 0.4
		local out = 44 + index % 3 * 12
		local shown = t > NIGHT + 0.5
		D.move(rows, if shown then s.At * CFrame.new(root + V(math.cos(a) * out, math.sin(a) * out * 0.8, deep - 600)) * CFrame.Angles(t * 2 + index, t * 1.4 + index, 0) else CFrame.new(0, -4000, 0))
	end
	if t > FIRST and D.tick(s, "Spark", 0.07, dt) then
		Fx.burst("Twinkle", s.At * (root + V(math.random(-40, 40), math.random(-28, 28), -90)), 3, hue)
	end
end

local function rung(s: any, rank: number, t: number)
	s.Rank, s.Kick = rank, 1
	D.wash(s.Hues[rank], 0.6)
	Fx.shake(0.3)
	Audio.play("Boomer", 0.95 + rank * 0.12, 0.6 + rank * 0.12)
	Audio.play("Shine", 0.7 + rank * 0.2, 0.9)
	D.chunks(s, base(t) + at(HEAD, t), 14 + rank * 6, 1.3, 16, 46, 14, { s.Hues[rank], "ffffff" }, V(0, 0, -160))
end

local function fly(s: any, t: number, dt: number)
	if D.at(s, NIGHT) then
		Cosmos.floor(nil)
	end
	if D.at(s, 0) then
		Cosmos.swap(s.Hero.Theme)
	end
	if D.at(s, DIVE) then
		Cosmos.swap("Warp")
		s.Kick = 1
		D.impact(s)
		Audio.play("Plunge", 1.1, 0.7)
		Audio.play("Boomer", 1, 0.8)
		for _, rows in s.Ring do
			D.move(rows, CFrame.new(0, -4000, 0))
		end
	end
	if D.at(s, FIRST) then
		rung(s, 2, t)
	elseif D.at(s, SECOND) then
		rung(s, 3, t)
	end
	s.Glory = 0.25 * D.span(t, FIRST - 0.1, FIRST + 0.2) + 0.2 * D.span(t, SECOND - 0.1, SECOND + 0.2) + 0.55 * D.span(t, SECOND + 0.3, WHITE)
	if t < DIVE + 0.12 then
		pool(s, t)
	end
	local head = comet(s, t, dt)
	if t > DIVE and t < NIGHT + 0.25 then
		rush(s, t)
	end
	if t > NIGHT - 0.1 then
		clouds(s, t, head)
		heart(s, t, dt)
	end
	D.lines(0)
	D.wash("ffffff", math.max(0.9 * (1 - (t - DIVE) / 0.3) * (if t >= DIVE then 1 else 0), 0.35 * s.Kick * (if t > NIGHT then 1 else 0), D.span(t, WHITE - 0.22, WHITE) * 1.1))
	D.tint(nil, 0.1, 0.1, 0)
end

local function cam(t: number, s: any): (Vector3, Vector3, number, number)
	local root = base(t)
	local shake = s.Kick * math.sin(t * 47) * 0.6
	local spot = root + at(EYE, t) + V(shake, shake * 0.6, 0)
	return spot, root + at(AIM, t), at(FOV, t) + s.Kick * 5, at(ROLL, t)
end

function Comet.film(row: Pull.Hero): D.Film
	local film = Pull.film(row) :: any
	local play, look, ready = film.Play, film.Cam, film.Setup
	film.Long += SHIFT
	film.From += SHIFT
	film.Title += SHIFT
	for index, cut in film.Cuts do
		film.Cuts[index] = cut + SHIFT
	end
	film.Cues = { { 0, "Riser", 1.35, 0.7 }, { 0.05, "Sweep", 0.9, 0.8 }, { NIGHT, "Deep", 1.1, 0.8 }, { NIGHT + 0.2, "Harp", 0.8, 0.35 }, { SECOND + 0.35, "Riser", 1.55, 0.9 }, { WHITE - 0.1, "Glory", 1.2, 0.7 } }
	film.Setup = function(s: any)
		ready(s)
		setup(s)
	end
	film.Cam = function(t: number, s: any): (Vector3, Vector3, number, number)
		if t < CUT then
			return cam(t, s)
		end
		return look(t - SHIFT, s)
	end
	film.Play = function(s: any, t: number, dt: number)
		if t < CUT then
			s.Kick = math.max(0, s.Kick - dt * 2.6)
			fly(s, t, dt)
			Glow.sweep()
			return
		end
		if s.Stage ~= "Line" then
			night(s, nil)
			for _, rows in s.Drifts do
				D.move(rows, CFrame.new(0, -4000, 0))
			end
		end
		local now, last = s.Now, s.Last
		s.Now, s.Last = now - SHIFT, last - SHIFT
		play(s, t - SHIFT, dt)
		s.Now, s.Last = now, last
	end
	return film
end

return Comet
