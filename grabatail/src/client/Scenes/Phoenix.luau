--!strict
local client = script.Parent.Parent
local Flair = require(client.Flair)
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Pose = require(client.Pose)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Track = require(script.Parent.Track)

local V = Vector3.new
local at = Track.at

local BURST, TOP, DIVE, SKIM = 3, 6.4, 8.8, 10.3
local PATH = Track.new({
	{ BURST, V(0, -70, 0) }, { BURST + 0.5, V(0, 26, 0), V(0, 160, 0) }, { 3.9, V(56, 72, 0), V(20, 80, -120) }, { 4.5, V(0, 130, -80), V(-150, 90, 0) }, { 5.1, V(-80, 186, 0), V(0, 90, 140) }, { 5.7, V(0, 236, 70), V(120, 80, 0) },
	{ TOP, V(30, 290, -60), V(-10, 50, -120) }, { 7.6, V(0, 318, -120), V(0, 0, 0) }, { DIVE, V(0, 312, -120), V(0, -40, 0) }, { SKIM - 0.35, V(0, 60, 20), V(0, -200, 170) }, { SKIM + 0.1, V(0, 14, 120), V(0, 0, 230) }, { 11.6, V(0, 22, 380), V(0, 90, 170) }, { 13, V(0, 200, 560), V(0, 150, 120) },
})
local cam = Track.cam({
	{ 0, V(34, 9, 62), V(-4, 0, -6) }, { 2.2, V(18, 12, 40) }, { BURST, V(14, 14, 52) }, { BURST + 0.6, V(6, 16, 128) }, { 4.5, V(-90, 60, 110) }, { 5.4, V(-60, 150, 150) }, { TOP, V(44, 262, 70) }, { 7.6, V(16, 296, 52) }, { DIVE, V(-50, 262, 96) }, { 9.6, V(-84, 60, 170) },
	{ SKIM, V(-44, 20, 260) }, { 11.6, V(-10, 26, 540) }, { 13, V(0, 170, 700) },
}, {
	{ 0, V(0, 8, 0) }, { 2.2, V(0, 9, 0) }, { BURST, V(0, 14, 0) }, { BURST + 0.6, V(0, 74, 0) }, { 4.5, V(0, 160, -20) }, { 5.4, V(0, 230, 0) }, { TOP, V(16, 356, -80) }, { 7.6, V(0, 386, -120) }, { DIVE, V(0, 372, -120) }, { 9.6, V(0, 160, 0) }, { SKIM, V(0, 60, 130) }, { 11.6, V(0, 84, 390) }, { 13, V(0, 264, 560) },
}, { { 0, 62 }, { 2.2, 48 }, { BURST, 56 }, { BURST + 0.5, 86 }, { 5.4, 80 }, { 7.6, 70 }, { DIVE, 72 }, { SKIM, 92 }, { 11.6, 82 }, { 13, 96 } }, { { 0, 0.06 }, { 2.4, -0.03 }, { 4.5, 0.14 }, { 5.6, -0.1 }, { 7.6, 0 }, { 9.7, -0.14 }, { 11.4, 0.05 }, { 13, 0 } })

local function play(s: any, t: number, dt: number)
	local born = t > BURST
	local ember = D.span(t, 0.4, BURST)
	if not born then
		local beat = math.max(0, math.sin(t * t * 4.2)) ^ 3
		s.Egg.Size = Vector3.one * (13 + beat * 1.6 * ember)
		s.Egg.CFrame = s.At * CFrame.new(0, 10 + ember, 0) * CFrame.Angles(math.sin(t * 23) * 0.04 * ember, 0, math.sin(t * 19) * 0.05 * ember)
		s.Egg.Color = Color3.fromRGB(120, 70, 60):Lerp(Color3.fromRGB(255, 176, 64), ember * 0.6 + beat * 0.4)
		s.Core.Size = Vector3.one * (13.2 + ember * 2 + beat * 5)
		s.Core.Transparency = 0.95 - 0.35 * ember - beat * 0.15
		s.Core.CFrame = s.Egg.CFrame
		D.stand(s, 15, 0, 13, math.pi * 0.27, 0, Pose.mix(Pose.eager(s.Clock), Pose.brace(s.Clock), D.span(t, 1.6, 2.2)))
		local thump = math.floor(t * t * 4.2 / (math.pi * 2))
		if s.Thump ~= thump then
			s.Thump = thump
			Audio.play("Stomp", 1.6 + thump * 0.05, 0.35 + thump * 0.06)
			Fx.burst("Ember", s.At * V(0, 14, 0), 4 + thump * 2, "ffb84a")
			Fx.shake(0.06 + thump * 0.02)
		end
		if t > 1.5 and D.every(s, 0.16, dt) then
			D.chunks(s, V(math.random(-5, 5), 12, math.random(-5, 5)), 2, 1.4, 26, 18, 4, { "7a4a44", "ffb84a" })
		end
	else
		s.Egg.CFrame, s.Core.CFrame = CFrame.new(0, -4000, 0), CFrame.new(0, -4000, 0)
	end
	if D.at(s, BURST) then
		D.impact(s)
		Audio.play("Boomer", 1, 1.1)
		Audio.play("Flames", 0.8, 1.3)
		Audio.play("Bird2", 0.6, 1.2)
		D.quake(s, 0, 0, 380, 30, "ffc890", nil, 1)
		Fx.burst("Blast", s.At * V(0, 20, 0), 4, "ff9a3a")
		D.chunks(s, V(0, 14, 0), 50, 6, 150, 90, 14, { "ff7a1f", "ffd84a", "5a3430", "ffffff" })
		for index = 0, 13 do
			local a = index / 14 * math.pi * 2
			Fx.burst("Flame", s.At * V(math.cos(a) * 40, 4, math.sin(a) * 40), 8, "ff7a1f", Vector3.yAxis)
		end
	end
	if born then
		local spot = at(PATH, t)
		local flow = Track.flow(PATH, t)
		local wide = D.span(t, TOP, TOP + 0.7) * (1 - D.span(t, DIVE - 0.1, DIVE + 0.3))
		local dive = D.span(t, DIVE, DIVE + 0.4) * (1 - D.span(t, SKIM - 0.3, SKIM + 0.1))
		s.Beatwing = (s.Beatwing or 0) + dt * (7 + math.max(flow.Y, 0) * 0.03) * (1 - dive * 0.9) * (1 - wide * 0.55)
		local shape: any = Gait.fly(s.Beatwing, 1 - dive * 0.95)
		local first = 1 - D.span(t, BURST + 0.1, BURST + 0.55)
		local tuck = math.max(first * 1.1, dive)
		shape.WingR, shape.WingL = (shape.WingR :: Vector3) + V(0, -tuck * 0.9, -tuck * 0.25 + wide * 0.22), (shape.WingL :: Vector3) + V(0, tuck * 0.9, tuck * 0.25 - wide * 0.22)
		shape.Neck = V(-0.35 + wide * 0.35 + dive * 0.1, 0, 0)
		shape.Head = V(0.25 - wide * 0.2, 0, 0)
		Gait.add(shape, "Tail", V(-0.2 + wide * 0.35, 0, 0))
		local level = V(0, 0.1, -1)
		local lean = if t < BURST + 0.5 then V(0, 0, 1) elseif flow.Magnitude > 20 then flow.Unit else level
		local face = lean:Lerp(V(0, 0.06, 1), wide)
		local frame = CFrame.lookAlong(s.At * spot, s.At:VectorToWorldSpace(face.Unit), if math.abs(face.Unit.Y) > 0.97 then Vector3.zAxis else Vector3.yAxis)
		s.Frame = if s.Frame then s.Frame:Lerp(frame.Rotation, 1 - math.exp(-9 * dt)) else frame.Rotation
		local roll = D.span(t, SKIM + 0.3, SKIM + 1.1) * math.pi * 2
		s.Giant:face(if wide > 0.5 then "Open" else "Mad")
		s.Giant:act(CFrame.new(s.At * spot) * s.Frame * CFrame.new(0, 46, 0) * CFrame.Angles(wide * 0.5, 0, roll) * CFrame.new(0, -46, 0), shape, dt)
		s.Giant:rim(if wide > 0.4 then Color3.fromRGB(255, 226, 130) else nil)
		s.Hand = D.hang(s, if wide > 0.4 then V(math.sin(t * 2.4) * 0.5, -1, 0.1) else -flow.Unit + V(0, 0.12, 0), s.Clock)
		D.wake(s, { s.Hand, s.Giant:spot("TipR", V(6, 2, 4)), s.Giant:spot("TipL", V(-6, 2, 4)) }, { "ffffff", "ff9a3a", "ffd84a" })
		s.Heat = (s.Heat or 0) - dt
		if s.Heat <= 0 then
			s.Heat = if dive > 0.3 then 0.03 else 0.06
			Fx.burst("Ember", s.Giant:spot("Tail3", V(math.random(-6, 6), 0, 6)), 4, "ffcf5a")
			if dive > 0.3 then
				Fx.burst("Flame", s.Giant:spot("Body", V(math.random(-4, 4), 4, 6)), 5, if math.random() < 0.5 then "ff7a1f" else "ffd84a", Vector3.yAxis)
			end
		end
		local column = D.span(t, BURST, BURST + 0.3) * (1 - D.span(t, TOP - 0.4, TOP + 0.4))
		if column > 0.02 then
			for index = 0, 5 do
				local a = t * 5 + index * 1.05
				local high = (t * 170 + index * 52) % 310
				if D.every(s, 0.02, dt) or index == math.floor(t * 30) % 6 then
					Fx.burst("Flame", s.At * V(math.cos(a) * 26, high, math.sin(a) * 26), 2, if index % 2 == 0 then "ff7a1f" else "ffd84a", Vector3.yAxis)
				end
			end
		end
		if D.at(s, TOP + 0.5) then
			D.impact(s)
			Audio.play("Glory", 1, 1)
			Audio.play("Bird2", 0.5, 1.3)
			Fx.burst("Shock", s.At * V(0, 380, -110), 4, "ffe08a")
			Fx.burst("Star", s.At * V(0, 380, -110), 30, "ffe27a")
		end
		if wide > 0.5 and D.every(s, 0.08, dt) then
			D.chunks(s, V(math.random(-90, 90), 400, -120), 2, 4, 6, 14, 10, { "ff7a1f", "ffd84a", "ffffff" })
		end
		if D.at(s, SKIM - 0.05) then
			D.impact(s)
			Audio.play("Boomer", 1.1, 1.1)
			Audio.play("Flames", 1.1, 1.3)
			D.quake(s, 0, 110, 330, 20, "ffc890", nil, 1)
		end
		if t > SKIM and t < 12.2 then
			local mark = math.floor((t - SKIM) / 0.07)
			if s.Mark ~= mark then
				s.Mark = mark
				for side = -1, 1, 2 do
					local wall = V(side * (52 + mark % 3 * 8), 4, spot.Z + 26)
					Fx.burst("Flame", s.At * wall, 8, if mark % 2 == 0 then "ff7a1f" else "ffd84a", Vector3.yAxis)
					Fx.burst("Ember", s.At * wall, 3, "ffcf5a")
				end
			end
			Fx.shake(0.2)
		end
		D.lines(dive * 0.8 + D.span(t, SKIM, SKIM + 0.3) * (1 - D.span(t, 11.8, 12.4)) * 0.6)
	end
	if D.at(s, 12) then
		Audio.play("Bird2", 0.55, 1.4)
	end
	Flair.pillar(1, if t > BURST and t < BURST + 1.2 then s.At * V(0, 0, 0) else nil, Color3.fromRGB(255, 180, 80))
	D.tint(Color3.fromRGB(255, 238, 222), if born then 0.14 else -0.35 + ember * 0.4, 0.13, 0)
end

local function setup(s: any)
	s.Egg = D.ball(s, 13, "7a4a44")
	s.Core = D.ball(s, 14, "ffb84a", Enum.Material.Neon, 0.9)
end

return {
	Name = "Phoenix", Theme = "Ash", Size = 6, Tone = "ffb04a", Mist = "ffb060", Colors = { "ff7a1f", "ffd84a", "ffffff", "ff4a2a" }, Grab = "Flames",
	Long = 13, From = 6.1, Title = TOP + 0.6, Cam = cam, Play = play, Setup = setup, Slow = { { BURST + 0.05, BURST + 0.3, 0.35 }, { TOP + 0.5, TOP + 1.3, 0.55 } },
	Cues = { { 0.05, "Deep", 1, 0.9 }, { 1.6, "Riser", 1, 0.9 }, { 2.3, "IceCrack", 0.7, 0.7 }, { 2.7, "IceCrack", 0.8, 0.9 }, { 3.8, "Gale", 1, 0.9 }, { DIVE, "Sweep", 0.7, 1.1 }, { DIVE + 0.2, "Riser", 1.8, 0.8 } },
	Props = { { Name = "DarkRock", X = -9, Z = -6, Size = 1.2 }, { Name = "DarkRock", X = 9, Z = -8, Size = 1.1, Yaw = 1 }, { Name = "DarkRock", X = 0, Z = -13, Size = 1.4, Yaw = 2 }, { Name = "DarkRock", X = -11, Z = 5, Size = 0.8, Yaw = 2.6 }, { Name = "Nest", X = 0, Z = 0, Size = 1.9 } },
	Scatter = {
		{ Names = { "MythPillar", "DarkRock", "RedRock" }, Count = 26, Near = 300, Far = 620, Size = { 4, 8 }, Seed = 23, Lane = 110 },
		{ Names = { "DarkRock", "RedRock" }, Count = 22, Near = 46, Far = 280, Size = { 0.8, 2.6 }, Seed = 4, Lane = 70 },
	},
} :: D.Film
