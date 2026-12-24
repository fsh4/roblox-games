--!strict
local client = script.Parent.Parent
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Track = require(script.Parent.Track)

local V = Vector3.new
local at = Track.at

local SIZE, LONG = 7, 11
local RING = { { 0.7, -0.5 }, { 1.15, 0.6 }, { 1.6, -1.5 }, { 2, 1.7 }, { 2.35, -2.5 }, { 2.65, 2.7 } }
local RISE = Track.new({ { 0, -210 }, { 3.7, -210 }, { 4.35, -60, 260 }, { 4.75, 22 }, { 5.2, 0 }, { 10.7, 0 }, { 11.4, 26 }, { 12.8, -190, -190 } })
local SPIN = Track.new({ { 0, 0 }, { 6.2, 0 }, { 8.6, math.pi * 2 }, { 13, math.pi * 2 } })
local ARMS = Track.new({ { 4, 2.6 }, { 5.6, 2.2 }, { 8.7, 2.4 }, { 9.7, 2.95 }, { 10, -0.5 }, { 10.7, -0.4 }, { 12, 1.2 } })
local cam = Track.cam({
	{ 0, V(-22, 12, 50), V(4, 1, 2) }, { 1.6, V(16, 26, 66) }, { 3, V(30, 74, 190) }, { 4.2, V(0, 60, 236) }, { 5.4, V(-90, 70, 262) }, { 6.4, V(-310, 170, 90) }, { 7.4, V(-120, 214, -360) }, { 8.5, V(300, 170, -130) },
	{ 9.5, V(96, 40, 236) }, { 10.8, V(26, 24, 236) }, { 12.8, V(0, 30, 120) },
}, {
	{ 0, V(0, 40, -34) }, { 1.6, V(0, 48, -34) }, { 3, V(0, 46, -30) }, { 4.2, V(0, 44, -60) }, { 5.4, V(0, 96, -60) }, { 6.4, V(0, 90, -50) }, { 8.5, V(0, 90, -60) }, { 9.6, V(0, 96, -60) }, { 10.8, V(0, 76, -60) }, { 12.8, V(0, 6, -60) },
}, { { 0, 74 }, { 2.4, 80 }, { 4.2, 78 }, { 5.4, 70 }, { 7.4, 82 }, { 9.6, 76 }, { 12.8, 90 } }, { { 0, 0.05 }, { 1.4, -0.06 }, { 3, 0.05 }, { 6.4, -0.12 }, { 7.6, 0.16 }, { 9.6, 0 }, { 11.4, 0.08 }, { 12.8, 0.4 } })

local function curl(t: number, seed: number, k: number): any
	local a = t * 1.9 + seed * 1.7
	return {
		Tail = V(math.sin(a) * 0.16, 0, math.cos(a * 0.8) * 0.16),
		Tail2 = V(0.12 + math.sin(a - 0.7) * 0.24 + k * 0.4, 0, math.cos(a * 0.8 - 0.7) * 0.22),
		Tail3 = V(0.16 + math.sin(a - 1.4) * 0.34 + k * 0.6, 0, math.cos(a * 0.8 - 1.4) * 0.28),
		Tail4 = V(0.2 + math.sin(a - 2.1) * 0.46 + k * 0.7, 0, 0),
	}
end

local function splash(s: any, x: number, z: number, count: number, up: number)
	Fx.burst("Foam", s.At * V(x, 4, z), count, "ffffff")
	Fx.burst("Geyser", s.At * V(x, 2, z), math.ceil(count / 2), "d6f4ff")
	D.chunks(s, V(x, 4, z), count, 6, up, 40, 16, { "ffffff", "bfeaf4", "5fb4cc" })
end

local function play(s: any, t: number, dt: number)
	local rise, turn = at(RISE, t), at(SPIN, t)
	local arms = at(ARMS, t)
	local wild = D.span(t, 6, 6.6) * (1 - D.span(t, 8.4, 9))
	local shape: any = Gait.stand(t, 1.4)
	shape.WingR = V(arms + math.sin(t * 2.6) * 0.2, 0.3, 0.25 + math.sin(t * 1.9) * 0.14)
	shape.WingL = V(arms + math.sin(t * 2.6 + 1.4) * 0.2, -0.3, -0.25 - math.sin(t * 1.9 + 0.8) * 0.14)
	local whip = curl(t * 1.5, 0, -0.35)
	for _, key in { "Tail", "Tail2", "Tail3", "Tail4" } do
		shape[key] = whip[key] * 1.2 + V(-0.12, 0, 0)
	end
	Gait.roar(shape, D.span(t, 4.7, 5) * (1 - D.span(t, 5.8, 6.2)) + D.span(t, 9.2, 9.5) * (1 - D.span(t, 10.2, 10.6)), t)
	shape.Body = V(math.sin(t * 1.4) * 0.05, 0, wild * math.sin(t * 6) * 0.1)
	s.Giant:face("Mad")
	D.act(s, 0, rise, -60, math.pi + turn, shape, dt)
	local early = 1 - D.span(t, 3.9, 4.6)
	local hero = s.Hero
	if t < 4.8 then
		local up = -86 + 86 * D.out((t + 0.35) / 1.3) - 110 * D.span(t, 4, 4.7)
		hero:act(D.look(s, V(0, up, -30), V(0, up, -130)) * CFrame.Angles(-0.7, 0, 0), curl(t * 1.3, 0, 0.35), dt)
		local kept = s.Giant
		s.Giant = hero
		s.Hand = D.hang(s, V(math.sin(t * 2.2) * 0.7, -1, 0.3), s.Clock, V(0, -6, 15))
		s.Giant = kept
	else
		hero:hide()
		local along = if wild > 0.2 then V(math.cos(turn) * -1, 0.15, math.sin(turn)) else V(math.sin(t * 2.2) * 0.6, -1, 0.2)
		s.Hand = D.hang(s, along, s.Clock, along.Unit * 20)
	end
	D.wake(s, if t > 6.2 then { s.Hand } else nil, { "bfeaf4" })
	for index, row in RING do
		local arm = s.Arms[index]
		local k = D.out((t - row[1]) / 0.8) * (1 - D.span(t, 11.2, 12.4))
		if t > row[1] - 0.05 then
			local far = 150 + index % 2 * 26
			local x, z = math.sin(row[2]) * far, -60 + math.cos(row[2]) * far * 0.9
			local up = -LONG * 15 * (1 - k)
			arm:act(D.look(s, V(x, up, z), V(0, up, -60)) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(-0.68, 0, 0), curl(t * (1.1 + index % 3 * 0.15), index, -0.25 + D.hump((t - 9.5) / 1.2) * -0.5), dt)
		end
		if D.at(s, row[1]) then
			splash(s, math.sin(row[2]) * 150, -60 + math.cos(row[2]) * 135, 14, 90)
			Audio.play("Plunge", 1 + index * 0.05, 0.75)
			Audio.play("Stomp", 0.7 + index * 0.06, 0.8)
			Fx.shake(0.3)
		end
	end
	local ship = CFrame.new(-96, 2 + math.sin(t * 1.8) * 5, 44) * CFrame.Angles(math.sin(t * 1.6) * 0.08, 0.6, math.sin(t * 1.3) * 0.12)
	if t > 2.9 then
		local lift = D.span(t, 2.9, 4.2)
		local toss = D.span(t, 5.6, 6.6)
		ship = CFrame.new(-96 - toss * 240, 2 + lift * 96 + D.hump(toss) * 90 - toss * 110, 44 - lift * 26 + toss * 40) * CFrame.Angles(lift * 0.5 + toss * 2, 0.6, -lift * 0.9 - toss * 3)
	end
	D.move(s.Ship, s.At * ship)
	if D.at(s, 6.5) then
		splash(s, -336, 60, 18, 100)
		Audio.play("Plunge", 0.8, 0.8)
	end
	if D.at(s, 4.3) then
		D.impact(s)
		splash(s, 0, -10, 40, 190)
		D.quake(s, 0, -60, 300, 24, "dff6ff", "Boomer", 1)
		Audio.play("Geyser", 0.9, 1)
	end
	if D.at(s, 4.85) then
		Audio.play("BigRoar", 0.78, 1.2)
		Fx.burst("Shock", s.At * V(0, 90, 10), 3, "d6b0ff")
	end
	if D.at(s, 9.98) then
		D.impact(s)
		for side = -1, 1, 2 do
			splash(s, side * 60, 60, 30, 150)
			D.quake(s, side * 60, 60, 190, 14, "dff6ff", if side > 0 then "Boomer" else nil, 1)
		end
		Audio.play("Plunge", 0.7, 1)
	end
	for _, moment in { 0.15, 2.2, 5.05, 9.3 } do
		if D.at(s, moment) then
			D.bolt(s, V(-180 + moment * 34, 420, -300), V(-120 + moment * 30, 0, -300), math.floor(moment * 50), 7)
			D.wash("eafcff", 0.5)
			Audio.play("Thunder", 0.9 + moment * 0.02, 0.7)
			s.Strike = t
		end
	end
	if s.Strike and t - s.Strike > 0.2 then
		s.Strike = nil
		D.dark()
	end
	local pool = D.span(t, 10.6, 11.4)
	if pool > 0 then
		D.panel(s, "Swish", V(0, 6, -60), 330 * pool, 0.25, "dff6ff", t * 7)
		if D.every(s, 0.06, dt) then
			local a = math.random() * 6.28
			Fx.burst("Foam", s.At * V(math.cos(a) * 130, 4, -60 + math.sin(a) * 130), 4, "ffffff")
		end
	elseif t > 4.3 and D.every(s, 0.12, dt) then
		local a = math.random() * 6.28
		Fx.burst("Foam", s.At * V(math.cos(a) * 84, 3, -60 + math.sin(a) * 84), 4, "eafcff")
	end
	D.lines(wild * 0.55 + D.span(t, 12, 12.5) * 0.8)
	D.tint(Color3.fromRGB(222, 246, 255), 0.1, 0.14, 0.02 * early)
end

local function setup(s: any)
	s.Hero = D.giant(s, "Kraken", 4.6, "Tail")
	s.Arms = {}
	for index in RING do
		s.Arms[index] = D.giant(s, "Kraken", LONG, "Tail")
	end
	s.Ship = D.extra(s, "Shipwreck", 0, -900, 0, 1.5)
end

return {
	Name = "Kraken", Theme = "Abyss", Size = SIZE, Tone = "b48aff", Mist = "1d5c70", Colors = { "8a4ae8", "ffffff", "ff7ac0", "8fd8f0" }, Grab = "Plunge",
	Long = 12.8, From = 4.1, Title = 5, Cam = cam, Play = play, Setup = setup, Slow = { { 4.3, 4.75, 0.4 }, { 9.6, 9.98, 0.35 } },
	Cues = { { 0.05, "Deep", 0.9, 1.1 }, { 3, "Riser", 0.7, 0.8 }, { 3.6, "Quake", 0.9, 0.8 }, { 6.3, "Sweep", 0.7, 1 }, { 9.1, "BigRoar", 0.9, 1 }, { 11.2, "Plunge", 0.6, 1 } },
	Scatter = { { Names = { "SeaRock", "DarkRock" }, Count = 18, Near = 420, Far = 640, Size = { 5, 10 }, Seed = 12 } },
} :: D.Film
