--!strict
local client = script.Parent.Parent
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Track = require(script.Parent.Track)

local V = Vector3.new
local at = Track.at

local PATH = Track.new({
	{ 0, V(-40, 250, 660), V(60, -120, -230) }, { 1.3, V(20, 66, 400) }, { 2.5, V(60, 52, 170) }, { 3.7, V(-30, 150, -60) }, { 4.7, V(-90, 210, -210) }, { 5.8, V(-30, 150, -370) }, { 7.4, V(10, 132, -520) }, { 8.2, V(4, 210, -556) }, { 9, V(0, 300, -560), V(0, 14, 0) }, { 9.9, V(0, 306, -560), V(0, 0, 0) }, { 10.9, V(0, 232, -640), V(0, -120, -200) },
})
local SEAT = Track.new({
	{ 0, V(12, 88, 178) }, { 1.1, V(-16, 84, 172) }, { 2.3, V(-176, 50, 74) }, { 3.6, V(-204, 34, -30) }, { 4.8, V(-120, 44, -180) }, { 6, V(12, 62, -212) }, { 7.4, V(4, 86, -156) }, { 8.2, V(-70, -30, -176) }, { 9, V(-20, -76, -190) }, { 9.9, V(20, -66, -186) }, { 10.9, V(5, 44, -100) },
})
local LOOK = Track.new({ { 0, V(0, 62, 60) }, { 1.3, V(0, 60, 40) }, { 2.6, V(0, 58, 20) }, { 3.6, V(0, 60, 0) }, { 4.8, V(0, 84, -20) }, { 6, V(0, 96, -30) }, { 7.4, V(0, 100, -40) }, { 9, V(0, 66, 0) }, { 9.9, V(0, 70, 0) }, { 10.9, V(0, 62, -40) } })
local FOV = Track.new({ { 0, 78 }, { 1.3, 84 }, { 2.6, 70 }, { 4.6, 66 }, { 6, 64 }, { 7.4, 76 }, { 9, 80 }, { 9.9, 70 }, { 10.9, 96 } })
local ROLL = Track.new({ { 0, 0 }, { 1.2, -0.1 }, { 2.4, 0.12 }, { 3.8, -0.06 }, { 5.2, 0.05 }, { 7.4, 0 }, { 8.4, -0.14 }, { 9.9, 0.06 }, { 10.9, 0 } })
local BANK = Track.new({ { 0, -0.5 }, { 1.2, 0.35 }, { 2.4, 0.3 }, { 3.2, -0.2 }, { 5.2, 0.12 }, { 7.6, 0 } })
local SPIN = Track.new({ { 3.05, 0 }, { 4.15, math.pi * 2 } })
local BREATH = Track.new({ { 5.75, 0 }, { 6.25, -0.5 }, { 6.55, 1 }, { 7.4, 1 }, { 7.7, 0 }, { 9.75, 0 }, { 10, -0.4 }, { 10.3, 1 }, { 10.9, 1 } })
local VENTS = { { 0.95, 90, 250 }, { 1.35, -70, 170 }, { 1.75, 150, 90 }, { 2.15, -30, 20 }, { 2.55, 130, -40 } }

local function cam(t: number): (Vector3, Vector3, number, number)
	local spot = at(PATH, t)
	return spot + at(SEAT, t), spot + at(LOOK, t), at(FOV, t), at(ROLL, t)
end

local function play(s: any, t: number, dt: number)
	local spot = at(PATH, t)
	local flow = Track.flow(PATH, t).Unit
	local breath = at(BREATH, t)
	local hover = D.span(t, 5.4, 6.2)
	s.Beatwing = (s.Beatwing or 0) + dt * (5.4 + math.max(flow.Y, 0) * 7 + hover * 2.4) * (if flow.Y < -0.3 then 0.35 else 1)
	local dive = math.clamp(-flow.Y * 1.6, 0, 1) * (1 - hover)
	local shape = Gait.fly(s.Beatwing, 1 - dive * 0.75)
	Gait.add(shape, "WingR", V(0, 0, dive * 0.35))
	Gait.add(shape, "WingL", V(0, 0, -dive * 0.35))
	local wide = D.span(t, 8.5, 9) * (1 - D.span(t, 9.9, 10.2))
	if wide > 0 then
		local open: any = Gait.stand(t, 1)
		open.WingR, open.WingL = V(0, 0, 0.3 + math.sin(t * 5) * 0.12), V(0, 0, -0.3 - math.sin(t * 5) * 0.12)
		open.TipR, open.TipL = V(0, 0, 0.1), V(0, 0, -0.1)
		shape = Gait.mix(shape, open, wide)
		s.Giant:rim(Color3.fromRGB(255, 190, 110))
	else
		s.Giant:rim(nil)
	end
	Gait.add(shape, "Neck", V(-0.35 * breath + 0.1 * hover, 0, 0))
	Gait.add(shape, "Head", V(0.1 * hover - 0.12 * breath, 0, 0))
	shape.Jaw = V(-0.14 - 0.8 * math.max(breath, 0) - 0.5 * D.hump((t - 3) / 1), 0, 0)
	local level = flow:Lerp(V(0, 0.12, -1).Unit, hover).Unit
	local frame = CFrame.lookAlong(s.At * spot, s.At:VectorToWorldSpace(level)) * CFrame.new(0, 50, 0) * CFrame.Angles(0.1 + hover * 0.2, 0, at(BANK, t) + at(SPIN, t)) * CFrame.new(0, -50, 0)
	s.Giant:face("Mad")
	s.Giant:act(frame, shape, dt)
	local hand = D.hang(s, -level * V(1, 0.4, 1) * -1, s.Clock)
	D.wake(s, { hand, s.Giant:spot("TipR", V(10, 0, 4)), s.Giant:spot("TipL", V(-10, 0, 4)) }, { "ffffff", "ff7a1f", "ff7a1f" })
	for index, vent in VENTS do
		if D.at(s, vent[1]) then
			local spout = s.At * V(vent[2], 4, vent[3])
			Fx.burst("Flame", spout, 16, "ff7a1f", Vector3.yAxis)
			Fx.burst("Ember", spout, 14, "ffcf5a")
			D.chunks(s, V(vent[2], 4, vent[3]), 11, 7, 190, 50, 20, { "ff7a1f", "ffb83a", "3a0d10", "fff0a0" })
			Audio.play("Flames", 0.8 + index * 0.06, 0.7)
			Fx.shake(0.28)
		end
	end
	if D.every(s, 0.09, dt) then
		Fx.burst("Ember", hand, 3, "ffb84a")
	end
	if D.at(s, 0.1) then
		Audio.play("DragonRoar", 1.1, 1)
		Audio.play("Gale", 1, 0.8)
	end
	if D.at(s, 3.05) then
		Audio.play("Sweep", 0.7, 1)
		Audio.play("Glory", 1, 0.7)
	end
	if D.at(s, 5.75) then
		Audio.play("Riser", 1.5, 0.8)
	end
	if D.at(s, 6.45) then
		Audio.play("DragonRoar", 0.9, 1.2)
		Audio.play("Flames", 1, 1.3)
		Fx.shake(0.42)
	end
	for index, moment in { 8.2, 8.62, 9, 9.4 } do
		if D.at(s, moment) then
			local x = ({ -210, 190, -90, 120 })[index]
			D.bolt(s, V(x, 620, -330), V(x * 0.7, 0, -330), index * 13, 11)
			D.wash("ffe8c8", 0.4)
			Audio.play("Thunder", 0.85 + index * 0.05, 0.8)
			s.Strike = t
			for _, vent in VENTS do
				Fx.burst("Flame", s.At * V(vent[2] * 1.4, 4, vent[3] - 560), 10, "ff7a1f", Vector3.yAxis)
			end
		end
	end
	if s.Strike and t - s.Strike > 0.17 then
		s.Strike = nil
		D.dark()
	end
	if D.at(s, 9) then
		D.impact(s)
		Audio.play("Boomer", 0.9, 1.1)
		Fx.burst("Shock", s.At * (spot + V(0, 60, 0)), 4, "ffb84a")
		D.chunks(s, spot + V(0, 60, 0), 34, 6, 60, 130, 40, { "ff7a1f", "ffb83a", "fff0a0" })
	end
	if D.at(s, 10.15) then
		Audio.play("DragonRoar", 0.8, 1.3)
		Audio.play("Flames", 0.85, 1.4)
	end
	D.lines(D.hump((t - 1) / 2.4) * 0.5 + D.hump((t - 7.4) / 1.4) * 0.6 + D.span(t, 10, 10.5) * 0.8)
	if breath > 0.5 then
		Fx.shake(0.24)
		s.Heat = (s.Heat or 0) - dt
		if s.Heat <= 0 then
			s.Heat = 0.045
			local mouth = s.Giant:spot("Jaw", V(0, 0.6, -5))
			local eye = s.At * (cam(t))
			Fx.burst("Flame", mouth, 5, if math.random() < 0.4 then "ffd84a" else "ff6a1f", (eye + V(0, -10, 0) - mouth).Unit)
			Fx.burst("Ember", mouth, 3, "ffcf5a")
		end
	end
	D.tint(Color3.fromRGB(255, 232, 210), 0.14, 0.13, math.max(breath, 0) * 0.03)
end

return {
	Name = "Dragon", Theme = "Storm", Size = 5, Tone = "ffb24a", Mist = "ff8a2e", Colors = { "ff7a1f", "ffd84a", "ffffff", "ff4a2a" }, Grab = "Quake",
	Long = 10.9, From = 5.4, Title = 5, Cam = cam, Play = play, Slow = { { 3.4, 3.9, 0.5 }, { 9.05, 9.6, 0.5 } }, Cues = { { 7.5, "Gale", 0.8, 1 }, { 7.7, "Riser", 1.2, 0.8 } },
	Scatter = {
		{ Names = { "DarkRock", "RedRock" }, Count = 26, Near = 330, Far = 720, Size = { 5, 11 }, Seed = 7 },
		{ Names = { "DarkRock", "RedRock" }, Count = 22, Near = 60, Far = 300, Size = { 2, 5 }, Seed = 3 },
	},
} :: D.Film
