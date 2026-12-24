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

local GATES, GAP, OPEN, ROOF = 9, 62, 3, 126
local FANS = { "Fan1", "Fan9", "Fan2", "Fan8", "Fan3", "Fan7", "Fan4", "Fan6" }
local LEAN = { Fan1 = 1, Fan2 = 0.78, Fan3 = 0.52, Fan4 = 0.27, Fan6 = -0.27, Fan7 = -0.52, Fan8 = -0.78, Fan9 = -1 }
local PATH = Track.new({
	{ 0, V(0, 0, -470) }, { 5.1, V(0, 0, -470), V(0, 0, 0) }, { 5.8, V(0, 0, -340), V(0, 0, 250) }, { 7.3, V(0, 0, 150), V(-40, 0, 230) }, { 7.9, V(-60, 10, 260), V(-130, 150, 60) }, { 9.4, V(-190, 214, 230), V(-60, 30, -110) }, { 10.7, V(-150, ROOF, 60), V(0, 0, 0) }, { 13.4, V(-150, ROOF, 60) },
})
local SPREAD = Track.new({ { 5, 1 }, { 5.8, 0.42 }, { 7.6, 0.5 }, { 8.6, 0.9 }, { 10.7, 0.6 }, { 11.4, 1.15 }, { 13.4, 1 } })
local cam = Track.cam({
	{ 0, V(0, 16, 330), V(0, 0, -200) }, { 1.6, V(7, 20, 10), V(0, 0, -210) }, { 2.8, V(-8, 22, -286) }, { 4.9, V(0, 40, -300) }, { 5.7, V(14, 24, -190), V(0, 0, 230) }, { 7.2, V(46, 30, 290) }, { 8, V(60, 34, 380) }, { 9.4, V(60, 120, 440) }, { 10.7, V(-40, 190, 260) }, { 12, V(-122, 186, 234) }, { 13.4, V(-150, 214, 176) },
}, {
	{ 0, V(0, 40, 0) }, { 1.6, V(0, 44, -400) }, { 2.8, V(0, 66, -470) }, { 4.9, V(0, 76, -470) }, { 5.7, V(0, 62, -350) }, { 7.2, V(-10, 60, 130) }, { 8, V(-70, 120, 240) }, { 9.4, V(-170, 236, 190) }, { 10.7, V(-150, 200, 60) }, { 12, V(-150, 214, 56) }, { 13.4, V(-150, 214, 50) },
}, { { 0, 88 }, { 1.6, 80 }, { 2.8, 60 }, { 4.9, 66 }, { 6.2, 86 }, { 8, 78 }, { 9.4, 56 }, { 10.7, 70 }, { 12.4, 58 }, { 13.4, 72 } }, { { 0, 0.18 }, { 1.2, -0.12 }, { 2.8, 0 }, { 5.6, 0.1 }, { 7.4, -0.1 }, { 9.4, 0.06 }, { 10.8, 0 } })

local function fan(shape: any, t: number, k: number, run: number)
	for key, lean in LEAN do
		local wave = math.sin(t * 2.4 + lean * 3.1) * 0.12
		local open = k * (if run > 0 then 1 else 0)
		shape[key] = V((1 - k) * -0.2 + wave * 0.6 - run * 0.42, 0, lean * 1.5 * (1 - open * 0) * (k - 1) * 0.72 + wave)
	end
	shape.Tail = V(math.sin(t * 2.4) * 0.1 - run * 0.42, math.sin(t * 1.7) * 0.12, 0)
end

local function play(s: any, t: number, dt: number)
	local spot = at(PATH, t)
	local flow = Track.flow(PATH, t)
	local fast = (flow * V(1, 0, 1)).Magnitude
	s.Run = (s.Run or 0) + dt * (2 + fast * 0.05)
	local shape: any
	local air = D.hump((t - 7.7) / 2.9)
	if t < 5.2 then
		shape = Gait.stand(t, 0.8)
		shape.Head = V(-0.1 + 0.2 * D.span(t, 4.7, 5), math.sin(t * 0.9) * 0.06, 0)
	elseif t < 7.6 then
		shape = Gait.gallop(s.Run, 0.95)
	elseif t < 10.7 then
		shape = Gait.mix(Gait.gallop(s.Run, 0.9), Gait.leap(Gait.stand(t, 1), math.clamp((t - 7.7) / 2.9, 0, 1)), D.span(t, 7.6, 8))
	else
		shape = Gait.stand(t, 1)
		Gait.roar(shape, D.hump((t - 11.4) / 1.1), t)
		shape.Head += V(0.1, 0, math.sin(t * 1.3) * 0.12)
	end
	fan(shape, t, at(SPREAD, t), math.clamp(fast / 200, 0, 1) * (1 - air * 0.6))
	for index, key in FANS do
		if t < OPEN + index * 0.2 + 0.3 then
			local k = D.out((t - OPEN - index * 0.2) / 0.34)
			local lean = LEAN[key]
			shape[key] = (shape[key] :: Vector3):Lerp(V(0.35, 0, -lean * 1.5), 1 - k)
			s.Hide[key] = k <= 0
		else
			s.Hide[key] = false
		end
	end
	local yaw = if t < 5 then math.pi - 0.8 elseif t < 5.3 then math.pi elseif t < 10.4 then math.atan2(-flow.X, -flow.Z) else math.pi + 0.05
	s.Yaw = if s.Yaw then s.Yaw + (((yaw - s.Yaw + math.pi) % (math.pi * 2)) - math.pi) * (1 - math.exp(-8 * dt)) else yaw
	local ink = t < OPEN + 1.85
	s.Giant:face(if t < 2.5 then "Shut" elseif t > 12.5 and t < 12.7 then "Shut" elseif t < 11 then "Mad" else "Open")
	s.Giant:ink(if ink then Color3.fromRGB(24, 8, 34) else nil, Color3.fromRGB(120, 220, 255))
	s.Giant:rim(if ink then Color3.fromRGB(110, 210, 255) elseif air > 0.5 then Color3.fromRGB(255, 240, 200) else nil)
	D.act(s, spot.X, spot.Y, spot.Z, s.Yaw, shape, dt)
	for key, gone in s.Hide do
		if gone then
			for _, bone in s.Giant.Bones do
				if bone.Name == key then
					Mover.put(bone.Part, CFrame.new(0, -4000, 0))
				end
			end
		end
	end
	s.Hand = D.hang(s, if fast > 30 then -flow.Unit + V(0, 0.1, 0) else V(math.sin(t * 2) * 0.5, -1, -0.2), s.Clock)
	D.wake(s, if t > 5.3 and t < 10.6 then { s.Hand, s.Giant:spot("Fan2", V(8, 4, 3)), s.Giant:spot("Fan8", V(-8, 4, 3)), s.Giant:spot("Fan4", V(2, 9, 3)) } else nil, { "ffffff", "6ad8ff", "6ad8ff", "ffb05a" })
	for index, fire in s.Fires do
		local gate = math.ceil(index / 2)
		local side = if index % 2 == 0 then 1 else -1
		local born = 0.1 + (GATES - gate) * 0.2
		local on = D.span(t, born, born + 0.2)
		local z = -282 + (gate - 1) * GAP
		local base = V(side * 34, 14 + math.sin(t * 3 + index) * 3, z)
		if t > 7.6 then
			local a = t * 2.2 + index / #s.Fires * math.pi * 2
			local k = D.span(t, 7.6, 9)
			base = base:Lerp(spot + V(math.cos(a) * 96, 70 + math.sin(a * 2 + index) * 26, math.sin(a) * 96), k)
		end
		fire.CFrame = if on > 0 and (t < 11.4 or base.Z < 70) then s.At * CFrame.new(base) else CFrame.new(0, -4000, 0)
		fire.Size = Vector3.one * (6 + math.sin(t * 9 + index * 2) * 1.6) * math.max(on, 0.05)
		if D.at(s, born) then
			Fx.burst("Flame", s.At * base, 5, "6ad8ff", Vector3.yAxis)
			if side > 0 then
				Audio.play("Flames", 1.3 + gate * 0.05, 0.35)
			end
		end
	end
	for index in FANS do
		if D.at(s, OPEN + index * 0.2) then
			local lean = LEAN[FANS[index]]
			local tip = s.Giant:spot("Body", V(-lean * 9, 10 - math.abs(lean) * 5, 7))
			Audio.play("Shine", 0.8 + index * 0.09, 0.9)
			Fx.burst("Flame", tip, 5, "6ad8ff", Vector3.yAxis)
			Fx.burst("Twinkle", tip, 6, "c8f4ff")
			Fx.shake(0.12 + index * 0.012)
		end
	end
	if D.at(s, OPEN + 1.85) then
		D.impact(s)
		Audio.play("Boomer", 1.15, 0.9)
		Audio.play("Harp", 1, 0.9)
		Fx.burst("Shock", s.At * V(0, 70, -440), 3, "8ae0ff")
		for index = 0, 11 do
			local a = index / 12 * math.pi * 2
			Fx.burst("Flame", s.At * V(math.cos(a) * 60, 6, -470 + math.sin(a) * 60), 6, "6ad8ff", Vector3.yAxis)
		end
		D.chunks(s, V(0, 60, -460), 30, 4, 60, 80, 20, { "6ad8ff", "ffffff", "ff9a4a" })
	end
	if t > 5.3 and t < 7.6 then
		D.step(s, s.Run, math.pi, "c8a0d0", "Stomp", 1.25, 0.26)
	end
	if D.at(s, 7.75) then
		Audio.play("Sweep", 0.8, 1)
		D.quake(s, -50, 240, 170, 12, "d8b0e0", nil, 1)
	end
	if D.at(s, 10.62) then
		D.impact(s)
		Audio.play("Stomp", 0.9, 1)
		Fx.burst("Smoke", s.At * V(-150, ROOF + 4, 90), 16, "d8b0e0")
		D.chunks(s, V(-150, ROOF, 100), 18, 4, 40, 50, 24, { "c03a3a", "ffd84a", "f0e0d0" })
	end
	if t > 11.2 and D.every(s, 0.07, dt) then
		local a = math.pi + math.random() * math.pi
		Fx.burst("Flame", s.At * V(-150 + math.cos(a) * 74, ROOF + 4, 60 + math.sin(a) * 74), 3, "6ad8ff", Vector3.yAxis)
	end
	s.Moon.CFrame = D.look(s, V(-470, 330, -10):Lerp(V(-200, 256, -210), D.span(t, 9.5, 11.4)), (cam(t))) * CFrame.Angles(0, math.pi / 2, 0)
	s.Halo.CFrame = s.Moon.CFrame * CFrame.new(3, 0, 0)
	D.lines(D.hump(t / 1.9) * 0.6 + D.hump((t - 5.5) / 2) * 0.5)
	D.tint(Color3.fromRGB(250, 236, 255), 0.14, 0.14, 0)
end

local function setup(s: any)
	s.Hide, s.Fires = {}, {}
	for index = 1, GATES * 2 do
		s.Fires[index] = D.ball(s, 6, "7ae4ff", Enum.Material.Neon)
	end
	local function disc(size: number, color: string, clear: number): Part
		local part = D.part(Enum.PartType.Cylinder, Enum.Material.Neon, color)
		part.Size = V(2, size, size)
		part.Transparency = clear
		table.insert(s.Extra, part)
		return part
	end
	s.Moon, s.Halo = disc(330, "ffeec8", 0), disc(390, "ffd8a0", 0.7)
end

local PROPS: { D.Prop } = { { Name = "Shrine", X = -150, Z = 60, Size = 3, Yaw = math.pi }, { Name = "LionStatue", X = -70, Z = 150, Size = 2.4, Yaw = math.pi }, { Name = "LionStatue", X = 74, Z = 150, Size = 2.4, Yaw = math.pi } }
for index = 1, GATES do
	table.insert(PROPS, { Name = "Torii", X = 0, Z = -282 + (index - 1) * GAP, Size = 3 })
	for side = -1, 1, 2 do
		table.insert(PROPS, { Name = if index % 3 == 0 then "StoneLantern" elseif index % 2 == 0 then "MapleRed" else "MapleGold", X = side * (86 + index % 2 * 14), Z = -270 + (index - 1) * GAP, Size = 2.6, Yaw = index * 1.3 })
	end
end

return {
	Name = "Kitsune", Theme = "Shrine", Size = 6, Tone = "8ae0ff", Mist = "f0c8ff", Colors = { "8ae0ff", "ffffff", "ff8a4a", "ffd84a" }, Grab = "Harp",
	Long = 13.4, From = 7.4, Title = 5, Cam = cam, Play = play, Setup = setup, Props = PROPS, Slow = { { 4.75, 4.95, 0.45 }, { 8.9, 9.7, 0.42 } },
	Cues = { { 0.1, "Sweep", 0.7, 0.9 }, { 2.4, "Deep", 1.1, 0.8 }, { 5.3, "Sweep", 0.9, 1 }, { 8, "Glory", 1.1, 0.7 }, { 11.4, "Howl", 1.5, 0.7 }, { 12.5, "Shine", 1.3, 0.8 } },
	Scatter = { { Names = { "MapleRed", "MapleGold", "StoneLantern" }, Count = 34, Near = 380, Far = 640, Size = { 3, 6 }, Seed = 17, Lane = 130 } },
} :: D.Film
