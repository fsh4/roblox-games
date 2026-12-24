--!strict
local client = script.Parent.Parent
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Pose = require(client.Pose)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Track = require(script.Parent.Track)

local V = Vector3.new
local PI = math.pi
local at = Track.at

local CLIFF = V(-30, 92, -264)
local WAY = Track.new({
	{ 2.95, CLIFF, V(0, 0, 0) }, { 3.05, CLIFF, V(30, 50, 240) }, { 3.75, V(26, 98, -84) }, { 4.5, V(66, 66, 24) }, { 5.1, V(72, 0, 118), V(4, -60, 110) }, { 5.55, V(72, 0, 138), V(0, 0, 0) },
	{ 6.05, V(66, 0, 126) }, { 6.5, V(52, 0, 104) }, { 7.4, V(8, 18, 34), V(-60, 10, -130) },
})
local FACE = Track.new({ { 1.9, -PI / 2 - 0.25 }, { 2.6, -2.88 }, { 5.2, -2.9 }, { 5.95, -5.86 }, { 7.4, -5.8 } })
local HOWL = Track.new({ { 0.35, 0 }, { 0.6, -0.3 }, { 1, 1 }, { 1.8, 1 }, { 2.15, 0 } })
local SQUAT = Track.new({ { 2.35, 0 }, { 2.8, 1 }, { 2.95, 1 }, { 3.1, 0 } })
local LAND = Track.new({ { 5.08, 0 }, { 5.22, 1 }, { 5.7, 0 } })
local EYE = Track.new({ { 0, V(-1, 2.6, 18) }, { 2.6, V(-6, 2.6, 15) }, { 3.9, V(-14, 3, 2) }, { 5, V(-9, 3, -13) }, { 6.2, V(-7, 3.4, -18) }, { 7.4, V(-5, 5, -20) } })
local FOV = Track.new({ { 0, 44 }, { 2.4, 50 }, { 3.6, 78 }, { 5.2, 74 }, { 6.4, 64 }, { 7.4, 82 } })
local ROLL = Track.new({ { 0, 0 }, { 3, -0.04 }, { 4.1, 0.14 }, { 5.3, -0.03 }, { 7.4, 0 } })
local LIFT = Track.new({ { 0, 14 }, { 2.4, 16 }, { 3.6, 44 }, { 5, 46 }, { 7.4, 44 } })
local MOON = Track.new({ { 0, -10 }, { 3, 30 } })

local PACK = 7.35
local CHARGE = Track.new({ { PACK, -560, 170 }, { 9.7, -96, 220 }, { 10.7, 170, 270 } })
local JUMP = Track.new({ { 9.65, 0, 0 }, { 9.7, 0, 130 }, { 10.25, 58 }, { 10.7, 66 } })
local SIDES = { { -74, -58, 0.92 }, { 78, -76, 0.86 }, { -146, -130, 0.8 } }
local wild = Track.cam({ { PACK, V(-30, 9, 40) }, { 8.6, V(12, 7, 30) }, { 9.7, V(16, 5, 34) }, { 10.7, V(6, 5, 60) } }, { { PACK, V(0, 60, -460) }, { 8.6, V(-6, 52, -240) }, { 9.7, V(0, 58, -90) }, { 10.7, V(0, 104, 60) } }, { { PACK, 46 }, { 8.6, 58 }, { 9.7, 78 }, { 10.7, 90 } }, { { PACK, 0.08 }, { 9, -0.06 }, { 10.7, 0.02 } })

local function hunt(s: any, t: number, dt: number)
	local z, y = at(CHARGE, t), at(JUMP, t)
	local air = D.span(t, 9.66, 9.8)
	if not s.Loose then
		s.Loose = true
		s.Giant.Root = nil
		for _, part in s.Extra do
			part.CFrame = CFrame.new(0, -4000, 0)
		end
		D.dark()
		Audio.play("Hunt", 1, 1)
		Audio.play("Wolf", 1, 1)
		Audio.play("Riser", 1.3, 0.8)
	end
	s.Paw = (s.Paw or 0) + dt * 11
	local lead = Gait.mix(Gait.gallop(s.Paw, 1.05), Gait.leap({}, math.clamp((t - 9.6) / 1.3, 0, 0.7)), air)
	lead.Jaw = V(-0.3 - 0.6 * air, 0, 0)
	s.Giant:rim(Color3.fromRGB(255, 233, 160))
	D.act(s, 0, y + (1 - air) * math.max(0, math.sin(s.Paw + 1.9)) * 6, z, PI, lead, dt)
	D.hang(s, V(math.sin(t * 6) * 0.2, 0.12, -1), s.Clock)
	for index, wolf in s.Pack do
		local row = SIDES[index]
		local late = Gait.mix(Gait.gallop(s.Paw * 1.04 + index * 1.7, 1.05), Gait.leap({}, math.clamp((t - 9.7 - index * 0.06) / 1.3, 0, 0.7)), D.span(t, 9.74 + index * 0.06, 9.9 + index * 0.06))
		late.Jaw = V(-0.3, 0, 0)
		wolf:act(D.place(s, row[1] + math.sin(t * 2 + index) * 8, at(JUMP, t - 0.08 - index * 0.05) + math.max(0, math.sin(s.Paw + index * 1.7)) * 6, z + row[2], PI), late, dt)
	end
	D.step(s, s.Paw, PI / 2, "9fb6ff", "Hoof", 0.8, 0.16)
	if D.every(s, 0.05, dt) and air < 0.5 then
		Fx.burst("Smoke", s.At * V(math.random(-150, 110), 6, z - 60), 2, "9fb6ff")
	end
	if D.at(s, 9.7) then
		D.impact(s)
		Audio.play("Leap", 0.6, 1.2)
		Audio.play("BigRoar", 1.3, 1.1)
		D.chunks(s, V(0, 3, z), 30, 7, 70, 70, 60, { "2a3268", "141a44", "5b66b0" }, V(0, 0, 60))
	end
	D.lines(D.span(t, 8, 9) * 0.6 + air * 0.3)
	D.wake(s, { s.Giant:tip(), s.Giant:eye(1), s.Giant:eye(-1) }, { "9fb6ff", "ffe27a", "ffe27a" })
	D.panel(s, "Moonface", V(20, 250, -900), 470, 0, "fff6da")
	D.wash("0a0e24", 1 - (t - PACK) / 0.3)
	D.tint(nil, 0.06, 0.14, 0)
end

local function cam(t: number): (Vector3, Vector3, number, number)
	if t >= PACK then
		return wild(t)
	end
	local spot = at(WAY, t - 0.05)
	return at(EYE, t), spot + V(0, at(LIFT, t), 0), at(FOV, t), at(ROLL, t)
end

local function play(s: any, t: number, dt: number)
	if t >= PACK then
		hunt(s, t, dt)
		return
	end
	local spot, yaw = at(WAY, t), at(FACE, t)
	local howl, squat, land = at(HOWL, t), at(SQUAT, t), at(LAND, t)
	local fly = D.span(t, 3, 3.12) * (1 - D.span(t, 5, 5.16))
	local lunge = D.span(t, 6.55, 6.75)
	local flat = Vector3.new(spot.X, 0, spot.Z)
	local p = s.Giant:walk(s.At * CFrame.new(flat), 0.8)
	local prowl = D.span(t, 5.7, 6) * (1 - lunge)
	local shape = Gait.mix(Gait.stand(s.Clock), Gait.walk(p, 1.1), prowl)
	shape = Gait.mix(shape, Gait.leap({}, D.span(t, 3, 5.1)), fly)
	shape = Gait.mix(shape, Gait.leap({}, 0.2 + D.span(t, 6.6, 7.4) * 0.4), lunge)
	Gait.add(shape, "Neck", V(0.42 * howl - 0.2 * squat - 0.24 * prowl, 0, 0))
	Gait.add(shape, "Head", V(0.5 * howl + 0.1 * prowl, 0, 0))
	local low = squat + land * 0.8
	for _, side in { "R", "L" } do
		Gait.add(shape, "LegF" .. side, V(0.5 * low, 0, 0))
		Gait.add(shape, "ShinF" .. side, V(-0.95 * low, 0, 0))
		Gait.add(shape, "LegB" .. side, V(0.55 * low, 0, 0))
		Gait.add(shape, "ShinB" .. side, V(-1 * low, 0, 0))
	end
	shape.Jaw = V(-0.5 * math.max(howl, 0) - 0.85 * lunge - 0.25 * prowl, 0, 0)
	local air = math.max(fly, lunge)
	D.act(s, spot.X, spot.Y, spot.Z, yaw, shape, dt, if air > 0.02 then nil else spot.Y)
	if D.at(s, 0) then
		s.Giant:ink(Color3.fromRGB(14, 18, 48), Color3.fromRGB(255, 226, 120))
		s.Giant:face("Shut")
	end
	if D.at(s, 0.75) then
		Audio.play("Wolf", 0.8, 1.1)
	end
	if howl > 0.8 and D.every(s, 0.3, dt) then
		Fx.burst("Ring", s.Giant:spot("Head", V(0, 1, -6)), 1, "ffe9a0")
	end
	if D.at(s, 2.1) then
		s.Giant:face("Mad")
		Audio.play("Growl", 0.7, 0.8)
		for _, side in { -1, 1 } do
			Fx.burst("Flare", s.Giant:eye(side), 1, "ffd84a")
		end
	end
	if D.at(s, 3) then
		s.Giant:ink(nil)
		Audio.play("Leap", 0.6, 1.1)
		Audio.play("Sweep", 0.7, 0.9)
		D.chunks(s, CLIFF + V(0, 2, 40), 18, 8, 40, 60, 40, { "2a3268", "141a44", "5b66b0" }, V(0, 0, 40))
	end
	if D.at(s, 3.7) then
		Audio.play("Glory", 1, 0.8)
	end
	if D.at(s, 5.08) then
		Audio.play("Land", 0.6, 1.2)
		Audio.play("Stomp", 0.8, 1.2)
		Fx.shake(0.42)
		D.quake(s, spot.X, spot.Z, 220, 16, "9fb6ff")
	end
	if t > 5.1 and t < 5.55 and D.every(s, 0.05, dt) then
		Fx.burst("Smoke", s.At * (spot + V(math.random(-24, 24), 5, 20)), 2, "9fb6ff")
	end
	if D.at(s, 6.5) then
		Audio.play("BigRoar", 1.35, 1)
		Fx.shake(0.4)
		for _, side in { -1, 1 } do
			Fx.burst("Flare", s.Giant:eye(side), 1, "ffd84a")
		end
	end
	D.wake(s, if fly > 0.3 then { s.Giant:tip(), s.Giant:eye(1), s.Giant:eye(-1) } else nil, { "9fb6ff", "ffe27a", "ffe27a" })
	D.panel(s, "Moonface", if t < 5 then V(at(MOON, t) - 70, 455, -900) else nil, 430, 0, "fff6da")
	for index, part in s.Extra do
		part.CFrame = s.At * s.Slabs[index]
	end
	D.wash("0a0e24", D.span(t, 7.12, 7.34))
	local spin = -PI * D.span(t, 3.2, 4.9)
	local duck = D.span(t, 3.1, 3.5) * (1 - D.span(t, 4.6, 5))
	D.stand(s, 0, -0.5 * duck, 0, spin, 0.16 * duck, Pose.brace(s.Clock), false)
	D.tint(nil, 0.06, 0.14, 0)
end

return {
	Name = "MoonWolf", Theme = "Night", Size = 6.6, Tone = "ffe9a0", Mist = "fff3d0", Colors = { "ffe9a0", "9fb6ff", "ffffff", "c7a8ff" }, Grab = "Howl",
	Long = 10.7, From = 6.4, Title = 5.3, Cam = cam, Play = play, Slow = { { 3.9, 4.4, 0.5 }, { 9.85, 10.2, 0.45 } }, Cuts = { PACK },
	Scatter = {
		{ Names = { "Pine" }, Count = 34, Near = 330, Far = 640, Size = { 2, 3.4 }, Seed = 18 },
		{ Names = { "MoonRock", "MoonCrystal", "DarkRock" }, Count = 16, Near = 60, Far = 260, Size = { 1.4, 2.8 }, Seed = 8, Lane = 130 },
	},
	Setup = function(s: any)
		s.Slabs, s.Pack = {}, {}
		for index = 1, if s.Low then 2 else 3 do
			local wolf = D.giant(s, "MoonWolf", 6.6 * SIDES[index][3])
			wolf:ink(Color3.fromRGB(14, 18, 48), Color3.fromRGB(255, 226, 120))
			wolf:face("Mad")
			wolf:hide()
			s.Pack[index] = wolf
		end
		for _, row in {
			{ V(210, 92, 100), V(-30, 46, -270), 0 }, { V(130, 70, 96), V(-150, 35, -276), 0.2 }, { V(120, 44, 90), V(-236, 22, -280), 0.4 }, { V(110, 56, 90), V(106, 28, -276), -0.2 }, { V(230, 26, 74), V(-40, 13, -222), 0.06 }, { V(110, 12, 60), V(-10, 6, -178), -0.1 },
			{ V(200, 5, 96), V(-30, 92.4, -269), 0 }, { V(124, 5, 92), V(-150, 70.4, -275), 0.2 }, { V(104, 5, 86), V(106, 56.4, -275), -0.2 },
		} do
			table.insert(s.Slabs, CFrame.new(row[2] :: Vector3) * CFrame.Angles(0, row[3] :: number, 0))
			D.solid(s, row[1] :: Vector3, if (row[1] :: Vector3).Y == 5 then "6a78c8" else "2c3780")
		end
	end,
} :: D.Film
