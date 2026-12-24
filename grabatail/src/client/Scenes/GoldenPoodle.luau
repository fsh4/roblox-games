--!strict
local client = script.Parent.Parent
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Track = require(script.Parent.Track)

local V = Vector3.new
local at = Track.at

local LIGHTS, OVER, PASS, SPRING, LAND, STAGE = 2.4, 5.1, 6.1, 6.7, 8.5, 24
local GOLD = { "ffd84a", "fff2b0", "ffb01f", "ffffff" }
local PATH = Track.new({
	{ 0, V(0, 0, -170) }, { LIGHTS + 0.3, V(0, 0, -170), V(0, 0, 0) }, { 3.4, V(0, 0, -132), V(0, 0, 84) }, { OVER, V(0, 0, 26), V(0, 0, 120) }, { PASS, V(0, 0, 168), V(0, 0, 130) }, { SPRING, V(0, 0, 236), V(0, 0, 110) }, { LAND, V(0, 0, 384), V(0, 0, 0) }, { 12, V(0, 0, 384) },
})
local SPIN = Track.new({ { SPRING, math.pi }, { LAND - 0.1, math.pi * 4 }, { 12, math.pi * 4 } })
local cam = Track.cam({
	{ 0, V(-96, 7, -64), V(20, 0, 0) }, { 2, V(-22, 12, -52) }, { 3.4, V(26, 18, 6) }, { OVER, V(12, 7, 90) }, { PASS, V(-10, 9, 104) }, { 7.2, V(-60, 24, 196) }, { LAND, V(-52, 34, 252) }, { 10, V(34, 44, 246) }, { 12, V(0, 84, 288) },
}, {
	{ 0, V(0, 52, -170) }, { 2, V(0, 62, -170) }, { 3.4, V(0, 60, -126) }, { OVER, V(-6, 62, 14) }, { OVER + 0.5, V(-90, 96, 96) }, { PASS, V(-20, 70, 236) }, { 7.2, V(0, 104, 306) }, { LAND, V(0, 84, 384) }, { 10, V(0, 92, 384) }, { 12, V(0, 118, 384) },
}, { { 0, 54 }, { 2, 60 }, { 3.4, 66 }, { OVER, 84 }, { PASS, 88 }, { 7.4, 64 }, { LAND, 72 }, { 10, 62 }, { 12, 82 } }, { { 0, 0.05 }, { 2.4, -0.04 }, { OVER, 0.06 }, { 5.6, -0.12 }, { 7.2, 0.08 }, { LAND, 0 }, { 11, -0.04 } })

local function flash(s: any)
	local side = if math.random() < 0.5 then -1 else 1
	Fx.burst("Flare", s.At * V(side * math.random(76, 130), math.random(12, 34), math.random(-200, 320)), 1, "ffffff")
	Audio.play("Snap", 1.5 + math.random() * 0.4, 0.25)
end

local function rocket(s: any, spot: Vector3, color: string)
	Fx.burst("Shock", s.At * spot, 2, color)
	Fx.burst("Star", s.At * spot, 22, color)
	Fx.burst("Twinkle", s.At * spot, 18, "ffffff")
	D.chunks(s, spot, 20, 5, 40, 90, 6, { color, "ffffff", "ffd84a" })
	Audio.play("Boomer", 1.3 + math.random() * 0.3, 0.6)
end

local function play(s: any, t: number, dt: number)
	local spot = at(PATH, t)
	local fast = Track.flow(PATH, t).Magnitude
	s.Run = (s.Run or 0) + dt * (1.5 + fast * 0.062)
	local over = D.hump((t - OVER) / (PASS - OVER))
	local air = D.hump((t - SPRING) / (LAND - SPRING))
	local stage = STAGE * D.span(t, LAND - 0.7, LAND)
	local moving = D.span(t, LIGHTS + 0.3, 3.2) * (1 - D.span(t, LAND - 0.2, LAND + 0.1))
	local shape: any = Gait.mix(Gait.stand(t, 1), Gait.walk(s.Run, 1.35), moving)
	if over > 0 then
		shape = Gait.mix(shape, Gait.leap(Gait.stand(t, 1), math.clamp((t - OVER) / (PASS - OVER), 0, 1)), D.span(over, 0, 0.4))
	end
	if air > 0 then
		local tuck = D.span(air, 0, 0.5)
		shape = Gait.mix(shape, Gait.stand(t, 1), tuck)
		shape.LegFR, shape.LegFL = V(1.1, 0, 0) * tuck, V(0.7, 0, 0) * tuck
		shape.ShinFR, shape.ShinFL = V(-1.5, 0, 0) * tuck, V(-1.2, 0, 0) * tuck
		shape.LegBR, shape.LegBL = V(-0.7, 0, 0) * tuck, V(-0.9, 0, 0) * tuck
		shape.Body = V(0.35 * tuck, 0, 0)
	end
	local rear = D.span(t, 9.4, 9.9) * (1 - D.span(t, 11.3, 11.8))
	if rear > 0 then
		shape = Gait.mix(shape, Gait.rear(Gait.stand(t, 1), 1, t * 0.6), rear)
	end
	local vain = moving * (1 - air)
	Gait.add(shape, "Head", V(0.16 * vain, math.sin(t * 2.1) * 0.4 * vain, math.sin(t * 2.1) * 0.12))
	Gait.add(shape, "Tail", V(0, 0, math.sin(t * 9) * 0.34))
	local dark = t < LIGHTS
	s.Giant:face(if dark or (t > 3.9 and t < 4.4) or (air > 0.55) or t > 10.3 then "Shut" else "Open")
	s.Giant:ink(if dark then Color3.fromRGB(26, 16, 36) else nil, Color3.fromRGB(255, 216, 74))
	s.Giant:rim(if dark or air > 0.4 or rear > 0.5 then Color3.fromRGB(255, 214, 92) else nil)
	D.act(s, 0, spot.Y + over * 44 + air * 108 + stage, spot.Z, at(SPIN, t), shape, dt, if over + air + rear > 0 then nil else stage + 2)
	s.Hand = D.hang(s, if over + air > 0.1 then V(math.sin(t * 3) * 0.4, 0.1, -1) elseif moving > 0.4 then V(math.sin(t * 9) * 0.7, -0.7, -0.7) else V(math.sin(t * 2.4) * 0.6, -1, -0.2), s.Clock)
	D.wake(s, if over + air > 0.05 then { s.Hand, s.Giant:spot("Head", V(3, 6, 0)), s.Giant:spot("Head", V(-3, 6, 0)) } else nil, { "ffffff", "ffd84a", "ffd84a" })
	for index, beam in s.Beams do
		local side = if index % 2 == 0 then 1 else -1
		local on = D.span(t, LIGHTS - 0.05, LIGHTS + 0.1)
		local base = V(side * 190, 4, -280 + index * 96)
		local lean = side * (0.5 + math.sin(t * 1.1 + index * 1.9) * 0.36)
		beam.Transparency = 1 - 0.17 * on
		beam.CFrame = s.At * CFrame.new(base) * CFrame.Angles(math.sin(t * 0.9 + index) * 0.4, 0, lean) * CFrame.Angles(0, 0, math.pi / 2) * CFrame.new(300, 0, 0)
	end
	if t > 0.4 and t < 9 and D.every(s, if dark then 0.2 else 0.11, dt) then
		flash(s)
	end
	if D.at(s, LIGHTS) then
		D.impact(s)
		Audio.play("Boomer", 1.1, 0.9)
		Audio.play("Glory", 1.05, 0.9)
		Fx.burst("Star", s.At * V(0, 70, -140), 30, "ffe27a")
		D.chunks(s, V(0, 110, -160), 40, 4, 40, 70, 40, GOLD)
	end
	if t > LIGHTS + 0.3 and t < SPRING and over < 0.05 then
		D.step(s, s.Run, math.pi / 2, "ffe7a8", "Hoof", 0.8, 0.1)
		if math.random() < dt * 14 then
			Fx.burst("Twinkle", s.At * V(math.random(-34, 34), math.random(10, 96), spot.Z), 2, "ffe27a")
		end
	end
	if D.at(s, OVER) or D.at(s, SPRING) then
		Audio.play("Sweep", 0.95, 1)
		D.quake(s, 0, spot.Z, 120, 8, "ffe7a8")
	end
	if D.at(s, PASS) then
		D.quake(s, 0, spot.Z, 150, 10, "ffe7a8", "Stomp", 0.8)
	end
	if D.at(s, 7.5) then
		D.impact(s)
		Audio.play("Shine", 1, 1)
		Fx.burst("Shock", s.At * V(0, 150, 306), 3, "ffe27a")
	end
	if t > SPRING + 0.2 and t < 11.6 and (s.Rain or 0) < t then
		s.Rain = t + 0.09
		D.chunks(s, V(math.random(-90, 90), 190, 384 + math.random(-60, 40)), 3, 4, 4, 16, 10, GOLD)
	end
	if D.at(s, LAND) then
		D.impact(s)
		D.quake(s, 0, 384, 260, 18, "ffe7a8", "Boomer", 0.9)
		Audio.play("Harp", 1, 0.9)
		D.chunks(s, V(0, STAGE, 384), 40, 5, 90, 80, 30, GOLD)
	end
	for index, moment in { 9.5, 9.85, 10.2, 10.5, 10.8, 11.1, 11.35 } do
		if D.at(s, moment) then
			local side = if index % 2 == 0 then 1 else -1
			rocket(s, V(side * (70 + index * 14), 130 + index % 3 * 44, 470), ({ "ffd84a", "ff7ac0", "7ae4ff", "ff8a4a" })[index % 4 + 1])
		end
	end
	D.lines(air * 0.35 + over * 0.6)
	D.tint(Color3.fromRGB(255, 246, 226), if dark then -0.1 else 0.14, 0.13, if dark then -0.04 else 0.02)
end

local function setup(s: any)
	local rug = D.solid(s, V(96, 2, 640), "c4203c")
	rug.CFrame = s.At * CFrame.new(0, 1, 50)
	for side = -1, 1, 2 do
		local edge = D.solid(s, V(6, 3, 640), "ffcf4a")
		edge.CFrame = s.At * CFrame.new(side * 51, 1.5, 50)
		for index = 0, 9 do
			local z = -250 + index * 64
			local post = D.solid(s, V(5, 24, 5), "ffcf4a")
			post.CFrame = s.At * CFrame.new(side * 66, 12, z)
			local knob = D.ball(s, 9, "fff0b0")
			knob.CFrame = s.At * CFrame.new(side * 66, 27, z)
			if index < 9 then
				for half = -1, 1, 2 do
					local rope = D.solid(s, V(3, 3, 33), "9a1430")
					rope.CFrame = s.At * CFrame.new(side * 66, 18, z + 32 + half * 15) * CFrame.Angles(half * -0.24, 0, 0)
				end
			end
		end
	end
	s.Beams = {}
	for index = 1, 6 do
		local beam = D.part(Enum.PartType.Cylinder, Enum.Material.Neon, "fff0b8")
		beam.Size = V(600, 30, 30)
		beam.Transparency = 1
		table.insert(s.Extra, beam)
		s.Beams[index] = beam
	end
end

return {
	Name = "GoldenPoodle", Theme = "Gala", Size = 6, Tone = "ffd84a", Mist = "ffe9a8", Colors = { "ffd84a", "ffffff", "ffb01f", "ff7ac0" }, Grab = "Harp",
	Long = 11.9, From = 6.6, Title = LIGHTS + 0.5, Cam = cam, Play = play, Setup = setup, Slow = { { 7.3, 7.95, 0.42 } },
	Cues = { { 0.1, "Deep", 1.3, 0.7 }, { 1.3, "Riser", 1.2, 0.8 }, { 3.9, "Shine", 1.2, 0.6 }, { 6.5, "Riser", 1.8, 0.6 }, { 9.4, "Glory", 1.15, 0.8 } },
	Props = { { Name = "Podium", X = 0, Z = 384, Size = 3.4 } },
	Scatter = { { Names = { "GlassTower", "TowerA", "TowerB", "TowerC" }, Count = 26, Near = 480, Far = 660, Size = { 3.4, 6 }, Seed = 9 }, { Names = { "StreetLamp", "CityTree" }, Count = 26, Near = 170, Far = 420, Size = { 2, 2.8 }, Seed = 5, Lane = 130 } },
} :: D.Film
