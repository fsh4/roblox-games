--!strict
local client = script.Parent.Parent
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Track = require(script.Parent.Track)

local V = Vector3.new
local PI = math.pi
local at = Track.at

local WAY = Track.new({ { 0, V(-130, 0, 330), V(60, 0, -140) }, { 1.6, V(70, 0, 110) }, { 3, V(-40, 0, -90) }, { 4.6, V(0, 0, -330) }, { 6.2, V(0, 0, -510), V(0, 0, -90) }, { 8.2, V(-20, 0, -590), V(10, 0, -30) }, { 10.6, V(0, 0, -650), V(0, 0, -30) } })
local SEAT = Track.new({
	{ 0, V(0, 300, 46) }, { 1.7, V(-16, 262, 60) }, { 3.1, V(46, 52, 136) }, { 4.1, V(128, 34, 34) }, { 5.1, V(76, 10, -122) }, { 6.1, V(20, 40, -178) }, { 7.2, V(-96, -20, -120) }, { 8.3, V(-40, -46, -176) }, { 9.6, V(16, -20, -178) }, { 10.6, V(4, 70, -84) },
})
local LOOK = Track.new({ { 0, V(0, 0, -26) }, { 1.7, V(0, 10, -30) }, { 3.1, V(0, 54, -10) }, { 4.1, V(0, 58, -6) }, { 5.1, V(0, 66, -10) }, { 6.1, V(0, 74, -20) }, { 7.2, V(0, 60, 0) }, { 8.3, V(0, 62, 0) }, { 9.6, V(0, 66, -20) }, { 10.6, V(0, 72, -50) } })
local FOV = Track.new({ { 0, 62 }, { 1.7, 58 }, { 3, 78 }, { 4.4, 66 }, { 6, 74 }, { 7.2, 78 }, { 8.4, 70 }, { 9.6, 62 }, { 10.6, 72 } })
local ROLL = Track.new({ { 0, 0.1 }, { 1.6, -0.08 }, { 2.9, 0.14 }, { 4.2, -0.05 }, { 6.2, 0 }, { 7.2, 0.14 }, { 8.6, -0.05 }, { 10.6, 0 } })
local HOP = Track.new({ { 5, 0, 0 }, { 5.05, 0, 90 }, { 6, 62 }, { 7.2, 150 }, { 8.4, 214 }, { 9.6, 218 }, { 10.6, 200 } })
local GLOW = Track.new({ { 8.6, 0 }, { 9.6, 0.55 }, { 10.6, 1 } })

local function cam(t: number): (Vector3, Vector3, number, number)
	local spot = at(WAY, t) + V(0, at(HOP, t) * D.span(t, 5.6, 6.8), 0)
	return spot + at(SEAT, t), spot + at(LOOK, t), at(FOV, t), at(ROLL, t)
end

local function play(s: any, t: number, dt: number)
	local spot, flow = at(WAY, t), Track.flow(WAY, t)
	local yaw = math.atan2(-flow.X, -flow.Z)
	local hop = at(HOP, t)
	local air = D.span(t, 5, 5.2)
	s.Trot = (s.Trot or 0) + dt * 7
	local p = s.Giant:walk(D.place(s, spot.X, 0, spot.Z, yaw), 0.95)
	local shape = Gait.mix(Gait.gallop(p), Gait.mix(Gait.leap(Gait.gallop(p, 0.2), math.clamp((t - 5) / 2.6, 0, 0.6)), Gait.gallop(s.Trot, 0.9), D.span(t, 6, 6.6)), air)
	Gait.add(shape, "Body", V(0.2 * D.hump((t - 6) / 2.6), 0, math.sin(t * 1.6) * 0.08 * air))
	Gait.add(shape, "Head", V(0.1 * air, math.sin(s.Clock * 3) * 0.08, 0))
	s.Giant:face(if t > 5.5 and t < 5.68 then "Shut" else "Open")
	D.act(s, spot.X, hop + (1 - air) * math.max(0, math.sin(p + 1.9)) * 5, spot.Z, yaw, shape, dt)
	local hand = D.hang(s, flow.Unit + V(0, 0.15, 0), s.Clock)
	D.wake(s, { hand }, { "ffffff" })
	if air < 0.4 then
		D.step(s, p, PI, "ffffff", "Hoof", 0.8, 0.12)
		if D.every(s, 0.05, dt) then
			Fx.burst("Gust", s.At * (spot + V(math.random(-14, 14), 4, 24)), 2, "ffffff", s.At:VectorToWorldSpace(V(0, 0.7, 0.7)))
		end
	end
	if D.at(s, 0.1) then
		Audio.play("Sleigh", 1, 1)
		Audio.play("Gale", 1.1, 0.5)
	end
	if D.at(s, 2.2) then
		Audio.play("Sweep", 0.9, 0.9)
	end
	if D.at(s, 4) then
		Audio.play("Sleigh", 1.1, 0.8)
	end
	if D.at(s, 5) then
		Audio.play("Leap", 0.8, 1)
		Audio.play("Glory", 1.15, 0.8)
		D.chunks(s, spot + V(0, 6, 20), 22, 7, 90, 60, 30, { "ffffff", "ff4a55", "5ee06a", "ffd84a", "4fc3ff" })
		Fx.shake(0.32)
	end
	if D.at(s, 6.2) then
		Audio.play("Sleigh", 1.15, 1)
		Audio.play("Gale", 1, 0.8)
	end
	if D.at(s, 8.3) then
		D.impact(s)
		Audio.play("Glory", 1.05, 1)
		Audio.play("Harp", 1, 0.8)
		Fx.burst("Shock", s.At * (spot + V(0, hop + 50, 0)), 4, "ffffff")
	end
	if air > 0.9 and (s.Gift or 0) < t then
		s.Gift = t + 0.1
		D.chunks(s, V(spot.X + math.random(-110, 110), hop + 150, spot.Z + math.random(-30, 110)), 2, 7, 4, 14, 8, { "ff4a55", "5ee06a", "ffd84a", "4fc3ff", "ffffff" })
		Fx.burst("Twinkle", s.At * (spot + V(math.random(-20, 20), hop + 4, 30)), 5, "ffffff")
	end
	if D.at(s, 8.9) then
		Audio.play("Riser", 1.4, 0.7)
	end
	D.panel(s, "Moonface", if t > 5.6 then V(-60, 330, 300) else nil, 420 * D.span(t, 5.6, 7), 0, "fff8e0")
	D.lines(D.hump((t - 1.4) / 2.6) * 0.4 + D.hump((t - 5) / 2.4) * 0.6)
	local glow = at(GLOW, t)
	local nose = s.Giant:spot("Head", V(0, 1.2, -5.6))
	if D.at(s, 9.6) then
		Audio.play("Shine", 1, 1.1)
		Fx.burst("Twinkle", nose, 14, "ffb0a0")
	end
	D.panel(s, "Glow", if glow > 0.02 then D.near(s, nose) else nil, 6 + glow * 26 + D.span(t, 10.1, 10.6) * 90, 0.15, "ff5a4a", s.Clock * 0.4)
	D.tint(nil, 0.08, 0.1, 0)
end

return {
	Name = "Reindeer", Theme = "Aurora", Size = 5.6, Tone = "9ff0ff", Mist = "fff4f0", Colors = { "ffffff", "9ff0ff", "ff8a7a", "ffe27a" }, Grab = "Sleigh",
	Long = 10.6, From = 5.6, Title = 5.2, Cam = cam, Play = play, Slow = { { 5.15, 5.6, 0.45 }, { 8.35, 8.9, 0.5 } },
	Scatter = {
		{ Names = { "SnowPine" }, Count = 44, Near = 120, Far = 640, Size = { 1.6, 3 }, Seed = 12, Lane = 130 },
		{ Names = { "SnowRock", "SnowPine", "Snowman" }, Count = 16, Near = 60, Far = 420, Size = { 0.9, 1.6 }, Seed = 4, Lane = 105 },
	},
} :: D.Film
