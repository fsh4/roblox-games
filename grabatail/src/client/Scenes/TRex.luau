--!strict
local client = script.Parent.Parent
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Pose = require(client.Pose)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Track = require(script.Parent.Track)

local V = Vector3.new
local PI = math.pi
local sin = math.sin
local at = Track.at

local WHERE = Track.new({ { 0, 210, -150 }, { 2.5, -140, -110 }, { 3.5, -178 }, { 6.1, -172 }, { 7.3, -70 } })
local FACE = Track.new({ { 2.5, 0 }, { 3.75, PI + 0.12 }, { 7.3, PI } })
local EYE = Track.new({ { 0, V(3, 2.4, 15), V(0, 0, -4) }, { 1.5, V(3.5, 2, 10) }, { 3.4, V(-6, 2.2, 17) }, { 5, V(-6, 2.6, 21) }, { 6.3, V(-7, 4, 14) }, { 7.3, V(-3, 6, 4) } })
local AIM = Track.new({ { 0, V(0, 5, -30) }, { 0.75, V(-2, 14, -24) }, { 1.35, V(-2, 60, -40) }, { 2.1, V(0, 66, -110) }, { 2.9, V(0, 70, -170) }, { 4.1, V(2, 86, -170) }, { 5.2, V(3, 74, -140) }, { 6.4, V(0, 70, -110) }, { 7.3, V(0, 58, -60) } })
local FOV = Track.new({ { 0, 70 }, { 1.4, 80 }, { 3.2, 70 }, { 4.6, 76 }, { 6.2, 68 }, { 7.3, 86 } })
local ROLL = Track.new({ { 0, 0 }, { 1.4, 0.05 }, { 3.6, -0.04 }, { 7.3, 0.03 } })
local ROAR = Track.new({ { 4.05, 0 }, { 4.35, -0.28 }, { 4.62, 1 }, { 5.7, 1 }, { 6.05, 0 } })
local BITE = Track.new({ { 6.05, 0 }, { 6.4, -0.25 }, { 7.15, 1 }, { 7.3, 1 } })

local function cam(t: number): (Vector3, Vector3, number, number)
	return at(EYE, t), at(AIM, t), at(FOV, t), at(ROLL, t)
end

local function flash(s: any, seed: number, x: number, loud: number)
	D.bolt(s, V(x, 460, -620), V(x + 40, 20, -640), seed, 9)
	Audio.play("Thunder", 1, loud)
	s.Lit = 0.16
end

local function play(s: any, t: number, dt: number)
	local z = at(WHERE, t)
	local yaw = at(FACE, t)
	local pace = math.clamp(math.abs(Track.flow(WHERE, t)) / 110, 0, 1)
	local turn = D.span(t, 2.4, 2.9) * (1 - D.span(t, 3.4, 3.9))
	local roar, bite = at(ROAR, t), at(BITE, t)
	local reach = 0.62
	local p = s.Giant:walk(D.place(s, 0, 0, z, yaw), reach) + turn * (t - 2.4) * 4
	local shape = Gait.mix(Gait.stand(s.Clock), Gait.biped(p, reach / 0.72), math.max(pace, turn * 0.6))
	Gait.add(shape, "Head", V(0, turn * 0.7, 0))
	Gait.add(shape, "Neck", V(0, turn * 0.5, 0))
	if roar ~= 0 then
		Gait.add(shape, "Body", V(-0.3 * roar, 0, 0))
		Gait.add(shape, "Neck", V(-0.34 * roar, sin(s.Clock * 7) * 0.07 * math.max(roar, 0), 0))
		Gait.roar(shape, math.max(roar, 0), s.Clock)
		Gait.add(shape, "WingR", V(0.8 * roar, 0, 0))
		Gait.add(shape, "WingL", V(0.8 * roar, 0, 0))
	end
	if bite ~= 0 then
		Gait.add(shape, "Body", V(-0.42 * bite, 0, 0))
		Gait.add(shape, "Neck", V(-0.5 * bite, 0, 0))
		shape.Jaw = V(-1.1 * D.span(t, 6.2, 6.7) * (1 - D.span(t, 7.12, 7.28)), 0, 0)
	end
	s.Giant:face(if t > 3.2 and t < 3.5 then "Shut" else "Mad")
	D.act(s, 0, 0, z, yaw, shape, dt, 0)
	if t < 3.9 or t > 6 then
		D.step(s, p, PI, "6f8f7a", "Stomp", 1.2, 0.42)
	end
	s.Lit = math.max(0, (s.Lit or 0) - dt)
	D.tint(nil, -0.12, 0.12 + s.Lit * 2.4, s.Lit)
	if s.Lit <= 0 then
		D.dark()
	end
	if D.at(s, 0.2) then
		Audio.play("Growl", 0.8, 0.9)
	end
	if D.at(s, 2.3) then
		flash(s, 4, 190, 0.8)
	end
	if D.at(s, 4.55) then
		Audio.play("BigRoar", 1, 1.3)
		Audio.play("Glory", 0.9, 0.6)
		Fx.shake(0.42)
		flash(s, 9, -190, 1)
		D.chunks(s, V(0, 2, -120), 24, 6, 80, 60, 40, { "2c5238", "3c6a4a", "6b4a32" })
	end
	if roar > 0.6 and D.every(s, 0.08, dt) then
		Fx.shake(0.3)
		Fx.burst("Blast", s.Giant:spot("Jaw", V(0, 1.5, -9)), 5, "dff5e6", s.At:VectorToWorldSpace(V(0, -0.5, 1)))
		Fx.burst("Leaves", s.At * V(0, 8, -34), 5, "4f9a4a")
	end
	if D.at(s, 6.35) then
		Audio.play("BigRoar", 1.25, 0.9)
	end
	if D.at(s, 7.14) then
		Audio.play("Snap", 0.8, 1.2)
		Fx.shake(0.42)
	end
	local blown = D.span(t, 4.5, 4.7) * (1 - D.span(t, 5.8, 6.2))
	local slide = Track.at(s.Slide, t)
	local crouch = D.span(t, 0.5, 1) * (1 - D.span(t, 2, 2.4))
	D.stand(s, slide * 0.45, -crouch * 0.6, slide, 0, 0.42 * blown + crouch * 0.2, if blown > 0.4 then Pose.flail(s.Clock * 0.8) else Pose.brace(s.Clock), false)
end

return {
	Name = "TRex", Theme = "Rain", Size = 6, Tone = "a8ffb8", Mist = "0b1c18", Colors = { "7be84a", "ffffff", "ffe27a", "b8ffcf" }, Grab = "Stomp",
	Long = 7.3, From = 3.95, Title = 4.7, Cam = cam, Play = play,
	Scatter = {
		{ Names = { "FernTree", "JungleTree" }, Count = 30, Near = 240, Far = 560, Size = { 2, 3.4 }, Seed = 5, Lane = 90 },
		{ Names = { "Fern", "DarkFern", "MossRock", "Bush" }, Count = 26, Near = 34, Far = 210, Size = { 1.4, 2.8 }, Seed = 9, Lane = 44 },
	},
	Props = { { Name = "Ribs", X = -130, Z = -210, Size = 1.8, Yaw = 0.6 }, { Name = "Ribs", X = 180, Z = -60, Size = 1.6, Yaw = 2 } },
	Setup = function(s: any)
		s.Slide = Track.new({ { 4.5, 0 }, { 5.3, 9 } })
	end,
} :: D.Film
