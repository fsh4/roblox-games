--!strict
local client = script.Parent.Parent
local Flair = require(client.Flair)
local Fx = require(client.Fx)
local Mover = require(client.Mover)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Track = require(script.Parent.Track)

local V = Vector3.new
local at = Track.at

local LIT, SING, RISE, TOP, WIPE = 2.6, 6.3, 8.1, 10.1, 11.5
local FISH = 26
local CORALS = { "CoralPink", "TubeCoral", "CoralGold", "BrainCoral", "Shell", "CoralPink", "TubeCoral", "CoralGold", "Shell", "CoralGold" }
local PATH = Track.new({
	{ 0, V(-400, 50, -250) }, { 1.3, V(-90, 86, -260) }, { 2.4, V(190, 84, -250) }, { 3.2, V(300, 44, -110) }, { 3.9, V(220, 6, 34) }, { 4.7, V(20, 4, 40) }, { 5.5, V(-130, 34, -30) }, { SING - 0.1, V(-20, 14, -96), V(60, -10, 0) }, { SING + 0.3, V(0, 10, -90), V(0, 0, 0) }, { RISE, V(0, 10, -90), V(0, 0, 0) },
	{ 8.7, V(60, 50, -90), V(20, 110, -150) }, { 9.3, V(-20, 116, -140), V(-140, 100, 40) }, { TOP, V(-20, 190, -40), V(130, 40, 90) }, { 10.7, V(40, 130, 60), V(0, -110, 90) }, { WIPE, V(0, 60, 118), V(0, 0, 0) }, { 12.4, V(0, 66, 110) },
})
local shots = Track.cam({
	{ 0, V(-30, 8, 70) }, { 2.2, V(20, 12, 84) }, { 3.2, V(70, 30, 170) }, { 4.1, V(20, 40, 236) }, { 5, V(-70, 40, 196) }, { SING, V(-60, 40, 92) }, { 7.4, V(44, 50, 104) }, { RISE, V(70, 64, 84) }, { 9.3, V(66, 140, 16) }, { TOP, V(-40, 206, 104) }, { WIPE, V(0, 124, 216) }, { 12.4, V(0, 118, 206) },
}, { { 0, V(0, 46, 0) }, { SING, V(0, 62, 0) }, { RISE, V(0, 66, 0) }, { 9, V(0, 46, 0) }, { WIPE, V(0, 66, 0) }, { 12.4, V(0, 60, 0) } }, { { 0, 74 }, { 2.4, 68 }, { 3.6, 78 }, { 5, 80 }, { 7, 62 }, { RISE, 68 }, { 9.4, 74 }, { WIPE, 60 }, { 12.4, 74 } }, { { 0, -0.08 }, { 2.2, 0.08 }, { 4, -0.14 }, { 5.4, 0.1 }, { 7, 0 }, { 9, 0.16 }, { TOP, -0.06 }, { WIPE, 0 } })

local function cam(t: number): (Vector3, Vector3, number, number)
	local eye, high, fov, roll = shots(t)
	return eye, at(PATH, t) + high, fov, roll
end

local function play(s: any, t: number, dt: number)
	local spot = at(PATH, t)
	local flow = Track.flow(PATH, t)
	local swim = math.clamp(flow.Magnitude / 120, 0, 1)
	local sing = D.span(t, SING, SING + 0.4) * (1 - D.span(t, RISE, RISE + 0.4))
	local close = D.span(t, WIPE - 0.5, WIPE - 0.1)
	swim *= (1 - sing) * (1 - close)
	s.Kick = (s.Kick or 0) + dt * (2.6 + swim * 5)
	local p = s.Kick
	local shape: any = {
		Body = V(-1.05 * swim + math.sin(p) * 0.06, 0, 0), Head = V(0.85 * swim + math.sin(t * 1.7) * 0.05 + sing * 0.16, math.sin(t * 1.3) * 0.12 * (1 - swim), math.sin(t * 1.6) * 0.1 * (1 - swim)),
		Hind = V(0.95 * swim + math.sin(p) * 0.2, 0, 0), Tail = V(math.sin(p - 0.8) * 0.32, 0, 0), Tail2 = V(math.sin(p - 1.5) * 0.42, 0, 0), Tail3 = V(math.sin(p - 2.1) * 0.5, 0, 0),
	}
	for _, side in { "R", "L" } do
		local sign = if side == "R" then 1 else -1
		local wave = close * D.span(t, WIPE - 0.4, WIPE) * (if side == "R" then 1 else 0)
		shape["Wing" .. side] = V(-0.5 * swim + sing * (1.6 + math.sin(t * 2.4) * 0.2) + wave * 2.5, 0, sign * (0.25 + sing * 0.95 + math.sin(t * 2.4 + 0.5) * 0.12 + wave * (0.3 + math.sin(t * 15) * 0.3)))
		shape["Tip" .. side] = V(sing * 0.35 + 0.1, 0, sign * sing * 0.2)
	end
	local flip = D.span(t, WIPE + 0.3, WIPE + 0.68)
	if flip > 0 then
		shape.Hind, shape.Tail = V(-0.2 + D.hump(flip) * 0.5, 0, 0), V(D.hump(flip) * 0.4, 0, 0)
	end
	local dark = t < LIT
	s.Giant:face(if (t > SING + 0.4 and t < RISE - 0.4) or (t > WIPE - 0.12 and t < WIPE + 0.12) then "Shut" else "Open")
	s.Giant:ink(if dark then Color3.fromRGB(8, 50, 84) else nil, Color3.fromRGB(150, 240, 255))
	s.Giant:rim(if dark or sing > 0.5 then Color3.fromRGB(150, 240, 255) else nil)
	local still = V(math.sin(flip * math.pi), 0, math.cos(flip * math.pi))
	local face = if flow.Magnitude > 50 and sing < 0.2 and close < 0.2 then flow.Unit * V(1, 0.8, 1) else still
	local turn = D.span(t, 3.9, 4.8) * math.pi * 2 + D.span(t, RISE + 0.2, TOP) * math.pi * 2
	D.glide(s, spot, face, shape, dt, 44, turn, if flip > 0 then 30 else 7)
	s.Hand = D.hang(s, if swim > 0.4 then -flow.Unit + V(0, 0.1, 0) else V(math.sin(t * 2) * 0.6, -0.7, -0.6), s.Clock)
	D.wake(s, if swim > 0.4 then { s.Hand, s.Giant:spot("TipR", V(0, -3, 0)), s.Giant:spot("TipL", V(0, -3, 0)) } else nil, { "ffffff", "aef2ff", "ffb8e4" })
	local orbit = D.span(t, SING - 0.3, SING + 0.8)
	local whirl = D.span(t, RISE - 0.1, RISE + 0.8)
	local burst = D.span(t, TOP - 0.1, TOP + 1.2)
	for index, fish in s.Fish do
		local seed = index * 2.399
		local late = 0.16 + index % 9 * 0.055
		local trail = at(PATH, math.max(t - late, 0)) + V(math.sin(seed) * 40, 44 + math.cos(seed * 1.7) * 34, math.cos(seed) * 40) + V(0, math.sin(t * 4 + seed) * 5, 0)
		local a = seed + t * (0.9 + whirl * 2.6)
		local far = 92 + index % 4 * 18 - whirl * 16 + burst * 260
		local ring = spot + V(math.cos(a) * far, 26 + index % 6 * 20 + math.sin(t * 2 + seed) * 7, math.sin(a) * far)
		local place = trail:Lerp(ring, orbit)
		local move = if fish.Last then place - fish.Last else V(1, 0, 0)
		fish.Last = place
		fish.Face = if fish.Face then fish.Face:Lerp(if move.Magnitude > 0.05 then move.Unit else fish.Face, 1 - math.exp(-9 * dt)) else V(1, 0, 0)
		local frame = s.At * CFrame.lookAlong(place, fish.Face)
		Mover.put(fish.Body, frame)
		Mover.put(fish.Fin, frame * CFrame.new(0, 0, 7) * CFrame.Angles(0, math.sin(t * 16 + seed) * 0.6, 0) * CFrame.new(0, 0, 2.6))
	end
	for index, rows in s.Corals do
		local a = math.pi * (0.9 + index / #s.Corals * 1.2)
		local up = D.out((t - SING - 0.3 - index * 0.11) / 0.6)
		local far = 128 + index % 2 * 34
		D.move(rows, s.At * CFrame.new(math.cos(a) * far, -110 * (1 - up) + D.hump(up) * 8, -90 + math.sin(a) * far) * CFrame.Angles(0, a, math.sin(t * 2 + index) * 0.05))
		if D.at(s, SING + 0.3 + index * 0.11) then
			Fx.burst("Dust", s.At * V(math.cos(a) * far, 4, -90 + math.sin(a) * far), 8, "f4e2b0")
			Audio.play("Shine", 0.75 + index * 0.08, 0.45)
			Fx.shake(0.1)
		end
	end
	if (s.Bub or 0) < t then
		s.Bub = t + 0.07
		Fx.burst("Foam", s.Hand, 2, "e8fbff")
		if whirl > 0.2 and burst < 0.5 then
			local a = t * 6
			Fx.burst("Foam", s.At * (spot + V(math.cos(a) * 74, 20, math.sin(a) * 74)), 5, "ffffff")
			Fx.burst("Twinkle", s.At * (spot + V(-math.cos(a) * 74, 60, -math.sin(a) * 74)), 3, "aef2ff")
		end
	end
	if D.at(s, LIT) then
		D.impact(s)
		Audio.play("Harp", 0.9, 1)
		Audio.play("Plunge", 1.2, 0.7)
		Fx.burst("Shock", s.At * (spot + V(0, 50, 0)), 3, "aef2ff")
	end
	for index = 0, 3 do
		if D.at(s, SING + 0.35 + index * 0.4) then
			Flair.wave(s.At * CFrame.new(0, 80, -74) * CFrame.Angles(math.pi / 2, 0, 0), if index % 2 == 0 then "ffffff" else "ffb8e4", 240 + index * 60, 0.9)
			Fx.burst("Hearts", s.At * V(0, 92, -60), 4, "ff8ac8")
			Audio.play("Whalesong", 1.7 + index * 0.16, 0.5)
		end
	end
	if D.at(s, RISE + 0.15) then
		Audio.play("Geyser", 1, 1)
		Audio.play("Sweep", 0.8, 1)
		Fx.burst("Geyser", s.At * V(0, 4, -90), 20, "d6f8ff")
		D.quake(s, 0, -90, 260, 12, "f4e2b0", nil, 1)
	end
	if D.at(s, TOP) then
		D.impact(s)
		Audio.play("Glory", 1.1, 1)
		Fx.burst("Shock", s.At * (spot + V(0, 40, 0)), 4, "ffffff")
		D.chunks(s, spot + V(0, 40, 0), 40, 5, 40, 120, 20, { "ff8ac8", "aef2ff", "ffffff", "ffd84a" })
	end
	if D.at(s, WIPE) then
		Fx.burst("Hearts", s.Giant:spot("Head", V(4, 5, -5)), 6, "ff8ac8")
		Audio.play("Shine", 1.5, 0.9)
	end
	if D.at(s, WIPE + 0.45) then
		Audio.play("Plunge", 1.1, 1)
		Fx.shake(0.4)
	end
	D.wash("c8f4ff", D.span(t, WIPE + 0.5, WIPE + 0.72))
	D.lines(whirl * (1 - burst) * 0.45)
	D.tint(Color3.fromRGB(226, 250, 255), if dark then 0 else 0.15, 0.12, 0)
end

local function setup(s: any)
	s.Fish, s.Corals = {}, {}
	local paint = { { "ff8a3a", "ffffff" }, { "ffd84a", "4a9ae8" }, { "ff7ac0", "ffd84a" }, { "5ad8f0", "ffffff" } }
	for index = 1, FISH do
		local row = paint[index % 4 + 1]
		s.Fish[index] = { Body = D.solid(s, V(4, 7, 11), row[1]), Fin = D.solid(s, V(2, 8, 4), row[2]) }
	end
	for index, name in CORALS do
		s.Corals[index] = D.extra(s, name, 0, -900, 0, 3 + index % 3 * 0.8)
	end
end

return {
	Name = "Mermaid", Theme = "Reef", Size = 6, Tone = "8af0ff", Mist = "bff4ff", Colors = { "ff8ac8", "8af0ff", "ffffff", "ffd84a" }, Grab = "Plunge",
	Long = 12.3, From = SING - 0.4, Title = 3.6, Cam = cam, Play = play, Setup = setup, Slow = { { 9.2, 9.9, 0.45 } },
	Cues = { { 0.05, "Deep", 1.2, 0.8 }, { 0.6, "Whalesong", 1.4, 0.7 }, { 3.4, "Sweep", 0.9, 0.8 }, { 4.5, "Bubbles1", 1, 0.7 }, { 7.7, "Riser", 1.4, 0.7 }, { 10.4, "Sweep", 1, 0.8 } },
	Props = { { Name = "SeaRuin", X = 150, Z = 36, Size = 4.6, Yaw = math.pi / 2 }, { Name = "SeaRock", X = -200, Z = -240, Size = 4 }, { Name = "Kelp", X = -66, Z = 26, Size = 2.4 }, { Name = "Kelp", X = 76, Z = 6, Size = 2 } },
	Scatter = { { Names = { "SeaRock", "CoralPink", "CoralGold", "TubeCoral", "Kelp", "BrainCoral" }, Count = 44, Near = 260, Far = 600, Size = { 3, 6.5 }, Seed = 31 } },
} :: D.Film
