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

local ROOF, FACE, TALL = 292, 6, 4
local PATH = Track.new({
	{ 0, V(0, 0, 300), V(0, 0, -120) }, { 1.9, V(0, 0, 70), V(0, 0, -110) }, { 2.45, V(0, 46, FACE + 16), V(0, 60, -20) }, { 2.7, V(0, 50, FACE + 12), V(0, 10, 0) },
	{ 6.1, V(0, 214, FACE + 12), V(0, 60, 0) }, { 6.9, V(0, ROOF + 10, FACE - 8), V(0, 30, -40) }, { 7.5, V(0, ROOF, -58), V(0, 0, 0) }, { 10.7, V(0, ROOF, -58), V(0, 0, 0) },
	{ 11.5, V(0, ROOF + 60, 60), V(0, -20, 160) }, { 12.8, V(0, 60, 250), V(0, -260, 130) },
})
local TURN = Track.new({ { 0, 0 }, { 7.1, 0 }, { 8, math.pi }, { 12.8, math.pi } })
local CLIMB = Track.new({ { 2.4, 0 }, { 2.75, 1 }, { 6.3, 1 }, { 6.9, 0.3 }, { 7.4, 0 } })
local cam = Track.cam({
	{ 0, V(38, 9, 70), V(0, 0, -30) }, { 1.6, V(56, 12, 8) }, { 2.6, V(86, 22, 132) }, { 4.3, V(112, 196, 158) }, { 5.8, V(-70, 318, 128) }, { 7.2, V(-110, 392, 70) },
	{ 8.6, V(-34, 352, 128) }, { 10.4, V(74, 350, 116) }, { 11.3, V(120, 330, 190) }, { 12.8, V(40, 40, 380) },
}, {
	{ 0, V(0, 74, 220) }, { 1.6, V(0, 62, 60) }, { 2.6, V(0, 90, 10) }, { 4.3, V(0, 170, 0) }, { 5.8, V(0, 236, 10) }, { 7.2, V(0, 330, -40) }, { 8.6, V(0, 352, -58) }, { 10.4, V(0, 360, -58) }, { 11.3, V(0, 370, 30) }, { 12.8, V(0, 110, 250) },
}, { { 0, 76 }, { 1.7, 86 }, { 4.3, 72 }, { 5.8, 84 }, { 8.6, 66 }, { 10.4, 60 }, { 11.6, 72 }, { 12.8, 88 } }, { { 0, -0.1 }, { 1.8, 0.06 }, { 4.3, -0.08 }, { 5.8, 0.12 }, { 8, 0 }, { 11.2, -0.06 }, { 12.8, 0.1 } })

local function climb(p: number): any
	local shape: any = { Body = V(0.05, math.sin(p) * 0.1, math.sin(p) * 0.09), Head = V(0.5, math.sin(p * 0.5) * 0.2, 0) }
	for index, side in { "R", "L" } do
		local q = p + (index - 1) * math.pi
		local sign = if side == "R" then 1 else -1
		shape["Wing" .. side] = V(2.35 + math.sin(q) * 0.62, 0, sign * 0.22)
		shape["Tip" .. side] = V(0.25 + math.cos(q) * 0.35, 0, 0)
		shape["LegB" .. side] = V(0.75 - math.sin(q) * 0.6, 0, sign * 0.3)
		shape["ShinB" .. side] = V(-0.9 + math.sin(q) * 0.45, 0, 0)
	end
	shape.Tail = V(-0.5, math.sin(p * 0.6) * 0.4, 0)
	shape.Tail2 = V(-0.45, math.sin(p * 0.6 - 0.8) * 0.5, 0)
	shape.Tail3 = V(-0.3, math.sin(p * 0.6 - 1.6) * 0.6, 0)
	return shape
end

local function drum(t: number, k: number): any
	local shape = Gait.stand(t, 1)
	for index, side in { "R", "L" } do
		local hit = math.max(0, math.sin(t * 17 + (index - 1) * math.pi))
		local sign = if side == "R" then 1 else -1
		shape["Wing" .. side] = V((0.55 + hit * 0.75) * k, sign * 0.35 * k, sign * (0.95 - hit * 0.5) * k)
		shape["Tip" .. side] = V((1.15 + hit * 0.45) * k, 0, -sign * 0.55 * k)
	end
	shape.Body = V(0.16 * k, math.sin(t * 8.5) * 0.08 * k, 0)
	return shape
end

local function play(s: any, t: number, dt: number)
	local spot = at(PATH, t)
	local flow = Track.flow(PATH, t)
	local hold = at(CLIMB, t)
	s.Pace2 = (s.Pace2 or 0) + dt * (if t < 2.4 then 9 else math.max(flow.Y, 0) * 0.075 + 1)
	local shape
	if t < 7.3 then
		shape = Gait.mix(Gait.biped(s.Pace2, 1), climb(s.Pace2), hold)
		local jump = D.hump((t - 1.9) / 0.75)
		Gait.add(shape, "WingR", V(1.6 * jump, 0, 0))
		Gait.add(shape, "WingL", V(1.6 * jump, 0, 0))
	elseif t < 10.8 then
		local beat = D.span(t, 7.9, 8.3) * (1 - D.span(t, 10.3, 10.7))
		shape = drum(t, beat)
		Gait.roar(shape, D.span(t, 8.9, 9.2) * (1 - D.span(t, 10.1, 10.5)), t)
	else
		shape = Gait.leap(Gait.stand(t, 1), math.clamp((t - 10.8) / 1.9, 0, 1))
		for _, side in { "R", "L" } do
			local sign = if side == "R" then 1 else -1
			shape["Wing" .. side] = V(2.4, 0, sign * 0.6)
			shape["LegB" .. side] = V(0.7 + math.sin(t * 7) * sign * 0.3, 0, sign * 0.25)
			shape["ShinB" .. side] = V(-1, 0, 0)
		end
		Gait.roar(shape, D.span(t, 11.4, 11.8), t)
	end
	s.Giant:face(if t > 7.6 then "Mad" else "Open")
	D.act(s, spot.X, spot.Y, spot.Z, at(TURN, t), shape, dt)
	local hand = D.hang(s, if t < 2 then V(0, 0.2, 1) elseif t < 7 then V(math.sin(t * 3) * 0.4, -1, 0.35) elseif t < 10.8 then V(math.sin(t * 2.4) * 0.5, -0.5, -1) else V(0, 1, -0.5), s.Clock)
	D.wake(s, if t < 2.4 or t > 10.8 then { hand } else nil, { "ffe08a" })
	if t < 2 then
		D.step(s, s.Pace2, math.pi, "cbb8c4", "Stomp", 1.1, 0.42)
	elseif hold > 0.9 then
		local grab = math.floor(s.Pace2 / math.pi + 0.5)
		if s.Grabs ~= grab then
			s.Grabs = grab
			local side = if grab % 2 == 0 then 1 else -1
			local palm = V(side * 24, spot.Y + 96, FACE - 12)
			D.chunks(s, palm, 5, 4, 26, 16, 6, { "8fd4f0", "d8f4ff", "4c8ab8" }, V(0, 0, 40))
			Fx.burst("Dust", s.At * palm, 6, "dcecf8")
			Audio.play(if grab % 2 == 0 then "IceCrack" else "Snap", 0.8 + (grab % 3) * 0.1, 0.55)
			Fx.shake(0.22)
		end
	end
	if D.at(s, 2.5) then
		D.impact(s)
		D.chunks(s, V(0, 110, FACE - 8), 34, 7, 60, 60, 30, { "8fd4f0", "ffffff", "4c8ab8", "f4c24a" }, V(0, 0, 70))
		Audio.play("Boomer", 1.05, 0.9)
		Audio.play("IceBreak", 0.8, 1)
	end
	if D.at(s, 7.45) then
		D.impact(s)
		Fx.burst("Ring", s.At * V(0, ROOF + 4, -58), 2, "ffffff")
		Fx.burst("Smoke", s.At * V(0, ROOF + 6, -40), 18, "d8ccd8")
		Audio.play("Boomer", 0.9, 1)
	end
	if t > 8.2 and t < 10.4 then
		local beat = math.floor(t * 17 / math.pi)
		if s.Drum ~= beat then
			s.Drum = beat
			Audio.play("Stomp", 1.5 + beat % 2 * 0.15, 0.5)
			Fx.shake(0.16)
			Fx.burst("Dust", s.Giant:spot("Body", V(if beat % 2 == 0 then 2 else -2, 7, -5.4)), 5, "f0e0d0")
		end
	end
	if D.at(s, 9) then
		D.impact(s)
		Audio.play("BigRoar", 0.92, 1.15)
		Fx.burst("Shock", s.At * V(0, ROOF + 76, -84), 3, "ffe08a")
		D.chunks(s, V(0, ROOF + 104, -58), 30, 4, 80, 60, 20, { "ffd84a", "fff0a0", "ffb02e" })
	end
	if t > 9 and t < 10.3 and D.every(s, 0.11, dt) then
		Fx.burst("Ring", s.Giant:spot("Head", V(0, 2, -7)), 1, "fff0c0")
		Fx.shake(0.2)
	end
	for index, balloon in s.Balloons do
		local angle = t * 0.22 + index * 2.1
		D.move(balloon, s.At * CFrame.new(math.cos(angle) * (210 + index * 26), 250 + index * 46 + math.sin(t + index) * 8, -58 + math.sin(angle) * (210 + index * 26)) * CFrame.Angles(0, -angle, math.sin(t * 1.4 + index) * 0.08))
	end
	for index, beam in s.Beams do
		local side = if index % 2 == 0 then 1 else -1
		local on = D.span(t, 6.6, 7.4)
		local base = V(side * (150 + index * 16), 0, 40 + index * 12)
		local goal = V(math.sin(t * 1.7 + index * 1.9) * 40, ROOF + 60, -58)
		beam.CFrame = if on > 0 then s.At * CFrame.lookAt(base, goal) * CFrame.new(0, 0, -290) * CFrame.Angles(0, math.pi / 2, 0) else CFrame.new(0, -4000, 0)
		beam.Transparency = 1 - 0.2 * on
	end
	D.lines(if t > 11.3 then D.span(t, 11.3, 11.7) * 0.9 else 0)
	D.tint(Color3.fromRGB(255, 236, 220), 0.12, 0.12, 0)
end

local function setup(s: any)
	s.Balloons = {}
	for index = 1, 3 do
		s.Balloons[index] = D.extra(s, "Balloon", 0, -900, 0, 1.6)
	end
	s.Beams = {}
	for index = 1, 4 do
		local beam = D.part(Enum.PartType.Cylinder, Enum.Material.Neon, "fff2c0")
		beam.Size = V(620, 17, 17)
		table.insert(s.Extra, beam)
		s.Beams[index] = beam
	end
	s.Hold = Pose.brace(0)
end

local PROPS: { D.Prop } = { { Name = "GlassTower", X = 0, Z = FACE - 48, Size = TALL } }
for side = -1, 1, 2 do
	for index = 0, 5 do
		local names = { "TowerB", "GlassTower", "TowerC", "TowerA", "TowerC", "GlassTower" }
		table.insert(PROPS, { Name = names[(index + (if side > 0 then 2 else 0)) % 6 + 1], X = side * (184 + index % 2 * 30), Z = 250 - index * 116, Size = 2.5 + index % 3 * 0.45, Yaw = -side * math.pi / 2 })
	end
	for index = 0, 4 do
		if side > 0 and index < 3 then
			continue
		end
		table.insert(PROPS, { Name = "StreetLamp", X = side * 70, Z = 260 - index * 64, Size = 2.6, Yaw = side * math.pi / 2 })
	end
	table.insert(PROPS, { Name = if side > 0 then "CarTaxi" else "Bus", X = side * 58, Z = 32 + side * 20, Size = 1.7, Yaw = side * 0.3 })
	table.insert(PROPS, { Name = if side > 0 then "CarRed" else "CarBlue", X = side * 62, Z = 190 + side * 24, Size = 1.7, Yaw = side * 0.2 })
end

return {
	Name = "GarbageKing", Theme = "Dusk", Size = TALL, Tone = "ffd84a", Mist = "ff9a5a", Colors = { "ffd84a", "ffffff", "ff9a3a", "8fd4f0" }, Grab = "Quake",
	Long = 12.8, From = 7.3, Title = 9.1, Cam = cam, Play = play, Setup = setup, Props = PROPS, Slow = { { 2.0, 2.4, 0.5 }, { 11, 11.6, 0.4 } },
	Cues = { { 0.1, "Deep", 1, 1 }, { 1.9, "Sweep", 0.8, 1 }, { 3, "Riser", 0.8, 0.5 }, { 6.6, "Growl", 1, 0.9 }, { 10.9, "Gale", 1, 1 }, { 11.5, "BigRoar", 1.05, 0.9 } },
	Scatter = { { Names = { "TowerA", "TowerB", "TowerC", "GlassTower" }, Count = 26, Near = 420, Far = 640, Size = { 2.4, 4 }, Seed = 5 } },
} :: D.Film
