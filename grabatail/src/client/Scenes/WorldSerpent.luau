--!strict
local client = script.Parent.Parent
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Mover = require(client.Mover)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Track = require(script.Parent.Track)

local V = Vector3.new
local at = Track.at

local SIZE, LINKS, LINK, BODY = 7, 34, 92, 15
local REACH, SPACE = 380, 82
local TAU = math.pi * 2
local CALM, WAKE, RING, BITE, EYE, LONG = 0, 3.4, 7.2, 11.6, 13, 16
local RISE = Track.new({ { WAKE, -260 }, { WAKE + 0.9, -150 }, { WAKE + 1.9, 26, 60 }, { WAKE + 2.5, 40 }, { RING, 24 } })
local RUN = Track.new({ { RING - 0.6, 0 }, { RING + 1, 0.9, 1.4 }, { BITE - 1, 6.3, 2 }, { BITE, 7.4, 0.3 }, { EYE, 7.5, 0 }, { LONG, 7.5, 0 } })
local CLOSE = Track.new({ { RING, 1.15 }, { BITE - 1.6, 0.92 }, { BITE, 0.735 }, { LONG, 0.735 } })
local shots = Track.cam({
	{ CALM, V(0, 16, 330), V(0, 0, -70) }, { 1.8, V(-16, 15, 214) }, { WAKE, V(-6, 22, 150) }, { WAKE + 1.2, V(10, 14, 168) }, { WAKE + 2.4, V(-40, 20, 214) }, { RING, V(-120, 128, 330) },
	{ RING + 1.6, V(0, 330, 470) }, { BITE - 1.6, V(260, 230, 330) }, { BITE + 0.33, V(200, 150, 300) }, { BITE + 0.36, V(70, 96, 210), V(-20, 4, -20) }, { EYE, V(30, 84, 172) }, { EYE + 1.5, V(10, 82, 152) }, { LONG, V(0, 40, 200) },
}, {
	{ CALM, V(0, 30, 0) }, { 1.8, V(0, 40, -40) }, { WAKE, V(0, 60, -80) }, { WAKE + 1.2, V(0, 70, -100) }, { WAKE + 2.4, V(0, 176, -90) }, { RING, V(0, 140, -60) },
	{ RING + 1.6, V(0, 10, -20) }, { BITE - 1.6, V(0, 30, 0) }, { BITE + 0.33, V(0, 40, 0) }, { BITE + 0.36, V(0, 96, -60) }, { EYE, V(0, 104, -60) }, { EYE + 1.5, V(0, 104, -60) }, { LONG, V(0, 60, -20) },
}, { { CALM, 70 }, { WAKE, 74 }, { WAKE + 2.4, 82 }, { RING + 1.6, 78 }, { BITE - 0.4, 70 }, { EYE, 60 }, { EYE + 1.4, 54 }, { LONG, 92 } }, { { CALM, 0 }, { WAKE, 0.04 }, { WAKE + 2, -0.08 }, { RING + 1.6, 0.14 }, { BITE - 1.6, -0.1 }, { EYE, 0 }, { LONG, 0.1 } })

local function coil(a: number, t: number, far: number): Vector3
	return V(math.sin(a) * REACH * far, math.sin(a * 3 + t * 0.8) * 22 - 6, -40 + math.cos(a) * REACH * far)
end

local function hill(x: number, t: number): Vector3
	return V(x, -64 + math.sin(x * 0.0165 - t * 0.5) * (70 + 44 * D.span(t, 1, WAKE)), -330 + math.sin(x * 0.006 + 1) * 70)
end

local function cam(t: number): (Vector3, Vector3, number, number)
	local eye, aim, fov, roll = shots(t)
	local k = D.span(t, BITE - 1.9, BITE - 1) * (if t > BITE + 0.34 then 0 else 1)
	if k > 0 then
		local a, far = at(RUN, t), at(CLOSE, t)
		eye = eye:Lerp(coil(a + 1.3, t, far * 1.3) + V(0, 58, 0), k)
		aim = aim:Lerp(coil(a + 0.62, t, far) + V(0, 44, 0), k)
		fov, roll = fov + (78 - fov) * k, roll * (1 - k)
	end
	return eye, aim, fov, roll
end

local function link(part: BasePart, from: Vector3, to: Vector3, s: any)
	Mover.put(part, D.look(s, (from + to) / 2, from))
end

local function rain(s: any, spot: Vector3, count: number, up: number)
	D.chunks(s, spot, count, 8, up, 60, 40, { "ffffff", "bfeaf8", "5fb8dc" })
	Fx.burst("Foam", s.At * spot, count, "ffffff")
end

local function play(s: any, t: number, dt: number)
	local giant = s.Giant
	giant:face(if t < EYE then "Mad" elseif t > EYE + 0.75 and t < EYE + 0.95 then "Shut" else "Open")
	if t < RING - 0.6 then
		local crawl = t * 40 + math.max(t - WAKE, 0) ^ 2 * 34
		for index, part in s.Links do
			local x = (index * SPACE + crawl) % (LINKS * SPACE) - LINKS * SPACE / 2
			link(part, hill(x + LINK * 0.5, t), hill(x - LINK * 0.5, t), s)
		end
		local high = at(RISE, t)
		local shape: any = Gait.stand(t, 1.6)
		shape.Neck = V(-0.06 + math.sin(t * 1.5) * 0.06, math.sin(t * 0.9) * 0.14, 0)
		shape.Head = V(-0.16 - 0.14 * D.span(t, WAKE + 1.4, WAKE + 2.2), math.sin(t * 0.9 - 0.6) * 0.1, 0)
		shape.Hind, shape.Hind2 = V(-0.5, 0, 0), V(-0.5, 0, 0)
		Gait.roar(shape, D.span(t, WAKE + 1.9, WAKE + 2.2) * (1 - D.span(t, RING - 0.8, RING - 0.5)), t)
		if t > WAKE - 0.1 then
			D.act(s, 0, high, -110, math.pi, shape, dt)
		else
			giant:hide()
		end
		local lift = D.out((t - 0.2) / 1.4) * 78 - 78
		s.Tip:act(D.look(s, V(46, lift - 22, 84), V(46, lift - 22, -16)) * CFrame.Angles(-1.2, 0, 0), { Tail = V(math.sin(t * 1.6) * 0.14, 0, math.cos(t * 1.3) * 0.18), Tail2 = V(math.sin(t * 1.6 - 0.8) * 0.24, 0, math.cos(t * 1.3 - 0.8) * 0.26) }, dt)
		s.Giant = s.Tip
		s.Hand = D.hang(s, V(math.sin(t * 1.9) * 0.6, -1, 0.25), s.Clock)
		s.Giant = giant
		D.wake(s, nil)
	elseif t < BITE + 0.35 then
		local a = at(RUN, t)
		local far = at(CLOSE, t)
		local arc = 1 / (REACH * far)
		local head = coil(a, t, far)
		local ahead = coil(a + 0.06, t, far)
		local shape: any = { Neck = V(-0.62, math.sin(t * 5) * 0.12, 0), Head = V(0.62, math.sin(t * 5 - 0.6) * 0.1, 0), Hind = V(0, 0.16, 0), Hind2 = V(0, 0.2, 0) }
		local chomp = math.max(0, math.sin(t * 7)) * 0.4 + D.span(t, BITE - 0.7, BITE - 0.1) * 0.9 * (1 - D.span(t, BITE, BITE + 0.12))
		shape.Jaw = V(-0.2 - chomp, 0, 0)
		giant:act(D.look(s, head, ahead) * CFrame.new(0, -36, 0), shape, dt)
		s.Tip:hide()
		for index, part in s.Links do
			if index <= BODY then
				local b = a - (62 + index * SPACE) * arc
				link(part, coil(b + LINK * 0.5 * arc, t, far), coil(b - LINK * 0.5 * arc, t, far), s)
			else
				Mover.put(part, CFrame.new(0, -4000, 0))
			end
		end
		local root = a - (62 + (BODY + 0.5) * SPACE) * arc
		local base, back = coil(root, t, far), coil(root - 30 * arc, t, far)
		s.End:act(D.look(s, base, base * 2 - back), { Tail = V(0.1 + math.sin(t * 6) * 0.1, math.sin(t * 5) * 0.2, 0), Tail2 = V(0.12, math.sin(t * 5 - 0.8) * 0.3, 0) }, dt)
		s.Giant = s.End
		s.Hand = D.hang(s, (back - base).Unit + V(0, 0.15, 0), s.Clock)
		s.Giant = giant
		D.wake(s, { s.Hand }, { "ffd84a" })
		if D.every(s, 0.07, dt) then
			local b = math.random() * TAU
			local spot = coil(b, t, far)
			Fx.burst("Foam", s.At * V(spot.X, 4, spot.Z), 4, "eafcff")
		end
	else
		if not s.Out then
			s.Out = true
			for _, part in s.Links do
				Mover.put(part, CFrame.new(0, -4000, 0))
			end
			giant.Root = nil
			s.End:hide()
		end
		local calm = D.span(t, BITE + 0.35, EYE)
		local dive = D.span(t, EYE + 1.5, LONG - 0.1)
		local shape: any = Gait.stand(t, 1)
		shape.Neck = V(-0.1 - dive * 0.6, math.sin(t * 1.1) * 0.05, 0)
		shape.Head = V(-0.2 - dive * 0.5, 0, math.sin(t * 1.4) * 0.08)
		shape.Jaw = V(-0.06 - dive * 0.9, 0, 0)
		shape.Hind, shape.Hind2 = V(-0.4, 0, 0), V(-0.4, 0, 0)
		D.act(s, 0, -170 + calm * 74 + D.hump(dive * 1.4) * 40 - dive * 70, -210 + dive * 150, math.pi, shape, dt)
		local sway = math.sin(t * 2) * 5
		local tip = V(40 + sway, -14 + calm * 4 + dive * 60, 70 + dive * 40)
		s.Tip:act(D.look(s, tip, tip - V(0, 0, 100)) * CFrame.Angles(-1.2, 0, 0), { Tail2 = V(-0.4, 0, math.sin(t * 2) * 0.1) }, dt)
		s.Giant = s.Tip
		s.Hand = D.hang(s, V(math.sin(t * 2.6) * 0.4, -1, 0.1), s.Clock)
		s.Giant = giant
		D.wake(s, nil)
	end
	for index, beat in { 1.1, 1.9, 2.6, 3.1 } do
		if D.at(s, beat) then
			local side = if index % 2 == 0 then 1 else -1
			rain(s, V(side * (300 - index * 20), 6, -330 + index * 30), 10, 70)
			Audio.play("Quake", 0.8 + index * 0.05, 0.4 + index * 0.12)
			Fx.shake(0.1 + index * 0.05)
		end
	end
	if D.at(s, WAKE + 1.15) then
		D.impact(s)
		rain(s, V(0, 6, -60), 46, 210)
		D.quake(s, 0, -80, 420, 26, "e6faff", "Boomer", 1)
		Audio.play("Geyser", 0.8, 1)
	end
	if t > WAKE + 1.2 and t < WAKE + 2.8 and D.every(s, 0.08, dt) then
		local drip = giant:spot("Head", V(math.random(-8, 8), -2, -8))
		Fx.burst("Foam", drip, 3, "eafcff")
	end
	if D.at(s, WAKE + 2.05) then
		Audio.play("BigRoar", 0.62, 1.25)
		Audio.play("Titan", 0.8, 0.8)
		Fx.burst("Shock", s.At * V(0, 190, 20), 3, "ffe08a")
	end
	if t > WAKE + 2.1 and t < WAKE + 3 then
		Fx.shake(0.32)
	end
	if D.at(s, BITE - 0.02) then
		D.impact(s)
		Audio.play("Snap", 0.6, 1.3)
		Audio.play("Boomer", 1.1, 1)
		Fx.burst("Star", s.Hand, 26, "ffe27a")
	end
	if D.at(s, BITE + 0.32) then
		D.wash("eafcff", 1)
		rain(s, V(0, 6, 0), 40, 160)
		Audio.play("Plunge", 0.8, 1)
	elseif t > BITE + 0.32 and t < BITE + 0.75 then
		D.wash("eafcff", 1 - (t - BITE - 0.32) / 0.43)
	end
	if D.at(s, EYE + 0.75) then
		Audio.play("Shine", 1.1, 1)
		Fx.burst("Twinkle", giant:spot("Head", V(3, 3, -13)), 8, "fff3b0")
	end
	if D.at(s, LONG - 0.55) then
		D.impact(s)
		rain(s, V(0, 8, 110), 40, 170)
		Audio.play("Plunge", 0.65, 1.2)
	end
	D.lines(D.hump((t - RING - 0.4) / (BITE - RING - 0.8)) * 0.6 + D.span(t, LONG - 0.7, LONG - 0.3) * 0.8)
	D.tint(Color3.fromRGB(226, 248, 255), 0.14, 0.13, 0)
end

local function setup(s: any)
	s.Links = D.pieces(s, "WorldSerpent", "Hind2", SIZE * 1.12, LINKS)
	s.End = D.giant(s, "WorldSerpent", SIZE, "Tail")
	s.Tip = D.giant(s, "WorldSerpent", 3.4, "Tail")
end

return {
	Name = "WorldSerpent", Theme = "Fjord", Size = SIZE, Tone = "4ae0d0", Mist = "bfeaf4", Colors = { "4ae0d0", "ffd84a", "ffffff", "2a8ab0" }, Grab = "Plunge",
	Long = LONG, From = RING, Title = WAKE + 2.2, Cam = cam, Play = play, Setup = setup, Cuts = { BITE + 0.34 },
	Slow = { { WAKE + 1.1, WAKE + 1.45, 0.4 }, { BITE - 0.55, BITE - 0.05, 0.3 } },
	Cues = { { 0.1, "Whalesong", 0.7, 0.9 }, { 2.2, "Deep", 0.7, 1.1 }, { WAKE - 0.6, "Riser", 0.65, 0.9 }, { RING - 0.3, "Gale", 0.9, 1 }, { RING + 0.6, "Glory", 0.9, 0.7 }, { BITE - 1.8, "Growl", 0.7, 1 }, { EYE + 1.5, "Riser", 1.2, 0.7 } },
	Props = {
		{ Name = "SnowRock", X = -46, Z = 60, Size = 3 }, { Name = "SnowPine", X = -52, Z = 56, Size = 1.4, Y = 12 }, { Name = "SnowPine", X = -38, Z = 66, Size = 1.1, Y = 12 }, { Name = "SeaRock", X = 70, Z = 20, Size = 3 }, { Name = "SnowPine", X = 74, Z = 18, Size = 1.2, Y = 14 },
	},
	Scatter = { { Names = { "SnowRock", "IceSpike", "SeaRock" }, Count = 20, Near = 520, Far = 680, Size = { 6, 12 }, Seed = 9 } },
} :: D.Film
