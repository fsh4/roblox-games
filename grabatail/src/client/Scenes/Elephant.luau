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
local at = Track.at

local REST = -71
local WALK = Track.new({ { 0, -185, 60 }, { 1.7, REST } })
local TRUNK = Track.new({ { 0, V(0, 0.05, 0.15) }, { 0.9, V(-0.12, 0, 0.1) }, { 1.75, V(0, 0, 0.1) }, { 2, V(-0.04, 0.06, 0.5) }, { 3.1, V(0.75, 0.7, 0.7) }, { 4.1, V(1.7, 0.65, 0.3) }, { 4.5, V(1.55, 0.6, 0.3) }, { 4.75, V(2.2, 0.5, 0.1) }, { 5.5, V(1, 0.6, 0.4) }, { 6, V(0.75, 0.75, 0.75) }, { 7.4, V(0.7, 0.75, 0.75) } })
local TIP = Track.new({ { 1.75, V(0, 3, 0) }, { 2, V(0, 3, 0) }, { 3.1, V(0, 58, 34) }, { 4.1, V(0, 97, 12) }, { 4.5, V(0, 94, 17) }, { 4.9, V(0, 126, -8) }, { 5.5, V(0, 97, -20) }, { 7.4, V(0, 97, -20) } })
local SEAT = Track.new({ { 0, V(8, 3, 20) }, { 1.7, V(26, 5, 24) }, { 3, V(46, 8, 26) }, { 4.2, V(26, 14, 44) }, { 5, V(8, 12, 66) }, { 6, V(-6, -8, 112) }, { 7.4, V(-2, -14, 104) } })
local LOOK = Track.new({ { 0, V(0, 46, -110) }, { 1.4, V(-4, 36, -50) }, { 2.4, V(-6, 12, -30) }, { 3.4, V(0, 0, -40) }, { 4.4, V(0, -4, -70) }, { 5.4, V(0, -14, -30) }, { 7.4, V(0, -18, 0) } })
local FOV = Track.new({ { 0, 78 }, { 2, 72 }, { 3.6, 76 }, { 4.6, 82 }, { 6, 70 }, { 7.4, 74 } })
local ROLL = Track.new({ { 0, 0 }, { 2.6, 0.06 }, { 4, -0.05 }, { 5.4, 0 }, { 7.4, 0 } })
local CALL = Track.new({ { 5.6, 0 }, { 5.95, -0.2 }, { 6.25, 1 }, { 7.4, 1 } })
local TOSS = 4.62

local function cam(t: number): (Vector3, Vector3, number, number)
	local spot = at(TIP, t)
	return spot + at(SEAT, t), spot + at(LOOK, t), at(FOV, t), at(ROLL, t)
end

local function play(s: any, t: number, dt: number)
	local z = at(WALK, t)
	local pace = math.clamp(Track.flow(WALK, t) / 40, 0, 1)
	local call = at(CALL, t)
	local p = s.Giant:walk(D.place(s, 0, 0, z, PI), 0.72)
	local shape = Gait.mix(Gait.stand(s.Clock), Gait.walk(p, 1.1), pace)
	local curl = at(TRUNK, t)
	shape.Trunk, shape.Trunk2, shape.Trunk3 = V(curl.X, 0, 0), V(curl.Y, 0, 0), V(curl.Z, 0, 0)
	local flap = math.sin(s.Clock * 5) * 0.22 + 0.25
	shape.EarR, shape.EarL = V(0, -flap - math.max(call, 0) * 0.7, 0), V(0, flap + math.max(call, 0) * 0.7, 0)
	Gait.add(shape, "Head", V(-0.16 * D.span(t, 1.2, 1.7) * (1 - D.span(t, 2, 2.6)) + 0.12 * D.hump((t - 4.5) / 0.5) + 0.1 * call, 0, 0))
	s.Giant:face(if (t > 2.7 and t < 2.86) or (t > 5.2 and t < 5.36) then "Shut" else "Open")
	D.act(s, 0, 0, z, PI, shape, dt, 0)
	if pace > 0.15 then
		D.step(s, p, PI, "d9a860", "Stomp", 1, 0.3)
	end
	local tip = s.Giant:spot("Trunk3", V(0, -2.4, 0))
	local held = D.span(t, 1.72, 2)
	if t < TOSS then
		local feet = s.At * V(0, 3, 0)
		local spot = feet:Lerp(tip, held)
		s.Last3 = spot
		D.rider(s, CFrame.new(spot) * s.At.Rotation * CFrame.Angles(-0.1 * held, 0, math.sin(s.Clock * 2.4) * 0.12 * held), if held < 0.4 then Pose.brace(s.Clock) else Pose.mix(Pose.flail(s.Clock * 0.7), Pose.cheer(s.Clock), D.span(t, 3, 3.8)), false)
	else
		local k = D.span(t, TOSS, 5.45)
		local seat = s.Giant:top("Head", 3) + V(0, 1.4, 0)
		local from = s.Last3 or seat
		local spot = from:Lerp(seat, k) + V(0, math.sin(k * PI) * 34, 0)
		D.rider(s, CFrame.new(spot) * s.At.Rotation * CFrame.Angles(k * PI * 2, PI * D.span(t, TOSS, 5.3), 0), if k < 0.95 then Pose.flail(s.Clock) elseif t < 6 then Pose.sit(s.Clock) else Pose.cheer(s.Clock), false)
	end
	if D.at(s, 0.1) then
		Audio.play("Savanna", 1, 0.6)
	end
	if D.at(s, 1.75) then
		Audio.play("Swipe", 0.8, 0.8)
		Fx.burst("Dust", s.At * V(0, 2, 0), 12, "e8c080")
	end
	if D.at(s, 2.15) then
		Audio.play("Sweep", 0.8, 0.8)
	end
	if D.at(s, 3.6) then
		Audio.play("Glory", 1, 0.9)
	end
	if D.at(s, TOSS) then
		Audio.play("Leap", 0.9, 1)
	end
	if D.at(s, 5.45) then
		Audio.play("Land", 1.1, 0.8)
		Fx.burst("Star", s.Giant:top("Head", 3), 8, "ffe27a")
	end
	if D.at(s, 6.12) then
		Audio.play("Trumpet", 0.9, 1.2)
		Audio.play("Geyser", 1, 1.1)
		Fx.shake(0.4)
	end
	if t > 6.15 then
		s.Wet = (s.Wet or 0) - dt
		if s.Wet <= 0 then
			s.Wet = 0.04
			local mouth = s.Giant:spot("Trunk3", V(0, -4.2, 0))
			local eye = s.At * (cam(t))
			local way = (eye + V(0, 6, 0) - mouth).Unit
			Fx.burst("Foam", mouth, 6, "dff6ff", way)
			Fx.burst("Blast", mouth, 4, "8fdcff", way)
			Fx.shake(0.16)
		end
	end
	D.panel(s, "Moonface", V(-170, 230, -900), 260, 0, "fff2b8")
	D.tint(Color3.fromRGB(255, 240, 220), 0.08, 0.08, 0)
end

return {
	Name = "Elephant", Theme = "Sunset", Size = 5.4, Tone = "ffd27a", Mist = "dff6ff", Colors = { "ffd27a", "ffffff", "8fdcff", "ff9f43" }, Grab = "Trumpet",
	Long = 7.4, From = 4.1, Title = 5.2, Cam = cam, Play = play,
	Scatter = {
		{ Names = { "Acacia", "Acacia", "Baobab" }, Count = 26, Near = 270, Far = 640, Size = { 1.8, 3 }, Seed = 25 },
		{ Names = { "DryGrass", "Termite", "Rock", "Bush" }, Count = 26, Near = 60, Far = 240, Size = { 1.4, 2.6 }, Seed = 14, Lane = 60 },
	},
} :: D.Film
