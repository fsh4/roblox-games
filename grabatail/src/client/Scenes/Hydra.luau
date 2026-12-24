--!strict
local client = script.Parent.Parent
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Track = require(script.Parent.Track)

local V = Vector3.new
local at = Track.at

local SIZE = 4.6
local HEADS = {
	{ 2.5, 0.85, 0.1, 1 }, { 3.1, -0.85, 0.05, 0.96 }, { 3.55, 0.42, 0.42, 0.9 }, { 3.9, -0.42, 0.44, 0.92 }, { 4.2, 1.3, 0.3, 0.86 }, { 4.45, -1.3, 0.28, 0.84 },
}
local PATH = Track.new({ { 0, V(0, 0, -60) }, { 5.6, V(0, 0, -60), V(0, 0, 0) }, { 6.6, V(-30, 0, 40), V(-50, 0, 150) }, { 8, V(20, 0, 290), V(30, 0, 90) }, { 9, V(30, 0, 330) }, { 14, V(30, 0, 330) } })
local cam = Track.cam({
	{ 0, V(4, 40, 86), V(0, 0, -12) }, { 1.9, V(-6, 52, 62) }, { 2.7, V(10, 58, 92) }, { 3.6, V(-20, 74, 132) }, { 4.9, V(0, 62, 214) }, { 5.8, V(-46, 34, 250) }, { 7, V(-96, 26, 300) }, { 8.2, V(-130, 60, 440) },
	{ 9.3, V(8, 96, 520) }, { 11.2, V(36, 100, 500) }, { 12.4, V(30, 78, 512) }, { 13.8, V(30, 118, 458) },
}, {
	{ 0, V(0, 52, -40) }, { 1.9, V(0, 98, -50) }, { 2.7, V(0, 104, -60) }, { 3.6, V(0, 96, -60) }, { 4.9, V(0, 88, -60) }, { 5.8, V(0, 84, -40) }, { 7, V(-10, 80, 90) }, { 8.2, V(20, 84, 300) },
	{ 9.3, V(30, 104, 320) }, { 11.2, V(30, 118, 330) }, { 12.4, V(30, 146, 330) }, { 13.8, V(30, 122, 330) },
}, { { 0, 66 }, { 1.9, 58 }, { 3, 74 }, { 4.9, 72 }, { 7, 88 }, { 9.3, 66 }, { 11.2, 58 }, { 12.4, 76 }, { 13.8, 98 } }, { { 0, 0 }, { 2, -0.05 }, { 3.6, 0.07 }, { 5, 0 }, { 7, 0.14 }, { 9.3, 0 }, { 13.8, 0 } })

local function neck(t: number, seed: number, wide: number, back: number): any
	local a = t * 1.7 + seed * 1.9
	return {
		Neck = V(-0.12 + back + math.sin(a) * 0.12, -wide * 0.5 + math.sin(a * 0.7) * 0.1, -wide * 0.62 + math.cos(a * 0.9) * 0.08),
		Head = V(-0.06 - back * 0.7 + math.sin(a - 0.8) * 0.14, math.sin(a * 0.7 - 0.8) * 0.2 + wide * 0.35, wide * 0.5),
		Jaw = V(-0.1, 0, 0),
	}
end

local function play(s: any, t: number, dt: number)
	local spot = at(PATH, t)
	local flow = Track.flow(PATH, t)
	local fast = flow.Magnitude
	s.Trot = (s.Trot or 0) + dt * (1 + fast * 0.062)
	local shape: any = Gait.mix(Gait.stand(t, 1.2), Gait.gallop(s.Trot, 0.72), math.clamp(fast / 90, 0, 1))
	local own = neck(t, 0, 0, 0)
	local together = D.span(t, 4.85, 5.05) * (1 - D.span(t, 5.7, 6)) + D.span(t, 11.55, 11.8) * (1 - D.span(t, 12.9, 13.2)) * 0.95
	local lunge = D.span(t, 13.1, 13.7)
	local gaze = D.span(t, 10.3, 10.42) * (1 - D.span(t, 11.3, 11.6))
	local sky = D.span(t, 11.5, 11.9) * (1 - D.span(t, 12.8, 13.1))
	for key, turn in own do
		shape[key] = turn
	end
	shape.Head += V(sky * 0.7 - lunge * 0.5, 0, 0)
	shape.Neck += V(sky * 0.22 - lunge * 0.75, 0, 0)
	shape.Jaw = V(-0.1 - 0.75 * together - 0.95 * lunge - 0.5 * D.hump((t - 1.5) / 0.9), 0, 0)
	shape.WingR, shape.WingL = V(-0.3, 0, -0.28 + math.sin(t * 2) * 0.06), V(-0.3, 0, 0.28 - math.sin(t * 2) * 0.06)
	local turn = if fast > 12 then math.atan2(-flow.X, -flow.Z) else math.pi
	s.Yaw = if s.Yaw then s.Yaw + (((turn - s.Yaw + math.pi) % (math.pi * 2)) - math.pi) * (1 - math.exp(-7 * dt)) else math.pi
	local veil = 1 - D.span(t, 4.6, 4.95)
	s.Giant:face("Mad")
	s.Giant:ink(if veil > 0.5 and t < 1.35 then Color3.fromRGB(10, 26, 20) else nil, Color3.fromRGB(230, 255, 110))
	D.act(s, spot.X, spot.Y, spot.Z, s.Yaw, shape, dt, 0)
	if fast > 40 then
		D.step(s, s.Trot, math.pi, "7ab08a", "Stomp", 1, 0.36)
	end
	local body = s.Giant.At.Body
	local perch = CFrame.new((s.Giant.Pivots.Neck - s.Giant.Pivots.Body) * SIZE)
	for index, row in HEADS do
		local head = s.Heads[index]
		local k = D.out((t - row[1]) / 0.42)
		if t > row[1] - 0.02 then
			local pose = neck(t * (1 + index * 0.04), index, row[2], row[3])
			local pop = D.hump((t - row[1]) / 0.7)
			local snap = if fast > 50 then math.max(0, math.sin(t * 6 + index * 1.1)) else 0
			pose.Neck += V(-1.5 * (1 - k) - 0.45 * pop - snap * 0.5 + sky * 0.2 - lunge * (0.7 + index % 3 * 0.1), 0, 0)
			pose.Head += V(-0.4 * (1 - k) + 0.3 * pop + snap * 0.3 + sky * 0.7 - lunge * 0.4, 0, 0)
			pose.Jaw = V(-0.1 - 0.8 * pop - 0.75 * together - snap * 0.6 - 0.9 * lunge, 0, 0)
			if t > 8.9 and t < 11.6 then
				local fuss = D.span(t, 8.9, 9.2) * (1 - gaze)
				local mate = if index % 2 == 0 then 1 else -1
				local hit = math.max(0, math.sin((t - 8.9) * 9 + math.floor((index - 1) / 2) * 0.9))
				pose.Neck += V(0, mate * hit * 0.42 * fuss, mate * hit * 0.3 * fuss)
				pose.Head += V(0, mate * hit * 0.6 * fuss, 0)
				pose.Jaw = V(-0.1 - hit * 0.6 * fuss, 0, 0)
				pose.Neck = pose.Neck:Lerp(V(-0.1 + row[3] * 0.8, -row[2] * 0.42, -row[2] * 0.6), gaze)
				pose.Head = pose.Head:Lerp(V(-0.02 - row[3] * 0.6, row[2] * 0.42, row[2] * 0.58), gaze)
			end
			head:act(body * perch * CFrame.new(row[2] * 2.6 * SIZE, -1.4 * SIZE * math.abs(row[2]), (0.6 + row[3] * 3) * SIZE), pose, dt)
			head:face(if gaze > 0.5 then "Open" else "Mad")
			if D.at(s, row[1]) then
				local where = head:spot("Neck", V(0, 8, 0))
				D.chunks(s, D.near(s, where), 10, 4, 50, 40, 10, { "5fae7a", "a8f07a", "ffffff" })
				Fx.burst("Shock", where, 1, "c8ff9a")
				Audio.play(if index % 2 == 0 then "Growl" else "Hiss", 0.78 + index * 0.09, 1)
				Fx.shake(0.26)
			end
		end
	end
	if gaze > 0.5 then
		s.Giant:face("Open")
	end
	s.Hand = D.hang(s, if fast > 20 then -flow.Unit + V(0, 0.15, 0) else V(math.sin(t * 2) * 0.5, -1, -0.4), s.Clock)
	D.wake(s, if fast > 40 then { s.Hand } else nil, { "a8f07a" })
	if D.at(s, 1.35) then
		Fx.shake(0.2)
		Audio.play("Croc", 0.8, 0.9)
	end
	if D.at(s, 4.9) then
		D.impact(s)
		Audio.play("BigRoar", 0.86, 1.1)
		Audio.play("DragonRoar", 1.15, 0.8)
		Fx.burst("Shock", s.At * V(0, 110, -20), 4, "c8ff9a")
		D.chunks(s, V(0, 20, 0), 30, 6, 80, 90, 60, { "5fae7a", "a8f07a", "ffffff" })
	end
	if t > 4.9 and t < 5.7 then
		Fx.shake(0.32)
	end
	if t > 8.95 and t < 10.2 then
		local bonk = math.floor((t - 8.9) * 9 / (math.pi * 2) + 0.75)
		if s.Bonk ~= bonk then
			s.Bonk = bonk
			Audio.play("Snap", 1.1 + bonk % 3 * 0.12, 0.8)
			Fx.burst("Star", s.At * V(30 + (bonk % 3 - 1) * 60, 150, 370), 10, "ffe27a")
			Fx.shake(0.16)
		end
	end
	if D.at(s, 10.42) then
		Audio.play("Shine", 0.8, 0.6)
	end
	if D.at(s, 11.75) then
		D.impact(s)
		Audio.play("Flames", 0.8, 1.2)
		Audio.play("BigRoar", 1.05, 0.9)
	end
	if sky > 0.6 then
		Fx.shake(0.24)
		s.Heat = (s.Heat or 0) - dt
		if s.Heat <= 0 then
			s.Heat = 0.05
			for index, head in s.Mouths do
				local mouth = head:spot("Jaw", V(0, 1, -5))
				Fx.burst("Flame", mouth, 2, if index % 2 == 0 then "8aff5a" else "d8ff6a", s.At:VectorToWorldSpace(V((index % 2 - 0.5) * 0.5, 1, 0.3)).Unit)
			end
		end
	end
	if D.at(s, 13.62) then
		Audio.play("Snap", 0.55, 1.4)
	end
	if t < 5.4 and D.every(s, 0.1, dt) then
		Fx.burst("Mist", s.At * V(math.random(-110, 110), math.random(4, 26), math.random(-60, 60)), 2, "a8dcb8")
	end
	D.lines(math.clamp(fast / 170, 0, 1) * 0.7 + lunge)
	D.wash("06140e", D.span(t, 13.6, 13.78))
	D.tint(Color3.fromRGB(228, 255, 226), 0.12, 0.14, 0)
end

local function setup(s: any)
	s.Heads = {}
	for index, row in HEADS do
		s.Heads[index] = D.giant(s, "Hydra", SIZE * row[4], "Neck")
	end
	s.Mouths = { s.Giant, table.unpack(s.Heads) }
end

return {
	Name = "Hydra", Theme = "Swamp", Size = SIZE, Tone = "8aff5a", Mist = "4a9a6a", Colors = { "8aff5a", "ffffff", "2aa06a", "d8ff6a" }, Grab = "Growl",
	Long = 13.8, From = 8.4, Title = 5, Cam = cam, Play = play, Setup = setup, Slow = { { 4.7, 5, 0.45 } },
	Cues = { { 0.1, "Deep", 0.8, 1 }, { 1.5, "Growl", 0.8, 0.9 }, { 4.2, "Riser", 1.3, 0.8 }, { 5.9, "Sweep", 0.8, 0.9 }, { 8.8, "Growl", 1.3, 0.6 }, { 13.1, "BigRoar", 1.1, 1.2 } },
	Scatter = {
		{ Names = { "GiantTree", "JungleTree", "FernTree" }, Count = 26, Near = 330, Far = 620, Size = { 1.8, 3.4 }, Seed = 31, Lane = 150 },
		{ Names = { "Fern", "DarkFern", "Reed", "MossRock" }, Count = 40, Near = 90, Far = 330, Size = { 2, 4 }, Seed = 14, Lane = 70 },
	},
} :: D.Film
