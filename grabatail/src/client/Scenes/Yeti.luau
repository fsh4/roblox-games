--!strict
local client = script.Parent.Parent
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Mover = require(client.Mover)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Track = require(script.Parent.Track)

local V = Vector3.new
local at = Track.at

local TILT = 0.4
local FOOT = 60
local JUMP, LAND, STOP, ROAR, HURL = 4.7, 7, 8.1, 9.3, 11.2
local function slope(z: number): number
	return math.max(0, (FOOT - z) * math.tan(TILT) - 18)
end
local PATH = Track.new({
	{ 0, V(0, 0, -520) }, { 1.5, V(0, 0, -500), V(0, 0, 60) }, { 2.4, V(34, 0, -390), V(40, 0, 170) }, { 3.3, V(-38, 0, -230), V(-40, 0, 190) }, { 4.1, V(10, 0, -80), V(40, 0, 200) }, { JUMP, V(20, 0, 40), V(0, 0, 210) }, { LAND, V(0, 0, 330), V(0, 0, 150) }, { STOP, V(0, 0, 400), V(0, 0, 0) }, { 13, V(0, 0, 400) },
})
local FLIP = Track.new({ { JUMP + 0.1, 0 }, { LAND - 0.35, math.pi * 2 }, { 13, math.pi * 2 } })
local TURN = Track.new({ { 0, math.pi }, { STOP - 0.6, math.pi }, { STOP + 0.1, 0.3 }, { STOP + 0.5, 0 }, { ROAR + 1, 0 }, { ROAR + 1.7, math.pi }, { 13, math.pi } })

local function hop(t: number): number
	return D.hump((t - JUMP) / (LAND - JUMP)) * 118
end

local function place(t: number): Vector3
	local spot = at(PATH, t)
	return spot + V(0, slope(spot.Z) + hop(t), 0)
end

local ride = Track.cam({
	{ 0, V(20, 16, 120), V(0, 0, -8) }, { 1.5, V(-10, 24, 124) }, { 2.4, V(-110, 44, 130) }, { 3.4, V(-150, 60, 40) }, { 4.3, V(-80, 30, 140) }, { JUMP, V(-46, -6, 128) }, { 5.9, V(120, -8, 90) }, { LAND, V(86, 14, 120) }, { STOP, V(-110, 34, 96) }, { ROAR - 0.3, V(-124, 46, 84) }, { ROAR + 0.6, V(-60, 34, 170) }, { HURL, V(6, 50, 186) }, { 12.6, V(0, 62, 170) },
}, {
	{ 0, V(0, 44, 0) }, { 1.5, V(0, 54, 0) }, { 3.4, V(0, 48, 0) }, { JUMP, V(0, 60, 0) }, { 5.9, V(0, 66, 0) }, { LAND, V(0, 50, 0) }, { STOP, V(20, 56, -60) }, { ROAR - 0.3, V(30, 62, -70) }, { ROAR + 0.6, V(0, 66, -40) }, { HURL, V(0, 76, 0) }, { 12.6, V(0, 74, 0) },
}, { { 0, 52 }, { 1.5, 64 }, { 2.6, 86 }, { 4.3, 88 }, { 5.9, 70 }, { LAND, 84 }, { STOP, 72 }, { HURL, 64 }, { 12.6, 84 } }, { { 0, 0 }, { 2.4, 0.14 }, { 3.4, -0.12 }, { JUMP, 0.05 }, { 5.9, -0.18 }, { LAND, 0.08 }, { STOP, 0 } }, function(t: number): Vector3
	return place(t) - V(0, hop(t) * 0.35, 0)
end)

local function cam(t: number): (Vector3, Vector3, number, number)
	local eye, aim, fov, roll = ride(t)
	return V(eye.X, math.max(eye.Y, slope(eye.Z) + 10), eye.Z), aim, fov, roll
end

local function snow(s: any, spot: Vector3, count: number, up: number)
	D.chunks(s, spot, count, 5, up, 44, 14, { "ffffff", "dcecfb", "b4d0ec" })
	Fx.burst("Dust", s.At * spot, count, "ffffff")
end

local function play(s: any, t: number, dt: number)
	local spot = place(t)
	local flow = Track.flow(PATH, t)
	local fast = flow.Magnitude
	local air = t > JUMP and t < LAND
	local tilt = if spot.Z < FOOT - 20 and not air then TILT else 0
	s.Tilt = (s.Tilt or tilt) + (tilt - (s.Tilt or tilt)) * (1 - math.exp(-8 * dt))
	local carve = math.clamp(flow.X / 130, -1, 1)
	local shape: any = Gait.stand(t, 1)
	local ride1 = D.span(t, 1.1, 1.6) * (1 - D.span(t, STOP - 0.5, STOP))
	local roar = D.hump((t - ROAR + 0.1) / 1.1)
	local lift = D.span(t, ROAR + 1.4, HURL - 0.2) * (1 - D.span(t, HURL + 0.1, HURL + 0.3))
	local fling = D.hump((t - HURL) / 0.9)
	shape.Body = V(-0.28 * ride1 + roar * 0.14 + lift * 0.12 - fling * 0.4, ride1 * 0.5, 0)
	shape.Head = V(0.2 * ride1, -0.45 * ride1, 0)
	for _, side in { "R", "L" } do
		local sign = if side == "R" then 1 else -1
		shape["Wing" .. side] = V(0.2 * ride1 + math.sin(t * 5 + sign) * 0.16 * ride1 + roar * 0.5 + lift * 2.75 + fling * 1.4, 0, sign * (1.15 * ride1 + roar * 1.1 + lift * 0.12))
		shape["Tip" .. side] = V(0.25 * ride1 + roar * 0.3 + lift * 0.2, 0, 0)
		shape["LegB" .. side] = V((0.5 * sign - 0.05) * ride1, 0, sign * 0.3 * ride1)
		shape["ShinB" .. side] = V(-0.5 * ride1, 0, 0)
	end
	if air then
		shape.WingR = V(-0.5, 0, 0.7)
		shape.TipR = V(0.6, 0, 0)
	end
	Gait.roar(shape, roar + D.hump((t - 0.5) / 1) * 0.6, t)
	local ink = t < 1.35
	s.Giant:face(if t > 5.2 and t < 6.4 then "Shut" else "Mad")
	s.Giant:rim(Color3.fromRGB(58, 112, 186))
	s.Giant:ink(if ink then Color3.fromRGB(150, 178, 210) else nil, Color3.fromRGB(70, 220, 255))
	local flip = at(FLIP, t)
	local frame = s.At * CFrame.new(spot) * CFrame.Angles(s.Tilt * 1, 0, 0) * CFrame.Angles(0, at(TURN, t) + ride1 * 0.5, 0)
	frame = frame * CFrame.new(0, 52, 0) * CFrame.Angles(flip, 0, -carve * 0.3 * ride1) * CFrame.new(0, -52, 0)
	s.Giant:act(frame * CFrame.new(0, 5 * ride1, 0), shape, dt)
	if t < STOP + 0.3 then
		Mover.put(s.Board, frame * CFrame.new(0, 2.4, 0) * CFrame.Angles(0, math.pi / 2 * 0.72, 0))
		Mover.put(s.Nose, s.Board.CFrame * CFrame.new(0, 3.6, -45) * CFrame.Angles(0.5, 0, 0))
	else
		s.Fly = (s.Fly or 0) + dt
		Mover.put(s.Board, s.At * CFrame.new(-60 - s.Fly * 40, 24 + s.Fly * 40 - s.Fly * s.Fly * 90, 400) * CFrame.Angles(s.Fly * 5, 0.6, s.Fly * 3))
		Mover.put(s.Nose, s.Board.CFrame * CFrame.new(0, 3.6, -45) * CFrame.Angles(0.5, 0, 0))
	end
	s.Hand = D.hang(s, if fast > 40 and not air then V(-carve * 0.4, 0.05, -1) elseif air then V(0, -0.6, -1) else V(math.sin(t * 2) * 0.5, -1, -0.3), s.Clock)
	D.wake(s, if t > 1.4 and t < STOP then { s.Hand } else nil, { "ffffff" })
	if ride1 > 0.5 and not air and D.every(s, 0.045, dt) then
		local edge = V(spot.X - carve * 30, slope(spot.Z) + 5, spot.Z)
		D.chunks(s, edge, 4, 4, 46 + math.abs(carve) * 30, 20, 8, { "ffffff", "dcecfb" }, V(-carve * 60, 0, -30))
		Fx.burst("Dust", s.At * edge, 3, "ffffff")
	end
	local chase = if t < LAND then math.min(-560 + (t - 1.2) * 96, 60) + math.max(0, t - 4) * 62 else 246 + math.min(t - LAND, ROAR - LAND) * 30
	local stopped = t > ROAR + 0.15
	for index, ball in s.Balls do
		local seed = index * 2.399
		if t < 1.2 then
			Mover.put(ball, CFrame.new(0, -4000, 0))
		elseif not stopped then
			local x = ((index * 47) % 300) - 150
			local z = chase - (index % 4) * 40 - math.abs(x) * 0.2
			local r = ball.Size.X / 2
			Mover.put(ball, s.At * CFrame.new(x, slope(z) + r * 0.8 + math.abs(math.sin(t * 7 + seed)) * 13, z) * CFrame.Angles(t * 9 + seed, seed, 0))
		elseif t < ROAR + 1.6 then
			local u = t - ROAR - 0.15
			local x = ((index * 47) % 300) - 150
			Mover.put(ball, s.At * CFrame.new(x * (1 + u * 0.7), 20 + u * (150 + index % 5 * 26) - u * u * 160, 300 - (index % 4) * 40 - u * 190) * CFrame.Angles(u * 5, seed, 0))
		else
			Mover.put(ball, CFrame.new(0, -4000, 0))
		end
	end
	if t > 1.4 and t < ROAR and D.every(s, 0.05, dt) then
		Fx.burst("Dust", s.At * V(math.random(-150, 150), slope(chase) + 24, chase + 14), 4, "f4faff")
	end
	if D.at(s, 1.4) then
		D.impact(s)
		Audio.play("Avalanche", 0.9, 1.2)
		Audio.play("Boomer", 0.9, 0.9)
		snow(s, spot + V(0, 10, 20), 26, 90)
	end
	if D.at(s, JUMP) then
		Audio.play("Sweep", 0.8, 1.1)
		snow(s, V(spot.X, 12, spot.Z), 22, 100)
	end
	if D.at(s, LAND) then
		D.impact(s)
		Audio.play("Boomer", 1, 1.1)
		D.quake(s, spot.X, spot.Z, 260, 26, "ffffff", "Stomp", 1)
		snow(s, spot + V(0, 6, 10), 40, 120)
	end
	if D.at(s, STOP - 0.35) then
		Audio.play("IceCrack", 0.8, 0.8)
		snow(s, spot + V(0, 6, 30), 26, 70)
	end
	if D.at(s, ROAR) then
		Audio.play("BigRoar", 0.85, 1.25)
		Fx.burst("Shock", s.Giant:spot("Head", V(0, 2, -9)), 4, "d8f4ff")
	end
	if D.at(s, ROAR + 0.15) then
		D.impact(s)
		Audio.play("IceBreak", 0.7, 1.2)
		snow(s, V(0, 40, 300), 50, 150)
	end
	if t > ROAR and t < ROAR + 0.9 then
		Fx.shake(0.34)
	end
	local big = D.out((t - ROAR - 1.3) / 0.7)
	if t > ROAR + 1.2 then
		local hold = (s.Giant.At.TipR.Position + s.Giant.At.TipL.Position) / 2 + V(0, 46, 0)
		if t < HURL + 0.22 then
			s.Ball.Size = Vector3.one * math.max(1, big * 74)
			s.Toss = hold
			Mover.put(s.Ball, CFrame.new(hold))
		else
			local k = (t - HURL - 0.22) / 0.75
			local eye = s.At * (cam(t))
			Mover.put(s.Ball, CFrame.new((s.Toss :: Vector3):Lerp(eye, math.clamp(k, 0, 1)) + V(0, D.hump(k) * 14, 0)) * CFrame.Angles(t * 8, 0, 0))
			D.wash("f4faff", D.span(k, 0.72, 0.98))
		end
	end
	if D.at(s, HURL + 0.2) then
		Audio.play("Sweep", 0.7, 1.2)
		Audio.play("Growl", 1, 0.9)
	end
	if D.at(s, HURL + 0.92) then
		Audio.play("Boomer", 1.2, 1.2)
		Fx.shake(0.42)
	end
	D.lines(D.span(t, 1.5, 2) * (1 - D.span(t, LAND, STOP)) * (if air then 0.25 else 0.6))
	D.tint(Color3.fromRGB(240, 249, 255), 0.12, 0.12, -0.02)
end

local function setup(s: any)
	local long = 700
	local hill = D.solid(s, V(560, 80, long), "eef6ff")
	hill.CFrame = s.At * CFrame.new(0, -18, FOOT) * CFrame.Angles(TILT, 0, 0) * CFrame.new(0, -40, -long / 2)
	s.Board = D.solid(s, V(26, 5, 84), "ff5a4a")
	s.Nose = D.solid(s, V(26, 5, 14), "ffd84a")
	s.Balls = {}
	for index = 1, 22 do
		s.Balls[index] = D.ball(s, 34 + index % 5 * 11, if index % 3 == 0 then "a8c8ec" elseif index % 3 == 1 then "c6dcf4" else "e4f0fc")
	end
	s.Ball = D.ball(s, 1, "f8fcff")
	for index = 1, 22 do
		local side = if index % 2 == 0 then 1 else -1
		local z = -470 + index * 23
		D.prop(if index % 5 == 0 then "Snowman" elseif index % 3 == 0 then "SnowRock" else "SnowPine", s.At * CFrame.new(side * (112 + index * 37 % 90), slope(z) - 2, z) * CFrame.Angles(0, index, 0), 2 + index % 3 * 0.5)
	end
end

return {
	Name = "Yeti", Theme = "Alps", Size = 4.6, Tone = "7ad8ff", Mist = "f4faff", Colors = { "7ad8ff", "ffffff", "4a9ae0", "dcecfb" }, Grab = "Gale",
	Long = 12.3, From = JUMP - 0.4, Title = LAND + 0.3, Cam = cam, Play = play, Setup = setup, Slow = { { 5.3, 6.3, 0.45 }, { HURL + 0.25, HURL + 0.6, 0.5 } },
	Cues = { { 0.05, "Gale", 0.9, 1 }, { 0.5, "Growl", 0.8, 1.1 }, { 2.2, "Gale", 1.1, 0.8 }, { 4, "Riser", 1.2, 0.8 }, { 5.2, "Glory", 1.1, 0.8 }, { 8.4, "Avalanche", 1, 0.8 } },
	Scatter = { { Names = { "SnowPine", "SnowPine", "SnowRock", "Snowman", "Igloo" }, Count = 40, Near = 480, Far = 680, Size = { 2.4, 4.4 }, Seed = 8 }, { Names = { "SnowPine", "SnowRock" }, Count = 26, Near = 200, Far = 420, Size = { 1.6, 2.8 }, Seed = 6, Lane = 120 } },
} :: D.Film
