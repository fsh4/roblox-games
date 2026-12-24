--!strict
local client = script.Parent.Parent
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Mover = require(client.Mover)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Track = require(script.Parent.Track)

local V = Vector3.new
local PI = math.pi
local at = Track.at
local RAINBOW = { "ff5a5f", "ff9f43", "ffe14d", "5ee06a", "4fc3ff", "4a7bff", "b06bff" }
local RADIUS, WIDE, PLANKS = 190, 6.2, 26
local FROM, TO = -1.32, 1.05

local RUN = Track.new({ { 0, FROM, 0.3 }, { 1.4, -0.86 }, { 3.3, -0.04, 0.46 }, { 4.1, 0.24 }, { 7.4, 0.62 }, { 8.4, 0.66, 0 }, { 10.6, 0.66 } })
local HOP = Track.new({ { 3.5, 0, 0 }, { 3.55, 0, 80 }, { 4.7, 84 }, { 6, 96 }, { 7.4, 108 }, { 8.5, 136 }, { 9.6, 132 }, { 10.6, 104 } })
local SEAT = Track.new({
	{ 0, V(-30, 17, 40), V(10, 0, 4) }, { 0.9, V(-6, 19, 50) }, { 2, V(6, 20, 92) }, { 3.3, V(20, 6, 98) }, { 4.5, V(52, -16, 84) }, { 5.8, V(92, 34, 50) }, { 7.2, V(80, 50, 40) }, { 8.3, V(26, 0, 128) }, { 9.6, V(-14, 14, 124) }, { 10.6, V(4, 48, 44) },
})
local LOOK = Track.new({ { 0, V(-6, 14, 0) }, { 1.1, V(4, 16, 0) }, { 2.4, V(4, 22, 0) }, { 4.4, V(4, 34, 0) }, { 6, V(12, 50, 0) }, { 7.2, V(14, 56, 0) }, { 8.3, V(0, 48, 0) }, { 9.6, V(0, 58, 0) }, { 10.6, V(0, 64, 0) } })
local FOV = Track.new({ { 0, 76 }, { 1.8, 68 }, { 3.4, 74 }, { 4.6, 62 }, { 6.2, 56 }, { 7.2, 52 }, { 8.3, 68 }, { 9.6, 58 }, { 10.6, 90 } })
local GLOW = Track.new({ { 5.6, 0 }, { 6.5, 1 }, { 7.2, 0.4 }, { 9, 0.5 }, { 10, 1 } })

local function arch(a: number): Vector3
	return V(math.sin(a) * RADIUS, math.cos(a) * RADIUS - 20, -150)
end

local function place(t: number): (Vector3, number)
	local a = at(RUN, t)
	return arch(a) + V(0, at(HOP, t), 0), a
end

local function cam(t: number): (Vector3, Vector3, number, number)
	local spot, a = place(t)
	local tilt = -a * 0.42 * (1 - D.span(t, 3.3, 4.4))
	local lean = CFrame.Angles(0, 0, tilt)
	return spot + lean * at(SEAT, t), spot + lean * at(LOOK, t), at(FOV, t), tilt * 0.75
end

local function play(s: any, t: number, dt: number)
	local spot, a = place(t)
	local air = D.span(t, 3.45, 3.75)
	local float = D.span(t, 4.3, 5.4)
	local tangent = V(math.cos(a), -math.sin(a), 0)
	local rise = math.clamp((at(HOP, t + 0.02) - at(HOP, t - 0.02)) / 0.04 / 130, -1, 1)
	local show = D.span(t, 7.3, 8.2)
	local along = tangent:Lerp(V(1, rise * 0.9 + 0.1, 0), air).Unit:Lerp(V(0.02, 0.04, 1), show).Unit
	local frame = CFrame.lookAlong(s.At * spot, s.At:VectorToWorldSpace(along)) * CFrame.Angles(0, float * -0.5 * (1 - show), 0)
	local p = s.Giant:walk(CFrame.new(V(a * RADIUS, 0, 0)), 0.95)
	s.Giant.Root = frame
	s.Trot = (s.Trot or 0) + dt * 2.4
	local shape = Gait.mix(Gait.gallop(p), Gait.leap(Gait.gallop(s.Trot, 0.35), math.clamp(0.25 + (t - 3.5) * 0.12, 0, 0.6)), air)
	local rear = D.span(t, 8.2, 8.7) * (1 - D.span(t, 9.6, 9.9))
	if rear > 0 then
		shape = Gait.mix(shape, Gait.rear({}, 1, s.Clock * 0.7), rear)
	end
	if t > 9.7 then
		shape = Gait.mix(shape, Gait.gallop(t * 13), D.span(t, 9.7, 10))
	end
	float *= 1 - show
	Gait.add(shape, "Neck", V(0.12 * float, -0.25 * float, 0))
	Gait.add(shape, "Head", V(-0.05 * float, -0.3 * float, 0))
	s.Giant:act(frame * CFrame.new(0, (1 - air) * math.max(0, math.sin(p + 1.9)) * 4.4, 0), shape, dt)
	s.Giant:face(if t > 6.35 and t < 6.5 then "Shut" else "Open")
	local hand = D.hang(s, along + V(0, 0.25, 0), s.Clock)
	local side = s.At:VectorToWorldSpace(V(0, 0, 2.4))
	D.wake(s, { hand - side, hand, hand + side }, { "ff9fd8", "ffffff", "a9dcff" })
	local head = a + 0.34
	if D.at(s, 8.6) then
		D.impact(s)
		Audio.play("Glory", 1.2, 1)
		Audio.play("Neigh", 0.9, 1)
		Fx.burst("Shock", s.At * (spot + V(0, 40, -20)), 4, "ffd0f0")
		Fx.burst("Hearts", s.At * (spot + V(0, 40, 0)), 24, "ff8fd0")
	end
	if D.at(s, 9.7) then
		Audio.play("Sweep", 0.9, 1.2)
		Audio.play("Riser", 2, 0.8)
	end
	if t > 7.6 and (s.Shower or 0) < t then
		s.Shower = t + 0.09
		local x = math.random(-170, 170)
		Fx.burst("Comet", s.At * (spot + V(x, 120, math.random(-160, -40))), 3, RAINBOW[math.random(1, 7)])
		D.chunks(s, spot + V(x, 110, math.random(-90, 10)), 2, 4, 4, 20, 10, { "ff9fd8", "a9dcff", "ffe27a", "ffffff" })
	end
	D.lines(D.hump((t - 0.6) / 2.8) * 0.45 + D.span(t, 9.7, 10) * 0.7)
	for index = 1, PLANKS do
		local mid = FROM - 0.1 + (index - 0.5) * (TO - FROM + 0.1) / PLANKS
		local grown = D.out((head - mid) / 0.22)
		local drop = (1 - grown) * 34
		for lane = 1, 7 do
			local part = s.Extra[(index - 1) * 7 + lane]
			if part then
				local far = RADIUS - 3
				Mover.put(part, if grown <= 0 then CFrame.new(0, -4000, 0) else s.At * CFrame.new(math.sin(mid) * far, math.cos(mid) * far - 20 - drop, -150 + (lane - 4) * WIDE) * CFrame.Angles(0, 0, -mid + (1 - grown) * 1.4))
			end
		end
	end
	if air < 0.5 then
		local beat = math.floor(p / PI)
		if s.Beat ~= beat then
			s.Beat = beat
			Fx.burst("Sky", s.At * (spot + V(0, 2, 0)), 7, RAINBOW[beat % 7 + 1])
			Audio.play("Hoof", 1 + beat % 7 * 0.06, 0.6)
			Audio.play("Shine", 0.8 + beat % 7 * 0.09, 0.3)
		end
	end
	if D.at(s, 0.1) then
		Audio.play("Neigh", 1, 0.9)
		Audio.play("Harp")
	end
	if D.at(s, 3.5) then
		Audio.play("Sweep", 1, 0.9)
		Audio.play("Glory", 1.1, 0.8)
		Fx.shake(0.3)
		Fx.burst("Comet", s.At * spot, 24, "ffe27a")
		Fx.burst("Hearts", s.At * spot, 16, "ff8fd0")
	end
	if D.at(s, 5.6) then
		Audio.play("Riser", 1.3, 0.8)
	end
	local glow = at(GLOW, t)
	local horn = s.Giant:top("Head", -0.6)
	if D.at(s, 6.5) then
		Audio.play("Harp", 1.2, 1)
		Audio.play("Neigh", 1.1, 0.9)
		Fx.burst("Flare", horn, 1, "fff3b0")
	end
	D.panel(s, "Burst", if glow > 0.02 then D.near(s, horn) else nil, 10 + glow * 46 + D.span(t, 10.1, 10.6) * 170, 0.12, "fff3c8", s.Clock * 0.7)
	if D.every(s, if air > 0.5 then 0.07 else 0.12, dt) then
		Fx.burst("Sky", hand, 3, RAINBOW[math.floor(t * 9) % 7 + 1])
		if glow > 0.2 then
			Fx.burst("Twinkle", horn, 2, "fff3b0")
		end
	end
	D.tint(nil, 0.1, 0.08, 0)
end

return {
	Name = "Unicorn", Theme = "Dawn", Size = 5.2, Tone = "ff9fe0", Mist = "ffe4f6", Colors = { "ff9fd8", "a9dcff", "ffffff", "ffe27a", "c79bff" }, Grab = "Harp",
	Long = 10.6, From = 5.6, Title = 4.6, Cam = cam, Play = play, Slow = { { 3.8, 4.3, 0.5 }, { 8.65, 9.2, 0.5 } },
	Scatter = {
		{ Names = { "GiantTree" }, Count = 14, Near = 340, Far = 600, Size = { 1.4, 2.4 }, Seed = 31 },
		{ Names = { "Bush", "Mushroom", "Crystal", "Flowers" }, Count = 26, Near = 60, Far = 300, Size = { 1.6, 3.4 }, Seed = 32 },
	},
	Setup = function(s: any)
		local long = RADIUS * (TO - FROM + 0.1) / PLANKS
		for _ = 1, PLANKS do
			for lane = 1, 7 do
				local part = D.solid(s, V(long + 0.6, 3, WIDE), RAINBOW[lane])
				part.CFrame = CFrame.new(0, -4000, 0)
			end
		end
	end,
} :: D.Film
