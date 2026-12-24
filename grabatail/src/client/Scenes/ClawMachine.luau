--!strict
local client = script.Parent.Parent
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Pose = require(client.Pose)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Track = require(script.Parent.Track)

local V = Vector3.new
local at = Track.at

local SIZE, HOOK = 5, 9
local DROP = Track.new({ { 0, 190 }, { 0.5, 190 }, { 1.5, 22 }, { 1.85, 20 }, { 3.1, 128 }, { 3.9, 134 }, { 5, 240 } })
local SQUEEZE = Track.new({ { 0, 0.75 }, { 1.45, 0.85 }, { 1.7, -0.12 }, { 3.55, -0.1 }, { 3.7, 0.8 }, { 5, 0.8 } })
local FALL = Track.new({ { 1.7, 6 }, { 1.85, 6 }, { 3.1, 112 }, { 3.6, 118 }, { 4.35, 64, -170 } })
local RUN = Track.new({
	{ 3, V(-300, 0, -160) }, { 4.3, V(-52, 0, -34), V(150, 0, 60) }, { 5.3, V(70, 0, 20), V(90, 0, 60) }, { 6.4, V(96, 0, 160), V(-60, 0, 90) }, { 7.6, V(0, 0, 196), V(-60, 0, -30) }, { 8.6, V(0, 0, 150) }, { 12.6, V(0, 0, 150) },
})
local SPIN = Track.new({ { 8.1, 0 }, { 10.3, math.pi * 6 }, { 12.6, math.pi * 6 } })
local cam = Track.cam({
	{ 0, V(20, 7, 30), V(-3, 0, 1) }, { 1.4, V(12, 8, 34) }, { 3, V(-30, 96, 60) }, { 3.7, V(-34, 116, 52) }, { 4.5, V(30, 52, 104) }, { 5.6, V(-40, 40, 176) }, { 6.8, V(20, 18, 330) }, { 8, V(0, 26, 342) }, { 9.2, V(120, 118, 330) }, { 10.3, V(30, 62, 318) }, { 11.4, V(0, 72, 306) }, { 12.6, V(0, 78, 262) },
}, {
	{ 0, V(0, 12, 0) }, { 1.4, V(0, 14, 0) }, { 3, V(0, 104, 0) }, { 3.7, V(0, 118, 0) }, { 4.5, V(-16, 54, 0) }, { 5.6, V(40, 56, 30) }, { 6.8, V(50, 60, 170) }, { 8, V(0, 62, 180) }, { 9.2, V(0, 58, 150) }, { 10.3, V(0, 64, 150) }, { 12.6, V(0, 92, 150) },
}, { { 0, 72 }, { 1.4, 66 }, { 3.6, 60 }, { 4.5, 84 }, { 6.8, 84 }, { 8.2, 74 }, { 10.4, 66 }, { 12, 70 }, { 12.6, 96 } }, { { 0, 0 }, { 3.6, 0.07 }, { 4.6, -0.12 }, { 6.6, 0.08 }, { 8.2, 0 }, { 9.2, 0.14 }, { 10.4, 0 } })

local function play(s: any, t: number, dt: number)
	local hook = s.Hook
	local high = at(DROP, t)
	local open = at(SQUEEZE, t)
	local sway = math.sin(t * 5) * 0.12 * D.span(t, 1.8, 2.4)
	if t < 5 then
		hook:act(s.At * CFrame.new(math.sin(t * 5) * 3, high + 40, 0) * CFrame.Angles(0, 0.5 + t * 0.2, sway), { Grab = V(0, 0, 0), GrabR = V(0, 0, open), GrabL = V(0, 0, -open) }, dt)
		s.Rope.CFrame = s.At * CFrame.new(math.sin(t * 5) * 3, high + 40 + 260, 0) * CFrame.Angles(0, 0, math.pi / 2)
	else
		hook:hide()
		s.Rope.CFrame = CFrame.new(0, -4000, 0)
	end
	if t < 4.35 then
		local y = if t < 1.7 then 6 else at(FALL, t)
		local drop = D.span(t, 3.6, 3.75)
		if t < 1.7 then
			D.stand(s, 0, 7, 0, math.pi * 0.86, 0, if t < 0.6 then Pose.eager(s.Clock) else Pose.brace(s.Clock))
		else
			D.rider(s, s.At * CFrame.new(math.sin(t * 5) * 3, y + 4, 0) * CFrame.Angles(0, math.pi * 0.86, sway) * CFrame.Angles(drop * 1.4, 0, 0), Pose.flail(s.Clock), true)
		end
	end
	local spot = at(RUN, t)
	local flow = Track.flow(RUN, t)
	local fast = flow.Magnitude
	s.Hop = (s.Hop or 0) + dt * (3 + fast * 0.05)
	local shape: any = Gait.biped(s.Hop, math.clamp(fast / 60, 0.1, 1))
	local whirl = D.span(t, 8.1, 8.6) * (1 - D.span(t, 9.9, 10.5))
	local hug = D.span(t, 10.6, 11.1)
	local pump = math.sin(t * 9) * 0.25 * (1 - whirl)
	shape.WingR = V(0.3 + pump - hug * 0.2, -1.35 * whirl - 0.8 * D.hump((t - 10.6) / 1.4), 0.2 * whirl)
	shape.WingL = V(0.3 - pump - hug * 0.2, 1.35 * whirl + 0.8 * D.hump((t - 10.6) / 1.4), -0.2 * whirl)
	shape.Grab = V(0, 0, math.sin(t * 6) * 0.2)
	shape.GrabR, shape.GrabL = V(0, 0, 0.35 + math.sin(t * 12) * 0.3), V(0, 0, -0.35 - math.sin(t * 12) * 0.3)
	Gait.roar(shape, D.span(t, 6.5, 6.8) * (1 - D.span(t, 7.6, 8)), t)
	local yaw = if t < 8 then math.atan2(-flow.X, -flow.Z) else math.pi
	s.Yaw = if s.Yaw then s.Yaw + (((yaw - s.Yaw + math.pi) % (math.pi * 2)) - math.pi) * (1 - math.exp(-9 * dt)) else yaw
	s.Giant:face(if t > 6.4 and t < 8 or t > 11.4 then "Mad" elseif whirl > 0.3 then "Shut" else "Open")
	if t > 2.9 then
		D.act(s, spot.X, spot.Y + math.abs(math.sin(s.Hop)) * 7 * math.clamp(fast / 60, 0, 1), spot.Z, s.Yaw + at(SPIN, t), shape, dt)
		if t < 8.2 then
			D.step(s, s.Hop, math.pi, "ffd8ea", "Stomp", 1, 0.32)
		end
	end
	if t >= 4.35 then
		local spin = at(SPIN, t) + s.Yaw
		s.Hand = D.hang(s, if whirl > 0.2 then V(math.sin(spin), 0.1, math.cos(spin)) elseif fast > 20 then -flow.Unit + V(0, 0.2, 0) else V(math.sin(t * 2) * 0.5, -1, -0.3), s.Clock)
		D.wake(s, { s.Hand }, { if whirl > 0.2 then "ffd84a" else "ffffff" })
	end
	if D.at(s, 1.68) then
		Audio.play("Snap", 1, 0.9)
		Fx.burst("Star", s.At * V(0, 14, 0), 14, "ffe27a")
		Fx.shake(0.3)
	end
	if D.at(s, 4.33) then
		D.impact(s)
		Audio.play("Boomer", 1.1, 0.9)
		Audio.play("Arcade1", 1, 1.2)
		D.chunks(s, V(0, 60, 0), 30, 6, 70, 60, 14, { "ffd84a", "ff6ab0", "6ae0ff", "ffffff" })
		Fx.burst("Star", s.At * V(0, 64, 0), 24, "ffe27a")
	end
	for index, lamp in s.Lamps do
		local a = index / #s.Lamps * math.pi * 2
		if t > 2.9 then
			lamp.CFrame = s.Giant.At.Body * CFrame.new(math.sin(a) * 6.2 * SIZE, 18.4 * SIZE, math.cos(a) * 5.4 * SIZE)
			lamp.Color = if (index + math.floor(t * 10)) % 3 == 0 then Color3.fromRGB(255, 240, 150) elseif index % 2 == 0 then Color3.fromRGB(255, 90, 170) else Color3.fromRGB(90, 220, 255)
		end
	end
	if whirl > 0.05 or t > 8 then
		for index, toy in s.Toys do
			local a = t * 4.4 + index / #s.Toys * math.pi * 2
			local far = 60 + 66 * whirl
			D.move(toy, s.At * CFrame.new(math.cos(a) * far, 26 + index * 9 + math.sin(t * 4 + index) * 12 - (1 - whirl) * (if t > 9 then 300 else 60), 150 + math.sin(a) * far) * CFrame.Angles(t * 3 + index, t * 2, 0))
		end
		if whirl > 0.4 and D.every(s, 0.09, dt) then
			D.chunks(s, V(0, 118, 150), 5, 5, 90, 90, 10, { "ffd84a", "fff0a0", "ffb02e" })
			Fx.burst("Star", s.At * V(math.random(-60, 60), 40 + math.random(0, 80), 150 + math.random(-60, 60)), 3, "fff0a0")
		end
	end
	if D.at(s, 10.45) then
		D.impact(s)
		Audio.play("Glory", 1.1, 0.8)
		Fx.burst("Blast", s.At * V(0, 130, 150), 2, "ffe27a")
		D.chunks(s, V(0, 126, 150), 40, 6, 120, 70, 12, { "ffd84a", "fff0a0", "ff6ab0", "6ae0ff" })
	end
	local reach = D.span(t, 11.3, 12.5)
	if reach > 0 then
		local eye, aim = cam(t)
		local from = V(0, 118, 150)
		local to = eye + (aim - eye).Unit * 14
		local spotted = from:Lerp(to, reach * reach)
		local bite = 0.95 - 1.1 * D.span(t, 12.25, 12.55)
		s.Fist:act(D.look(s, spotted, eye) * CFrame.Angles(math.pi / 2, 0, 0), { GrabR = V(0, 0, bite), GrabL = V(0, 0, -bite) }, dt)
		local back = (from - spotted)
		if back.Magnitude > 2 then
			s.Cord.Size = V(back.Magnitude, 5, 5)
			s.Cord.CFrame = D.look(s, (from + spotted) / 2, spotted) * CFrame.Angles(0, math.pi / 2, 0)
		end
	end
	D.lines(D.hump((t - 6) / 1.8) * 0.6 + reach * 0.8)
	D.wash(if t > 12.2 then "1c0a20" else "ffb8d8", D.span(t, 12.3, 12.55))
	D.tint(Color3.fromRGB(255, 244, 250), 0.16, 0.1, 0)
end

local function setup(s: any)
	s.Hook = D.giant(s, "ClawMachine", HOOK, "Grab")
	s.Fist = D.giant(s, "ClawMachine", 5, "Grab")
	local function rod(wide: number): Part
		local part = D.part(Enum.PartType.Cylinder, Enum.Material.Metal, "c8d0dc")
		part.Size = V(520, wide, wide)
		table.insert(s.Extra, part)
		return part
	end
	s.Rope, s.Cord = rod(5), rod(5)
	s.Lamps = {}
	for index = 1, 12 do
		s.Lamps[index] = D.ball(s, 6, "ffe27a", Enum.Material.Neon)
	end
	s.Toys = {}
	for index, name in { "ToyDuck", "Dice", "StackRings", "ToyBlock", "ToyDuck", "Dice" } do
		s.Toys[index] = D.extra(s, name, 0, -900, 0, 1.2)
	end
end

return {
	Name = "ClawMachine", Theme = "Arcade", Size = SIZE, Tone = "ff6ab0", Mist = "ff9acb", Colors = { "ff6ab0", "ffd84a", "ffffff", "6ae0ff" }, Grab = "Arcade2",
	Long = 12.6, From = 6.2, Title = 10.5, Cam = cam, Play = play, Setup = setup, Slow = { { 3.55, 3.8, 0.45 }, { 9, 9.7, 0.45 } },
	Cues = { { 0.1, "Winder", 0.8, 1.4 }, { 0.8, "Winder", 0.9, 1.4 }, { 1.9, "Winder", 1.1, 1.4 }, { 2.7, "Winder", 1.2, 1.4 }, { 3.6, "Sweep", 1.2, 0.8 }, { 6.6, "Growl", 1.4, 0.7 }, { 8.1, "Riser", 1, 0.8 }, { 9, "Arcade2", 1, 1.4 }, { 9.8, "Arcade1", 1.2, 1.4 }, { 11.3, "Winder", 1.4, 1.5 }, { 12.3, "Snap", 0.8, 1.2, 0.4 } },
	Props = {
		{ Name = "Marbles", X = 4, Z = -2, Size = 1.4 }, { Name = "ToyDuck", X = -22, Z = -10, Size = 0.7, Yaw = 0.7 }, { Name = "Dice", X = 22, Z = -14, Size = 0.9, Yaw = 0.4 }, { Name = "StackRings", X = -6, Z = -30, Size = 0.9 }, { Name = "ToyBlock", X = -20, Z = 12, Size = 0.8, Yaw = 0.3 }, { Name = "ToyBlock", X = 26, Z = 8, Size = 0.7, Yaw = 1 },
		{ Name = "ToyCastle", X = 0, Z = -190, Size = 3.2 }, { Name = "ToyBlocks", X = -190, Z = -90, Size = 3 }, { Name = "StackRings", X = 190, Z = -80, Size = 3.4 }, { Name = "ToyDuck", X = 170, Z = 160, Size = 2.4, Yaw = -0.8 }, { Name = "Domino", X = -160, Z = 140, Size = 2.4, Yaw = 0.8 },
	},
	Scatter = { { Names = { "Pencil", "CrayonRed", "CrayonGreen", "ToyBlocks", "Dice", "StackRings", "ToyDuck" }, Count = 26, Near = 330, Far = 600, Size = { 3, 6 }, Seed = 21 } },
} :: D.Film
