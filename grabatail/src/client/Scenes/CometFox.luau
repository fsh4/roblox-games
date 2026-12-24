--!strict
local client = script.Parent.Parent
local Flair = require(client.Flair)
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Mover = require(client.Mover)
local Pose = require(client.Pose)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Track = require(script.Parent.Track)

local V = Vector3.new
local at = Track.at

local BLOOM, GO, LEAP, LAND, ARRIVE, DASH = 2, 3.1, 6, 8, 9.9, 11.3
local TILES, RING, HOOPS = 56, 330, 6
local CORE = V(0, -30, -470)
local FAR = 3.6
local WAY = V(math.cos(FAR), 0, -math.sin(FAR))
local START = CORE + V(math.sin(FAR) * RING, 0, math.cos(FAR) * RING)
local MOON = START + WAY * 460 + V(0, 70, 0)
local GOAL = MOON + WAY * 1000 + V(0, 30, 0)
local SIDE = WAY:Cross(V(0, 1, 0))
local ANGLE = Track.new({ { GO, 0 }, { GO + 0.6, 0.35, 0.95 }, { LEAP, FAR, 1.35 } })
local ALONG = Track.new({ { LAND, 0 }, { LAND + 0.3, 40, 260 }, { ARRIVE - 0.4, 860, 420 }, { ARRIVE, 1000, 0 }, { DASH, 1000, 0 } })

local function place(t: number): Vector3
	if t < GO then
		return CORE + V(0, 0, RING)
	elseif t < LEAP then
		local a = at(ANGLE, t)
		return CORE + V(math.sin(a) * RING, 0, math.cos(a) * RING)
	elseif t < LAND then
		local k = (t - LEAP) / (LAND - LEAP)
		return START:Lerp(MOON, k) + V(0, D.hump(k) * 120, 0)
	elseif t < DASH then
		return MOON:Lerp(GOAL, at(ALONG, t) / 1000)
	end
	local k = (t - DASH) / 0.8
	return GOAL - WAY * (k * k * 300) + V(0, D.hump(k) * 34, 0)
end

local function cam(t: number): (Vector3, Vector3, number, number)
	local spot = place(t)
	local first = V(math.sin(t * 0.7) * 26, 88, 60)
	local mid = spot + V(0, 74, 0)
	local a = at(ANGLE, math.clamp(t, GO, LEAP))
	local run = CORE + V(math.sin(a + 0.62), 0, math.cos(a + 0.62)) * (RING + 100) + V(0, 96 + math.sin(t * 1.1) * 24, 0)
	local jump = START:Lerp(MOON, 0.5 + (t - LEAP - 1) * 0.12) + SIDE * 330 + V(0, 74, 0)
	local warp = spot + WAY * 150 + SIDE * (math.sin(t * 2.2) * 46) + V(0, 70 + math.cos(t * 1.7) * 26, 0)
	local last = GOAL - WAY * 250 + SIDE * (30 - (t - ARRIVE) * 16) + V(0, 58, 0)
	local k1, k2, k3, k4 = D.span(t, GO - 0.1, GO + 1.1), D.span(t, LEAP - 0.5, LEAP + 0.5), D.span(t, LAND - 0.7, LAND + 0.55), D.span(t, ARRIVE - 1.05, ARRIVE + 0.3)
	local eye = first:Lerp(run, k1):Lerp(jump, k2):Lerp(warp, k3):Lerp(last, k4) + SIDE * (D.hump(k4) * 170)
	local look = mid:Lerp(GOAL + V(0, 74, 0), k4 * (1 - 0.3 * D.span(t, DASH, DASH + 0.5)))
	local fov = 64 + 16 * k1 - 18 * k2 + 34 * k3 - 34 * k4 + 24 * D.span(t, DASH, 12)
	return eye, look, fov, math.sin(t * 1.3) * 0.07 + D.hump((t - LAND) / 1.9) * 0.22
end

local function play(s: any, t: number, dt: number)
	local spot = place(t)
	local flow = (place(t + 0.03) - place(t - 0.03)) / 0.06
	if math.abs(t - GO) < 0.05 or math.abs(t - LEAP) < 0.05 or math.abs(t - LAND) < 0.05 or math.abs(t - DASH) < 0.05 then
		flow = s.Flow or V(0, 0, 0)
	end
	s.Flow = flow
	s.Run = (s.Run or 0) + dt * (2 + math.min(flow.Magnitude, 420) * 0.045)
	local shape: any
	if t < GO then
		shape = Gait.stand(t, 1)
		local tight = 1 - D.span(t, BLOOM, BLOOM + 0.5)
		shape.Neck, shape.Head = V(-1 * tight + 0.1, 0, 0), V(-0.7 * tight, 0, 0)
		shape.LegFR, shape.LegFL, shape.LegBR, shape.LegBL = V(1.1, 0, 0) * tight, V(0.9, 0, 0) * tight, V(1, 0, 0) * tight, V(0.8, 0, 0) * tight
		Gait.roar(shape, D.hump((t - 2.4) / 0.7), t)
	elseif t > LEAP and t < LAND then
		shape = Gait.mix(Gait.gallop(s.Run, 1), Gait.leap(Gait.stand(t, 1), (t - LEAP) / (LAND - LEAP)), D.hump((t - LEAP) / (LAND - LEAP)) ^ 0.4)
	elseif t < ARRIVE - 0.25 or t > DASH then
		shape = Gait.gallop(s.Run, 1.05)
	else
		shape = Gait.stand(t, 1)
		local howl = D.span(t, ARRIVE + 0.1, ARRIVE + 0.4) * (1 - D.span(t, DASH - 0.45, DASH - 0.2))
		shape.Neck = V(0.35 * howl, 0, 0)
		Gait.roar(shape, howl * 0.8, t)
	end
	for index, key in { "Tail", "Tail2", "Tail3", "Tail4", "Tail5" } do
		Gait.add(shape, key, V(math.sin(t * 5 - index * 0.7) * 0.14, math.sin(t * 3.4 - index * 0.6) * 0.16, 0))
	end
	local calm = t > ARRIVE - 0.25 and t < DASH - 0.25
	local face = if t < GO then V(0, 0, 1) elseif calm then SIDE * 0.9 - WAY * 0.5 elseif t >= DASH - 0.25 then -WAY elseif flow.Magnitude > 5 then flow * V(1, 0.6, 1) else WAY
	s.Giant:face(if t < BLOOM + 0.25 then "Shut" elseif calm then "Shut" else "Open")
	s.Giant:ink(if calm then Color3.fromRGB(22, 14, 54) else nil, Color3.fromRGB(140, 220, 255))
	s.Giant:rim(if calm or t < GO or (t > LEAP and t < LAND) then Color3.fromRGB(150, 224, 255) else nil)
	if t >= BLOOM - 0.05 then
		local tumble = (1 - D.out((t - BLOOM) / 0.8)) * -math.pi * 2
		D.glide(s, spot, face, shape, dt, 56, tumble, 8)
		s.Hand = D.hang(s, if flow.Magnitude > 60 then -flow.Unit + V(0, 0.12, 0) else V(math.sin(t * 2) * 0.6, -1, -0.2), s.Clock)
		D.wake(s, { s.Hand, s.Giant:spot("Tail", V(3, 3, 5)), s.Giant:spot("Tail", V(-3, 3, 5)) }, { "ffffff", "8ae0ff", "c08aff" })
		if (s.Dust or 0) < t then
			s.Dust = t + 0.05
			Fx.burst("Twinkle", s.Giant:spot("Tail", V(math.random(-4, 4), math.random(0, 5), 6)), 4, if math.random() < 0.5 then "8ae0ff" else "ffffff")
		end
	else
		s.Giant:hide()
		local k = (t / BLOOM) ^ 2.2
		local ball = V(-420, 520, -1700):Lerp(spot + V(0, 60, 0), k)
		s.Rock.Size = Vector3.one * (40 + 60 * k)
		s.Rock.CFrame = s.At * CFrame.new(ball) * CFrame.Angles(t * 6, t * 4, 0)
		s.Haze.Size = s.Rock.Size * 1.35
		s.Haze.CFrame = s.Rock.CFrame
		D.wake(s, { s.At * ball, s.At * (ball + V(24, 0, 0)), s.At * (ball - V(24, 0, 0)) }, { "ffffff", "8ae0ff", "c08aff" })
		Fx.burst("Comet", s.At * (ball + V(math.random(-20, 20), math.random(-20, 20), -20)), 2, "8ae0ff")
		s.Hand = s.At * ball
		D.rider(s, s.At * CFrame.new(ball + V(0, 0, -60)), Pose.hang(t, 1), true)
	end
	if D.at(s, BLOOM - 0.05) then
		s.Rock.CFrame, s.Haze.CFrame = CFrame.new(0, -4000, 0), CFrame.new(0, -4000, 0)
		D.impact(s)
		Audio.play("Boomer", 1.05, 1.1)
		Audio.play("Shine", 0.8, 1)
		Fx.burst("Shock", s.At * (spot + V(0, 60, 0)), 4, "aee8ff")
		Fx.burst("Star", s.At * (spot + V(0, 60, 0)), 36, "ffffff")
		D.chunks(s, spot + V(0, 60, 0), 46, 7, 70, 130, 30, { "8ae0ff", "ffffff", "c08aff", "5a4ac8" })
	end
	local a = if t < GO then 0 elseif t < LEAP then at(ANGLE, t) else 99
	for index, tile in s.Tiles do
		local mine = (index - 1) / TILES * math.pi * 2
		local lit = t > GO and a > mine - 0.05 and mine < FAR
		local here = s.At * V(CORE.X + math.sin(mine) * RING, 0, CORE.Z + math.cos(mine) * RING)
		if lit ~= (tile.Lit == true) then
			tile.Lit = lit
			tile.Part.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
			tile.Part.Color = if lit then Color3.fromHSV((0.5 + index / TILES * 0.9) % 1, 0.55, 1) else Color3.fromRGB(146, 120, 214)
			if lit and t > GO then
				Audio.play("Shine", 0.8 + index % 8 * 0.09, 0.3)
				Fx.burst("Twinkle", here, 4, "ffffff")
			end
		end
		local sink = if lit then math.exp(-math.max(0, a - mine) * 5) * 9 else 0
		tile.Part.CFrame = s.At * CFrame.new(CORE + V(math.sin(mine) * RING, -5 - sink, math.cos(mine) * RING)) * CFrame.Angles(0, mine, 0)
	end
	s.Planet.CFrame = s.At * CFrame.new(CORE) * CFrame.Angles(0.3, t * 0.2, 0)
	for index, hoop in s.Hoops :: { { Part } } do
		local mark = 130 + index * 118
		local centre = MOON:Lerp(GOAL, mark / 1000) + V(0, 58, 0)
		local pop = if t > LAND then D.hump((at(ALONG, math.min(t, DASH)) - mark) / 120) else 0
		for number, part in hoop do
			local b = number / #hoop * math.pi * 2 + t * (if index % 2 == 0 then 1 else -1)
			local far = 96 + pop * 34
			local off = SIDE * math.cos(b) * far + V(0, math.sin(b) * far, 0)
			Mover.put(part, D.look(s, centre + off, centre + off + WAY) * CFrame.Angles(0, 0, -b))
		end
		if t > LAND and at(ALONG, t) >= mark and s.Passed < index then
			s.Passed = index
			Audio.play("Sweep", 1 + index * 0.08, 0.8)
			Audio.play("Shine", 0.9 + index * 0.1, 0.6)
			Fx.burst("Shock", s.At * centre, 2, "aee8ff")
			Fx.shake(0.22)
		end
	end
	s.Lune.CFrame = D.look(s, GOAL + WAY * 330 + V(0, 96, 0), (cam(t))) * CFrame.Angles(0, math.pi / 2, 0)
	s.Halo.CFrame = s.Lune.CFrame * CFrame.new(4, 0, 0)
	if D.at(s, GO) then
		Audio.play("Sweep", 0.9, 1)
		Flair.wave(s.At * CFrame.new(spot), "8ae0ff", 200, 0.6)
	end
	if t > GO and t < LEAP then
		D.step(s, s.Run, math.pi, "c8dcff", "Hoof", 0.7, 0.14)
	end
	if D.at(s, LEAP) then
		D.impact(s)
		Audio.play("Boomer", 1.2, 0.9)
		Audio.play("Glory", 1.1, 0.9)
		Fx.burst("Shock", s.At * spot, 3, "aee8ff")
	end
	if D.at(s, LAND) then
		D.impact(s)
		Audio.play("Stomp", 0.9, 1)
		Fx.burst("Smoke", s.At * spot, 20, "d8dcff")
		D.chunks(s, spot, 30, 6, 70, 70, 24, { "d8dcf4", "a8b0dc", "ffffff" })
	end
	if D.at(s, DASH) then
		Audio.play("Riser", 2.2, 0.7)
		Audio.play("Sweep", 0.8, 1.2)
	end
	D.lines(D.hump((t - GO) / 3) * 0.3 + D.span(t, LAND, LAND + 0.3) * (1 - D.span(t, ARRIVE - 0.5, ARRIVE)) + D.span(t, DASH, DASH + 0.3) * 0.8)
	D.wash("cfeaff", D.span(t, 11.95, 12.1))
	D.tint(Color3.fromRGB(238, 240, 255), 0.18, 0.14, 0)
end

local function setup(s: any)
	s.Passed = 0
	s.Rock, s.Haze = D.ball(s, 40, "e8faff", Enum.Material.Neon), D.ball(s, 54, "8ae0ff", Enum.Material.Neon, 0.6)
	s.Planet = D.ball(s, 380, "6a5ae0")
	local small = D.ball(s, 190, "aab4e4")
	small.CFrame = s.At * CFrame.new(MOON - V(0, 96, 0))
	local rock = D.ball(s, 240, "8a94cc")
	rock.CFrame = s.At * CFrame.new(GOAL - V(0, 121, 0))
	for index, row in { { V(-520, 320, -1100), 160, "ff9ac8" }, { V(640, 200, -900), 230, "ffc86a" }, { V(420, -300, -200), 130, "7ae4c8" }, { V(-1100, -120, 500), 210, "ff8a6a" } } do
		local ball = D.ball(s, row[2] :: number, row[3] :: string)
		ball.CFrame = s.At * CFrame.new(row[1] :: Vector3) * CFrame.Angles(0, index, 0)
	end
	s.Tiles, s.Hoops = {}, {}
	for index = 1, TILES do
		s.Tiles[index] = { Part = D.solid(s, V(33, 9, 84), "9278d6") }
	end
	for index = 1, HOOPS do
		s.Hoops[index] = {}
		for number = 1, 12 do
			s.Hoops[index][number] = D.solid(s, V(12, 44, 12), if index % 2 == 0 then "c08aff" else "8ae0ff", Enum.Material.Neon)
		end
	end
	local function disc(size: number, color: string, clear: number): Part
		local part = D.part(Enum.PartType.Cylinder, Enum.Material.Neon, color)
		part.Size = V(2, size, size)
		part.Transparency = clear
		table.insert(s.Extra, part)
		return part
	end
	s.Lune, s.Halo = disc(420, "f0f4ff", 0), disc(500, "a8c8ff", 0.7)
end

return {
	Name = "CometFox", Theme = "Comet", Size = 7, Tone = "8ae0ff", Mist = "cfeaff", Colors = { "8ae0ff", "ffffff", "c08aff", "ffd84a" }, Grab = "Sweep",
	Long = 12.1, From = LEAP - 0.8, Title = BLOOM + 0.5, Cam = cam, Play = play, Setup = setup, Slow = { { 6.6, 7.4, 0.5 } },
	Cues = { { 0.05, "Deep", 1.1, 0.8 }, { 0.6, "Riser", 1.6, 1 }, { 2.5, "Howl", 1.3, 0.8 }, { ARRIVE + 0.2, "Howl", 1.1, 1 } },
} :: D.Film
