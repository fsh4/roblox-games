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

local WAY = Track.new({ { 0, V(-130, 0, 330), V(60, 0, -140) }, { 1.6, V(70, 0, 110) }, { 3, V(-40, 0, -90) }, { 4.6, V(0, 0, -330) }, { 7.4, V(0, 0, -720), V(0, 0, -130) } })
local SEAT = Track.new({
	{ 0, V(0, 300, 46) }, { 1.7, V(-16, 262, 60) }, { 3.1, V(46, 52, 136) }, { 4.1, V(128, 34, 34) }, { 5.1, V(76, 10, -122) }, { 6.1, V(20, 48, -178) }, { 7.4, V(4, 82, -96), V(-4, 14, 40) },
})
local LOOK = Track.new({ { 0, V(0, 0, -26) }, { 1.7, V(0, 10, -30) }, { 3.1, V(0, 54, -10) }, { 4.1, V(0, 58, -6) }, { 5.1, V(0, 66, -10) }, { 6.1, V(0, 78, -20) }, { 7.4, V(0, 68, -50) } })
local FOV = Track.new({ { 0, 62 }, { 1.7, 58 }, { 3, 78 }, { 4.4, 66 }, { 6, 74 }, { 7.4, 60 } })
local ROLL = Track.new({ { 0, 0.1 }, { 1.6, -0.08 }, { 2.9, 0.14 }, { 4.2, -0.05 }, { 7.4, 0 } })
local HOP = Track.new({ { 5, 0, 0 }, { 5.05, 0, 90 }, { 6, 52 }, { 6.8, 26 }, { 7.4, 0 } })
local GLOW = Track.new({ { 5.7, 0 }, { 6.6, 0.55 }, { 7.4, 1 } })

local function cam(t: number): (Vector3, Vector3, number, number)
	local spot = at(WAY, t)
	return spot + at(SEAT, t), spot + at(LOOK, t), at(FOV, t), at(ROLL, t)
end

local function play(s: any, t: number, dt: number)
	local spot, flow = at(WAY, t), Track.flow(WAY, t)
	local yaw = math.atan2(-flow.X, -flow.Z)
	local hop = at(HOP, t)
	local air = D.span(t, 5, 5.2) * (1 - D.span(t, 6.9, 7.3))
	local p = s.Giant:walk(D.place(s, spot.X, 0, spot.Z, yaw), 0.95)
	local shape = Gait.mix(Gait.gallop(p), Gait.leap(Gait.gallop(p, 0.2), math.clamp((t - 5) / 2.6, 0, 1)), air)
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
	if D.at(s, 5.9) then
		Audio.play("Riser", 1.4, 0.7)
	end
	local glow = at(GLOW, t)
	local nose = s.Giant:spot("Head", V(0, 1.2, -5.6))
	if D.at(s, 6.55) then
		Audio.play("Shine", 1, 1.1)
		Fx.burst("Twinkle", nose, 14, "ffb0a0")
	end
	D.panel(s, "Glow", if glow > 0.02 then D.near(s, nose) else nil, 6 + glow * 26 + D.span(t, 6.9, 7.4) * 90, 0.15, "ff5a4a", s.Clock * 0.4)
	D.tint(nil, 0.08, 0.1, 0)
end

return {
	Name = "Reindeer", Theme = "Aurora", Size = 5.6, Tone = "9ff0ff", Mist = "fff4f0", Colors = { "ffffff", "9ff0ff", "ff8a7a", "ffe27a" }, Grab = "Sleigh",
	Long = 7.4, From = 4.4, Title = 5.2, Cam = cam, Play = play,
	Scatter = {
		{ Names = { "SnowPine" }, Count = 44, Near = 120, Far = 640, Size = { 1.6, 3 }, Seed = 12, Lane = 130 },
		{ Names = { "SnowRock", "SnowPine", "Snowman" }, Count = 16, Near = 60, Far = 420, Size = { 0.9, 1.6 }, Seed = 4, Lane = 105 },
	},
} :: D.Film
