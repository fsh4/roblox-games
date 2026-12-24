--!strict
local client = script.Parent.Parent
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Track = require(script.Parent.Track)

local V = Vector3.new
local at = Track.at

local STEPS = { 0.55, 1.35, 2.15 }
local TITLE, REAR, SLAM, WHIP = 4.3, 5.8, 8.3, 10.6
local WALK = Track.new({ { 0, -250 }, { 2.4, -96, 46 }, { 3.2, -84, 0 }, { 13, -84 } })
local TURN = Track.new({ { 0, math.pi }, { SLAM + 0.5, math.pi }, { WHIP - 0.2, math.pi * 2 - 0.5 }, { WHIP + 0.5, math.pi * 2 + 0.35 }, { 13, math.pi * 2 + 0.2 } })
local cam = Track.cam({
	{ 0, V(64, 8, -30), V(-6, 0, -4) }, { 2.3, V(52, 9, -26) }, { 3.3, V(124, 104, 40) }, { TITLE, V(96, 214, 120) }, { REAR - 0.5, V(70, 236, 150) }, { REAR + 0.7, V(120, 110, 250) }, { 7.6, V(70, 26, 264) }, { SLAM, V(56, 24, 250) }, { 9.6, V(-24, 56, 214) }, { WHIP + 0.3, V(0, 58, 166) }, { 12.8, V(6, 64, 104) },
}, {
	{ 0, V(-10, 40, -180) }, { 1.4, V(-4, 24, -120) }, { 2.3, V(0, 20, -70) }, { 3.3, V(0, 130, -40) }, { TITLE, V(0, 222, 14) }, { REAR - 0.5, V(-6, 222, 14) }, { REAR + 0.7, V(0, 170, -60) }, { 7.6, V(0, 190, -60) }, { SLAM, V(0, 100, -60) }, { 9.6, V(0, 96, -60) }, { WHIP + 0.3, V(0, 74, 0) }, { 12.8, V(0, 70, 0) },
}, { { 0, 60 }, { 2.3, 74 }, { 3.3, 80 }, { TITLE, 58 }, { REAR - 0.5, 52 }, { REAR + 0.7, 72 }, { 7.6, 66 }, { SLAM, 78 }, { WHIP, 70 }, { 12.8, 88 } }, { { 0, 0.04 }, { 2.3, -0.05 }, { 3.4, 0.12 }, { TITLE, 0 }, { 7, -0.05 }, { SLAM, 0.05 }, { 9.8, -0.08 }, { 12, 0 } })

local function play(s: any, t: number, dt: number)
	local z = at(WALK, t)
	local moving = 1 - D.span(t, 2.4, 3.1)
	local shape: any = Gait.mix(Gait.stand(t, 1), Gait.walk(t * math.pi / 0.8 + 0.6, 0.8), moving)
	local munch = D.span(t, 3.6, 4) * (1 - D.span(t, REAR - 0.5, REAR))
	Gait.add(shape, "Head", V(-0.1 * munch + math.max(0, math.sin(t * 7)) * 0.14 * munch, 0.12 * munch, 0))
	Gait.add(shape, "Neck", V(0, math.sin(t * 1.1) * 0.08 * munch, 0))
	local rear = D.span(t, REAR, REAR + 1.1) * (1 - D.span(t, SLAM - 0.4, SLAM))
	if rear > 0 then
		local up = Gait.rear(Gait.stand(t, 1), 1, t * 0.35)
		up.Body = V(0.62, 0, 0)
		up.Neck, up.Neck2 = V(-0.2, 0, 0), V(-0.12, 0, 0)
		shape = Gait.mix(shape, up, rear)
	end
	local squash = D.hump((t - SLAM + 0.05) / 0.7)
	Gait.add(shape, "Neck", V(-0.34 * squash, 0, 0))
	Gait.add(shape, "Neck2", V(-0.2 * squash, 0, 0))
	local yaw = at(TURN, t)
	local spin = Track.flow(TURN, t)
	local lash = math.clamp(spin * -0.26, -0.8, 0.8)
	for index, key in { "Tail", "Tail2", "Tail3", "Tail4", "Tail5" } do
		Gait.add(shape, key, V(D.span(t, SLAM + 0.6, WHIP) * 0.05, lash * (0.24 + index * 0.1), 0))
	end
	local dark = t < 2.15
	s.Giant:face(if (t > 4.7 and t < 4.86) or (t > 5.05 and t < 5.2) or squash > 0.5 then "Shut" else "Open")
	s.Giant:ink(if dark then Color3.fromRGB(44, 26, 56):Lerp(Color3.fromRGB(70, 60, 60), D.span(t, 1.7, 2.15)) else nil)
	s.Giant:rim(if rear > 0.5 then Color3.fromRGB(255, 226, 170) else nil)
	D.act(s, 0, rear * 2 - squash * 5, z, yaw, shape, dt, if rear > 0.02 then nil else 1)
	s.Hand = D.hang(s, if math.abs(spin) > 0.5 then V(math.cos(yaw) * -math.sign(spin), 0.1, math.sin(yaw) * math.sign(spin)) + V(0, 0, 0.4) else V(math.sin(t * 2) * 0.5, -1, -0.2), s.Clock)
	D.wake(s, if t > SLAM + 0.7 and t < WHIP + 1.2 then { s.Hand } else nil, { "ffffff" })
	for index, moment in STEPS do
		if D.at(s, moment) then
			local side = if index % 2 == 0 then 1 else -1
			D.quake(s, side * 22, z + 34, 90 + index * 34, 12 + index * 4, "c8b48a", "Stomp", 0.9 + index * 0.1)
			Audio.play("Boomer", 0.6 + index * 0.04, 0.5 + index * 0.14)
			D.chunks(s, V(side * 22, 2, z + 40), 8 + index * 6, 3, 40 + index * 12, 30, 12, { "5d9444", "7a5a3a", "8ac45a" })
			Fx.burst("Leaves", s.At * V(20, 60, -10), 10, "8ac45a")
		end
	end
	local part = D.span(t, REAR - 0.5, REAR + 0.8)
	for index, item in s.Sky do
		local drift = math.sin(t * 0.4 + index) * 8
		item.Part.CFrame = s.At * CFrame.new(item.Spot * V(1 + part, 1, 1 + part) + V(drift, part * -60, 0))
		item.Part.Transparency = 0.12 + 0.88 * D.span(part, 0.3, 1)
	end
	if munch > 0.4 and D.every(s, 0.16, dt) then
		D.chunks(s, D.near(s, s.Giant:spot("Head", V(0, -1, -4))), 2, 3, 10, 14, 8, { "5fb04a", "8ad45a", "3f8a3a" })
		Audio.play("Snap", 0.9 + math.random() * 0.2, 0.35)
	end
	if D.at(s, REAR) then
		Audio.play("Trumpet", 0.55, 1.1)
		Audio.play("Riser", 0.8, 0.9)
	end
	if D.at(s, 6.9) then
		Audio.play("BigRoar", 0.62, 0.9)
		Fx.burst("Shock", s.Giant:spot("Head", V(0, 0, -4)), 3, "ffe8b0")
	end
	if D.at(s, SLAM) then
		D.impact(s)
		D.quake(s, 0, -40, 460, 40, "d8c49a", "Boomer", 1.2)
		Audio.play("Avalanche", 0.7, 1)
		Fx.shake(1)
		D.chunks(s, V(0, 4, -10), 50, 8, 130, 110, 40, { "7a5a3a", "5d9444", "9a7a4a", "8ac45a" })
		s.Boom = t
	end
	if D.at(s, SLAM + 0.16) then
		D.quake(s, 0, -40, 640, 10, "d8c49a")
	end
	for index, tree in s.Trees do
		local hit = SLAM + 0.12 + index * 0.05
		local k = math.max(0, t - hit)
		local jump = if k > 0 then math.abs(math.sin(k * 6)) * 26 * math.exp(-k * 2.6) else 0
		local a = -1.5 + index / #s.Trees * 3
		D.move(tree, s.At * CFrame.new(math.sin(a) * 300, jump - 2, -110 - math.cos(a) * 220) * CFrame.Angles(math.sin(k * 11) * 0.12 * math.exp(-k * 1.8), index, 0))
	end
	if t > SLAM + 0.6 and D.at(s, 9.2) then
		Audio.play("Sweep", 0.6, 1.2)
		Audio.play("Whip", 0.7, 0.8)
	end
	if D.at(s, WHIP - 0.15) then
		D.impact(s)
		Audio.play("Whip", 0.9, 1.4)
		Audio.play("Sweep", 0.85, 1.2)
		Fx.burst("Shock", s.Hand, 3, "ffffff")
	end
	D.lines(rear * 0.2 + D.hump((t - 9.2) / 2.2) * 0.8)
	D.tint(Color3.fromRGB(255, 244, 236), if dark then -0.12 else 0.14, 0.12, 0)
end

local function setup(s: any)
	s.Sky, s.Trees = {}, {}
	for index = 1, 26 do
		local a = index * 2.399
		local far = 120 + index * 15
		local part = D.solid(s, V(70 + index % 4 * 24, 16 + index % 3 * 7, 50 + index % 5 * 12), if index % 2 == 0 then "ffffff" else "ffe6f4", nil, 0.12)
		s.Sky[index] = { Part = part, Spot = V(math.sin(a) * far, 128 + index % 4 * 9, -120 + math.cos(a) * far) }
	end
	for index = 1, 8 do
		s.Trees[index] = D.extra(s, if index % 2 == 0 then "FernTree" else "JungleTree", 0, -900, 0, 3.4 + index % 3 * 0.6)
	end
end

return {
	Name = "Brachiosaurus", Theme = "Fern", Size = 6, Tone = "b8f07a", Mist = "ffd0ea", Colors = { "b8f07a", "ffffff", "ffd84a", "ff9ad0" }, Grab = "Quake",
	Long = 12.4, From = REAR - 0.3, Title = TITLE, Cam = cam, Play = play, Setup = setup, Slow = { { 6.8, 7.8, 0.5 }, { WHIP - 0.15, WHIP + 0.15, 0.45 } },
	Cues = { { 0.05, "Deep", 0.7, 1 }, { 2.8, "Sweep", 0.6, 0.8 }, { TITLE, "Glory", 0.95, 0.8 } },
	Props = {
		{ Name = "Fern", X = 78, Z = -6, Size = 2 }, { Name = "DarkFern", X = 26, Z = 6, Size = 1.2 }, { Name = "Fern", X = 88, Z = 20, Size = 1.6, Yaw = 1 }, { Name = "GiantTree", X = -126, Z = -20, Size = 3 },
		{ Name = "Nest", X = 8, Z = 18, Size = 0.9 }, { Name = "FernTree", X = -200, Z = -160, Size = 5 }, { Name = "JungleTree", X = 200, Z = -190, Size = 4 },
	},
	Scatter = { { Names = { "FernTree", "JungleTree", "FernTree", "DarkRock" }, Count = 34, Near = 380, Far = 620, Size = { 4, 7 }, Seed = 41 }, { Names = { "Fern", "DarkFern", "RedRock" }, Count = 26, Near = 150, Far = 360, Size = { 1.4, 2.6 }, Seed = 13, Lane = 90 } },
} :: D.Film
