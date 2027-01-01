--!strict
local client = script.Parent.Parent
local Cosmos = require(client.Cosmos)
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Mover = require(client.Mover)
local Pose = require(client.Pose)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Fable = require(script.Parent.Fable)
local Glow = require(script.Parent.Glow)
local Track = require(script.Parent.Track)

local V, C, R = Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi
local at, TOP, GONE = Track.at, Fable.Top, Fable.Gone
local INK = Color3.fromHex("0d0a26")
local SOFT = { "Billow", "Puff", "Lump", "Cloud" }
local CANDY = { "ff6fa8", "ffc93a", "4fd8d0", "a07bff", "ff9a4a" }

local Tales: { [string]: D.Film } = {}

local function ring(names: { string }, count: number, near: number, far: number, small: number, big: number, seed: number): { D.Scatter }
	return { { Names = names, Count = count, Near = near, Far = far, Size = { small, big }, Seed = seed, Lane = 130, Rear = true } }
end

local function spring(k: number): number
	if k <= 0 then
		return 0
	end
	return if k >= 1 then 1 else 1 - math.exp(-5.5 * k) * math.cos(k * 9.5)
end

local function puff(s: any, key: string, spot: Vector3, size: number, spin: number, color: string, clear: number)
	Glow.quad(key, s.At * spot, size, size, spin, { Image = SOFT[#key % #SOFT + 1], Color = color, Clear = clear, Bright = 1, Soft = true })
end

local function boom(s: any, key: string, spot: Vector3, age: number, wide: number, color: string)
	if age < 0 or age > 0.75 then
		return
	end
	local grow = D.out(age / 0.3)
	local gone = math.clamp((age - 0.12) / 0.6, 0, 1)
	Glow.quad(key, s.At * spot, wide * grow, wide * grow, age * 0.6, { Image = "Crown", Color = color, Clear = 0.15 + gone * 0.85, Bright = 1.4 })
	Glow.quad(key .. "Core", s.At * spot, wide * 0.4 * (1 - gone * 0.6), wide * 0.4 * (1 - gone * 0.6), 0.4, { Image = "Spike", Color = "ffffff", Clear = math.clamp(age / 0.28, 0, 1), Bright = 1.8, Front = 2 })
	Glow.quad(key .. "Hue", s.At * spot, wide * 1.1, wide * 1.1, 0, { Image = "Glow", Color = color, Clear = 0.7 + gone * 0.3, Bright = 1 })
end

local MOON = TOP + V(0, 26, -340)
local PEEK, TOSS, FLING, BOW = 0.85, 1.55, 2.95, 3.65
local MEYE = Track.new({ { 0, V(-34, -52, 150) }, { 1.4, V(-16, -8, 138) }, { 2.9, V(20, 6, 122) }, { 3.5, V(4, 10, 104) }, { 4.7, V(0, 16, 92) } })
local MAIM = Track.new({ { 0, V(0, -40, -340) }, { 1.4, V(0, 14, -340) }, { 3.4, V(0, 22, -340) }, { 4.7, V(0, 16, -340) } })
local BALLS = 5

Tales.MoonJester = Fable.film({
	Name = "MoonJester", Theme = "Circus", Kit = "Jest", Size = 6, Tone = "b58cff", Colors = CANDY, Enter = "Jump", Voice = "Chimes", Call = "Harp", Pitch = 1.1, Trip = { Calm = 0.22 } :: any,
	Scatter = ring({ "StoryMoon", "StoryPinwheel", "StoryPinwheel2", "StoryCastle" }, 22, 300, 560, 5, 9, 31),
}, {
	Long = 4.7, Theme = "Heart", Slow = { { FLING + 0.34, FLING + 0.62, 0.4 } },
	Cues = { { 0, "Harp", 0.8, 0.5 }, { PEEK, "Swish", 1.1, 0.7 }, { TOSS, "Winder", 1.1, 0.5 }, { FLING, "Sweep", 1.3, 0.8 }, { BOW, "Riser", 1.5, 0.8 } },
	Cam = function(t: number, s: any): (Vector3, Vector3, number, number)
		local shake = s.Kick * math.sin(t * 47) * 0.8
		return TOP + at(MEYE, t) + V(shake, shake * 0.5, 0), TOP + at(MAIM, t), 58 - 8 * D.span(t, 0.4, 2.6), 0.05 * math.sin(t * 0.9)
	end,
	Play = function(s: any, t: number, dt: number)
		local rise = D.out(t / 1.3)
		local moon = MOON + V(0, -190 * (1 - rise), 0)
		local glee = D.span(t, FLING + 0.3, FLING + 0.5)
		local size = 300 * (1 + 0.05 * s.Kick)
		Glow.quad("Halo", s.At * (moon - V(0, 0, 30)), 760, 760, 0, { Image = "Glow", Color = "8a6cff", Clear = 0.5, Bright = 1.2 })
		Glow.quad("Rim", s.At * (moon - V(0, 0, 20)), 470, 470, 0, { Image = "Glow", Color = "ffe6b0", Clear = 0.25, Bright = 1.2 })
		Glow.quad("Rays", s.At * (moon - V(0, 0, 40)), 1150, 1150, t * 0.12, { Image = "Rays", Color = "b89cff", Clear = 0.72 - glee * 0.25, Bright = 1.2 })
		D.card(s, "Moon", "Moon", D.face(s, moon, 0.1), size, 0, "fff4d6")
		for index = 1, 22 do
			local back = index % 2 == 0
			local z = if back then -300 + index * 2 else -200 + index * 9
			local x = ((index * 97 + t * (if back then 7 else -11)) % 620) - 310
			local low = (if back then -112 else -96) + math.sin(index * 2.1) * 16 - (if back then 0 else 26)
			local lit = math.clamp(1 - math.abs(x) / 260, 0, 1) * rise
			local tone = if back then Color3.fromHex("3c3088"):Lerp(Color3.fromHex("d9b8ff"), lit * 0.75) else Color3.fromHex("17123e"):Lerp(Color3.fromHex("54409c"), lit * 0.6)
			Glow.quad("Bank" .. index, s.At * (TOP + V(x, low, z)), 170 + index % 4 * 34, 130 + index % 3 * 26, math.sin(index) * 0.5, { Image = SOFT[index % 3 + 1], Color = tone:ToHex(), Clear = 0.04, Bright = 1, Soft = true })
		end
		local hand = TOP + at(MEYE, t) + V(-31 + 4 * math.sin(t * 0.8), 2 + 4 * D.out(t / 1.6) + math.sin(t * 2.2) * 1.5, -84)
		Glow.quad("Star", s.At * (hand + V(0, 7, 0)), 24, 24, math.sin(t * 2) * 0.2, { Image = "Star", Color = "fff3c4", Clear = 0, Bright = 2 })
		D.card(s, "Wish", "FilmStar", D.face(s, hand + V(0, 7, 0), math.sin(t * 2) * 0.2), 12, 0)
		D.cling(s, s.At * hand, V(math.sin(t * 2) * 0.1, 1, 0.1), t)
		local high = s.R
		local up = spring((t - PEEK) / 0.9)
		local leap = D.ease((t - BOW - 0.3) / 0.72)
		if t < PEEK then
			s.Giant:hide()
		else
			s.Giant:ink(INK, Color3.fromHex("ffe27a"))
			local turn = (1 - D.out((t - PEEK) / 0.6)) * PI * 2
			local sway = math.sin(t * 7.4)
			local shape = Gait.stand(t)
			local wind = D.hump((t - FLING + 0.34) / 0.4)
			local bow = D.hump((t - BOW) / 0.5)
			Gait.add(shape, "Head", V(-0.2 - wind * 0.4 - bow * 0.5, sway * 0.18, sway * 0.16))
			Gait.add(shape, "Body", V(bow * -0.4 + wind * 0.2, 0, sway * 0.06))
			Gait.add(shape, "Tail", V(0, sway * 0.5, 0))
			shape.LegFR, shape.LegFL = V(0.9 + sway * 0.45, 0, 0), V(0.9 - sway * 0.45, 0, 0)
			local spot = TOP + V(sway * 5, -84 + (up - 1) * high * 1.2 - wind * 8 + math.abs(sway) * 5, -300)
			spot = spot:Lerp(TOP + V(0, -0.52 * high, -20), leap) + V(0, D.hump(leap) * 46, 0)
			s.Giant:act(s.At * C(spot) * R(0, PI, 0) * R(0, turn, 0), shape, dt)
		end
		for index = 1, BALLS do
			local color = CANDY[index]
			local thrown = (t - FLING) / 0.5
			local out = (index - 3) / 2
			local goal = TOP + V(out * 190, 150 - math.abs(out) * 46, -230)
			local seen = D.out((t - TOSS - index * 0.06) / 0.25)
			local p = (t * 0.72 + index / BALLS) % 1
			local side = if p < 0.5 then p * 2 else 2 - p * 2
			local spot = TOP + V((side - 0.5) * 128, -10 + (if p < 0.5 then 4 * side * (1 - side) * 128 else -10 * math.sin(side * PI)), -262)
			if thrown > 0 then
				local from: Vector3 = s.Juggle and s.Juggle[index] or spot
				spot = from:Lerp(goal, D.out(thrown)) + V(0, D.hump(thrown) * 40, 0)
			else
				s.Juggle = s.Juggle or {}
				s.Juggle[index] = spot
			end
			local lit = 1 - math.clamp((thrown - 1) * 20, 0, 1)
			if seen * lit > 0 then
				local wide = 30 * seen * (1 + 0.5 * D.hump(thrown))
				Glow.quad("Orb" .. index, s.At * spot, wide * 2.1, wide * 2.1, 0, { Image = "Glow", Color = color, Clear = 0.5, Bright = 1.2 })
				D.card(s, "Ball" .. index, "Moon", D.face(s, spot + V(0, 0, 2), t * 3 + index), wide, 0, color)
			else
				D.card(s, "Ball" .. index, "Moon", C(spot), 0, 1)
			end
			boom(s, "Pop" .. index, goal, t - FLING - 0.5 - index % 3 * 0.12, 165, color)
			if D.at(s, TOSS + index * 0.14) then
				Audio.play("Tink", 0.9 + index * 0.12, 0.5)
			end
			if D.at(s, FLING + 0.5 + index % 3 * 0.12) then
				D.chunks(s, goal, 12, 5, 30, 60, 10, { color, "ffffff" })
				Audio.play("Burst", 0.9 + index * 0.08, 0.45)
			end
		end
		if D.at(s, FLING + 0.5) then
			s.Kick = 1
			Audio.play("Glory", 1.3, 0.6)
		end
		D.wash("0c0a24", D.span(t, BOW + 0.62, 4.62))
		D.tint(nil, 0.1, 0.12, 0)
	end,
})

local DIAL = TOP + V(0, 0, -430)
local TICKS = { 1.55, 1.95, 2.3, 2.6, 2.84, 3.03, 3.18, 3.3 }
local NOON, CRACK, CEND = 3.3, 3.78, 4.55
local CEYE = Track.new({ { 0, V(90, 130, 190) }, { 0.9, V(-46, 30, 60) }, { 1.6, V(0, 0, -60) }, { NOON, V(0, 6, -118) }, { CRACK, V(0, 4, -126) }, { CEND, V(0, 0, -400) } })
local CAIM = Track.new({ { 0, V(-30, 30, -200) }, { 0.9, V(16, 6, -300) }, { 1.6, V(0, 0, -430) }, { CEND, V(0, 0, -520) } })
local COGS = {
	{ -150, 88, -70, 190, 1 }, { 160, -70, -120, 230, -1 }, { -128, -104, -210, 170, -1 }, { 138, 118, -230, 200, 1 }, { -250, 10, -330, 260, 1 }, { 262, 30, -350, 240, -1 },
	{ -96, 190, -380, 150, -1 }, { 100, -196, -380, 160, 1 }, { -210, -190, -470, 300, -1 }, { 224, 210, -480, 320, 1 }, { 0, 300, -520, 260, -1 }, { 10, -290, -500, 260, 1 },
}

local function tock(t: number): (number, number)
	local count, age = 0, 9
	for index, when in TICKS do
		if t >= when then
			count, age = index, t - when
		end
	end
	return count, age
end

Tales.Clockoo = Fable.film({
	Name = "Clockoo", Theme = "Clockwork", Kit = "Clock", Size = 6, Tone = "ffb83a", Colors = { "ffb83a", "ff6a5a", "7ad84a", "fff3d2" }, Enter = "Jump", Voice = "Chimes", Call = "Coo", Pitch = 0.9, Trip = { Calm = 0.22 } :: any,
	Scatter = ring({ "StoryBooks", "StoryQuill", "StoryCastle", "StoryPinwheel" }, 24, 300, 580, 5, 9, 21),
}, {
	Long = CEND, Theme = "Star",
	Cues = { { 0, "Sweep", 0.8, 0.7 }, { 0.1, "Winder", 0.7, 0.8 }, { 0.7, "Winder", 0.8, 0.6 }, { NOON, "Gong", 1.1, 0.7 }, { CRACK, "IceBreak", 0.9, 0.7 }, { CRACK, "Riser", 1.6, 0.8 } },
	Setup = function(s: any)
		s.Long, s.Short = {}, {}
		for index = 1, 9 do
			s.Long[index] = D.solid(s, V(if index == 9 then 9 else 13, 15, 8), if index > 6 then "ffc93a" else "2b2450")
		end
		for index = 1, 6 do
			s.Short[index] = D.solid(s, V(16, 14, 8), if index > 4 then "e2483f" else "2b2450")
		end
		s.Hub = D.ball(s, 26, "ffc93a")
	end,
	Cam = function(t: number, s: any): (Vector3, Vector3, number, number)
		local shake = s.Kick * math.sin(t * 51) * 1.2
		return TOP + at(CEYE, t) + V(shake, shake * 0.6, 0), TOP + at(CAIM, t), 62 - 6 * D.span(t, 1.4, NOON) + 20 * D.span(t, CRACK, CEND), 0.5 * (1 - D.out(t / 1.5)) - s.Kick * 0.01
	end,
	Play = function(s: any, t: number, dt: number)
		local count, age = tock(t)
		local held = t >= NOON and t < CRACK
		local open = D.span(t, CRACK, CEND)
		local step = count - 1 + spring(age / 0.3)
		local wheel = if count == 0 then t * 1.1 else 1.7 + step * 0.42 + math.max(0, t - CRACK) * 4
		Glow.quad("Deep", s.At * (DIAL - V(0, 0, 190)), 1900, 1900, 0, { Image = "Glow", Color = "6a2c5c", Clear = 0.15, Bright = 1, Soft = true })
		Glow.quad("Warm", s.At * (DIAL - V(0, 0, 60)), 900, 900, 0, { Image = "Glow", Color = "ff9a3c", Clear = 0.42 - open * 0.3, Bright = 1.2 })
		Glow.quad("Shine", s.At * (DIAL - V(0, 0, 50)), 1150, 1150, wheel * 0.25, { Image = "Rays", Color = "ffd27a", Clear = 0.62 - open * 0.4, Bright = 1.3 })
		for index, row in COGS do
			local far = math.clamp(-row[3] / 520, 0, 1)
			local tone = Color3.fromHex("fff0d0"):Lerp(Color3.fromHex("8a4a78"), far * 0.8)
			local push = 1 + open * 1.3
			D.card(s, "Cog" .. index, "FilmGear", C(TOP + V(row[1] * push, row[2] * push, row[3])) * R(0, PI, 0) * R(0, 0, wheel * row[5] * 200 / row[4] + index), row[4], 0, tone:ToHex())
		end
		for index = 1, 4 do
			local x = -330 + index * 130
			Glow.strip("Shaft" .. index, s.At * (TOP + V(x - 120, 300, -300)), s.At * (TOP + V(x + 130, -280, -190)), 60 + index % 2 * 50, { Image = "Veil", Color = "ffd08a", Clear = 0.72 + 0.06 * math.sin(t * 2 + index), Bright = 1, Taper = 0.25 }, 130)
		end
		local pulse = math.exp(-age * 7)
		local size = 350 * (1 + 0.035 * pulse)
		Glow.quad("Back", s.At * (DIAL - V(0, 0, 8)), size * 1.28, size * 1.28, 0, { Image = "Glow", Color = "ffe6a8", Clear = 0.3, Bright = 1.3 })
		D.card(s, "Dial", "FilmDial", C(DIAL) * R(0, PI, 0), size, 0, "ecd6b8")
		for index = 1, count do
			local a = (index + 4) * PI / 6
			local late = index == count
			local wide = if late then 50 + 60 * pulse else 50
			D.card(s, "Hour" .. index, "FilmStar", C(DIAL + V(math.sin(a) * 0.318 * size, math.cos(a) * 0.318 * size, 9)) * R(0, PI, 0), wide, 0, "ffb0a0")
		end
		if count > 0 then
			local out = D.out(age / 0.45)
			Glow.quad("Ring", s.At * (DIAL + V(0, 0, 5)), size * (0.5 + out * 0.95), size * (0.5 + out * 0.95), 0, { Image = "Halo", Color = "ffd45a", Clear = 0.1 + out * 0.9, Bright = 1.8 })
		end
		local turn = (step + 4) * PI / 6
		local face = s.At * C(DIAL + V(0, 0, 14))
		for index, part in s.Long do
			Mover.put(part, if open > 0.5 then GONE else face * R(0, 0, -turn) * C(0, index * 15 - 8, 0))
		end
		for index, part in s.Short do
			Mover.put(part, if open > 0.5 then GONE else face * C(0, 0, 9) * R(0, 0, -turn / 12 + (1 - math.min(step / 8, 1)) * 0.9) * C(0, index * 14 - 7, 0))
		end
		Mover.put(s.Hub, if open > 0.5 then GONE else face * C(0, 0, 8))
		local spin = if count == 0 or t > CRACK then t * 1.6 else 2.5 + step * 0.55
		D.rider(s, s.At * C(TOP + at(CEYE, t) + V(-9 + 3 * math.sin(spin), -8 + 2 * math.cos(spin), -36)) * R(-0.5, 0.3 + spin * 0.2, spin * 0.7), Pose.flail(if held then NOON else t), false)
		if D.tick(s, "Dust", 0.05, if held then 0 else dt) then
			Fx.burst("Twinkle", s.At * (TOP + V(math.random(-150, 150), math.random(-100, 100), -300 + math.random(0, 160))), 2, "ffe2a0")
		end
		for index, when in TICKS do
			if D.at(s, when) then
				s.Kick = 0.25 + index * 0.06
				Audio.play(if index % 2 == 0 then "Tink" else "Knock", 0.9 + index * 0.05, 0.75)
			end
		end
		if open > 0 then
			Glow.quad("Crack", s.At * (DIAL + V(0, 0, 26)), 330 + open * 260, 330 + open * 260, 0.3, { Image = "Crack", Color = "fff3c4", Clear = 0, Bright = 2.2 })
			Glow.quad("Burst", s.At * (DIAL + V(0, 0, 30)), 90 + open * open * 900, 90 + open * open * 900, 0, { Image = "Glow", Color = "ffdc90", Clear = 0.25, Bright = 1.5 })
		end
		if D.at(s, CRACK) then
			s.Kick = 1
			D.chunks(s, DIAL + V(0, 0, 20), 34, 11, 60, 160, 90, { "fff6dc", "ffc22e", "b58cf0" })
		end
		D.wash("ffe0a0", D.span(t, CEND - 0.28, CEND - 0.02) * 1.05)
		D.tint(nil, if held then -0.75 else 0.14, if held then 0.25 else 0.12, 0)
	end,
})

local LAMPS = { { -78, -50, 0.35 }, { 128, -125, 0.75 }, { -196, -210, 1.1 }, { 236, -290, 1.4 } }
local NEST = V(0, 158, -380)
local UNFOLD, FLAP1, FLAP2, LEND = 2.35, 3.1, 3.6, 4.6
local LEYE = Track.new({ { 0, V(-10, 15, 92) }, { 1.2, V(6, 12, 78) }, { 2.4, V(0, 9, 68) }, { LEND, V(0, 8, 46) } })
local LAIM = Track.new({ { 0, V(-4, 22, -60) }, { 1.2, V(4, 60, -230) }, { 2.2, V(0, 112, -380) }, { LEND, V(0, 118, -380) } })

Tales.LampMoth = Fable.film({
	Name = "LampMoth", Theme = "Lantern", Kit = "Lamp", Size = 6.4, Tone = "ffb04a", Colors = { "ffb04a", "39d6d6", "ffe9a0", "8a4aa0" }, Enter = "Fly", Voice = "Shine", Call = "Chimes", Pitch = 0.8, Trip = { Calm = 0.22 } :: any,
	Scatter = ring({ "StoryLamp", "StoryQuill", "StoryBooks" }, 20, 300, 560, 2.6, 5, 7),
}, {
	Long = LEND, Theme = "Hush",
	Cues = { { 0, "Hum", 0.8, 0.3 }, { 1.5, "Harp", 0.9, 0.6 }, { UNFOLD, "Deep", 1.1, 0.8 }, { UNFOLD + 0.1, "Shine", 0.7, 0.7 }, { FLAP1, "Swish", 0.6, 1 }, { FLAP2, "Swish", 0.55, 1 }, { FLAP2 + 0.3, "Riser", 1.7, 0.7 } },
	Setup = function(s: any)
		Cosmos.swap("Hush")
		Cosmos.floor(s.At)
		for index, row in LAMPS do
			s.Toys[index] = D.extra(s, "StoryLamp", row[1], 0, row[2], 1.15, if row[1] < 0 then 0 else PI)
		end
	end,
	Cam = function(t: number, s: any): (Vector3, Vector3, number, number)
		local shake = s.Kick * math.sin(t * 41) * 0.5
		return at(LEYE, t) + V(shake, shake, 0), at(LAIM, t), 58 + 5 * D.span(t, UNFOLD, 3) - s.Kick * 2, 0
	end,
	Play = function(s: any, t: number, dt: number)
		local lit, out1, out2 = 0, D.span(t, FLAP1 + 0.1, FLAP1 + 0.24), D.span(t, FLAP2 + 0.1, FLAP2 + 0.24)
		for index, row in LAMPS do
			local age = t - row[3]
			local flick = if age < 0 then 0 elseif age < 0.07 then 0.8 elseif age < 0.13 then 0.15 else 1
			local k = flick * (1 - (if index <= 2 then out2 else out1))
			lit += k
			local side = if row[1] < 0 then 1 else -1
			local foot = V(row[1] + side * 22, 0.6, row[2])
			local bulb = foot + V(-side * 3, 48, 2)
			Glow.strip("Cone" .. index, s.At * bulb, s.At * foot, 74, { Image = "Cone", Color = "ffd48a", Clear = 1 - 0.55 * k, Bright = 1.2, Taper = 0.06 })
			Glow.quad("Bulb" .. index, s.At * bulb, 30, 30, 0, { Image = "Glow", Color = "ffe2a0", Clear = 1 - 0.7 * k, Bright = 1.2, Front = 8 })
			Glow.quad("Bloom" .. index, s.At * bulb, 110, 110, 0, { Image = "Glow", Color = "ff8a2c", Clear = 1 - 0.28 * k, Bright = 1 })
			D.card(s, "Pool" .. index, "Glow", C(foot) * R(PI / 2, 0, 0), 150, 1 - 0.75 * k, "ffc870")
			D.card(s, "Spot" .. index, "Glow", C(foot + V(0, 0.2, 0)) * R(PI / 2, 0, 0), 82, 1 - 0.85 * k, "fff0c8")
			if D.at(s, row[3]) then
				Audio.play("Knock", 1.3 + index * 0.1, 0.8)
				Audio.play("Tink", 0.7 + index * 0.1, 0.45)
			end
		end
		s.Lit = (s.Lit or 0) + (lit / 4 - (s.Lit or 0)) * (1 - math.exp(-9 * dt))
		local nest = D.span(t, 1.3, 2.3) * (1 - out2)
		local unfold = spring((t - UNFOLD) / 0.9)
		local beat = D.hump((t - FLAP1 + 0.12) / 0.34) + D.hump((t - FLAP2 + 0.12) / 0.34)
		Glow.quad("Dusk", s.At * (NEST - V(0, 0, 90)), 900, 900, 0, { Image = "Glow", Color = "5a2f7c", Clear = 1 - 0.6 * D.span(t, 1.2, 2.6), Bright = 1 })
		Glow.quad("Sun", s.At * (NEST - V(0, 0, 30)), 560 + beat * 110, 560 + beat * 110, 0, { Image = "Glow", Color = "e0702c", Clear = 1 - 0.5 * nest, Bright = 1 })
		Glow.quad("SunRay", s.At * (NEST - V(0, 0, 34)), 640, 640, t * 0.2, { Image = "Rays", Color = "ffb050", Clear = 1 - 0.34 * nest * unfold, Bright = 1 })
		local gone = D.span(t, LEND - 0.22, LEND - 0.06)
		if unfold > 0 then
			local dim = 1 - 0.55 * out2
			local tone = Color3.new(dim, dim * (1 - 0.1 * out2), dim):ToHex()
			local open = (1 - unfold) * 1.4 + beat * 0.85
			for _, side in { -1, 1 } do
				local hinge = C(NEST + V(0, 4 + beat * 12, 0)) * R(0, side * open, 0)
				D.card(s, "Wing" .. side, if side > 0 then "FilmWingR" else "FilmWingL", hinge * C(side * 150, 0, 0) * R(0, PI, 0), 300, math.max(0, gone), tone)
				for row, spot in { V(176, 75, 26), V(109, -84, 26) } do
					local eye = s.At * (hinge * V(side * spot.X * 1.1, spot.Y, spot.Z))
					local wide = (if row == 1 then 130 else 90) * unfold * (1 + 0.15 * math.sin(t * 5 + row))
					Glow.quad("Gaze" .. row .. side, eye, wide, wide, 0, { Image = "Glow", Color = "39e0e0", Clear = 0.78 - 0.4 * out2 + gone, Bright = 1.2 })
					Glow.quad("Glint" .. row .. side, eye, wide * 0.7, wide * 0.7, 0, { Image = "Cross", Color = "e8ffff", Clear = 0.75 - 0.65 * out2 + gone, Bright = 1.6, Front = 2 })
				end
			end
		end
		local core = 1 + math.sin(t * 9) * 0.06
		Glow.quad("Core", s.At * (NEST + V(0, 0, 8)), 84 * nest * core, 84 * nest * core, 0, { Image = "Glow", Color = "ffdc90", Clear = 0.3, Bright = 1.4, Front = 3 })
		for index = 1, 18 do
			local born = LAMPS[(index - 1) % 4 + 1]
			local lag = t - born[3] - 0.15 - index * 0.03
			if lag > 0 and out2 < 1 then
				local k = D.ease(lag / (1.9 - born[3] * 0.55))
				local a = index * 2.4 + t * (2.4 + index % 3)
				local wide = 16 + 46 * k + 10 * math.sin(t * 3 + index)
				local from = V(born[1] * 0.5, 30, born[2])
				local spot = from:Lerp(NEST + V(0, 0, 14), k) + V(math.cos(a) * wide, math.sin(a * 1.3) * wide * 0.6, 0)
				local flap = 0.35 + 0.65 * math.abs(math.sin(t * 17 + index))
				for side = -1, 1, 2 do
					Glow.quad("Mote" .. index .. side, s.At * (spot + V(side * 2.6 * flap, 0, 0)), 6.5 * flap, 9, side * -0.5, { Image = "Glow", Color = if index % 3 == 0 then "9ff5f0" else "ffdf94", Clear = 0.05 + out2, Bright = 2 })
				end
			end
		end
		for index, when in { FLAP1, FLAP2 } do
			local age = t - when - 0.06
			if age > 0 and age < 0.9 then
				for part = 1, 7 do
					local a = (part - 4) * 0.42
					local far = 60 + D.out(age / 0.9) * 250
					puff(s, "Gust" .. index .. part, NEST + V(math.sin(a) * far * 1.2, -70 - part % 2 * 16, 20 + math.cos(a) * far * 0.8), 70 + age * 90, part + age, "a07848", 0.45 + age * 0.62)
				end
				Glow.quad("Wave" .. index, s.At * (NEST + V(0, 0, 20)), 200 + age * 700, 200 + age * 700, 0, { Image = "Hoop", Color = "ffd48a", Clear = 0.3 + age * 0.8, Bright = 1.5 })
			end
			if D.at(s, when) then
				s.Kick = 1
				Audio.play("Boomer", 1.2, 0.45)
			end
		end
		s.Giant:hide()
		local lean = 0.3 * beat
		D.stand(s, 0, 0, 10, 0, lean, if t > UNFOLD then Pose.brace(t) else Pose.ready(t, math.sin(t * 1.4) * 0.5))
		D.card(s, "Self", "Glow", C(0, 0.5, 0) * R(PI / 2, 0, 0), 46, 0.45 + 0.2 * s.Lit, "ffcf8a")
		D.wash("05040f", D.span(t, LEND - 0.1, LEND - 0.01))
		D.tint(nil, 0.08, 0.14, -0.05 * (1 - s.Lit))
	end,
})

local BEADS, WALL = 108, TOP + V(0, 0, -150)
local DRAWN = {
	{ "FilmSun", -124, 62, 96, 0.55, "ffb04a" }, { "FilmHeart", 118, 66, 84, 0.95, "ff7fb4" }, { "FilmFish", -122, -56, 92, 1.3, "4fe0d8" }, { "FilmFlower", 122, -54, 90, 1.62, "b88cff" },
}
local SPIN, SUCK, OEND = 1.8, 3.3, 4.6
local DOODLES = { "FilmStar", "FilmSun", "FilmHeart", "FilmFlower", "FilmFish" }
local RAINBOW = { "ff5f7e", "ff9a3c", "ffd83a", "5fe08a", "4fc8ff", "a07bff" }

local function coil(k: number): Vector3
	local a = k * PI * 7
	local wide = 98 * (1 - k) + 9
	return V(math.cos(a) * wide, math.sin(a) * wide * 0.92, 0)
end

local PATH: { Vector3 } = { V(-210, 130, 0) }
for _, row in DRAWN do
	table.insert(PATH, V(row[2] :: number, row[3] :: number, 0))
end

Tales.Oddle = Fable.film({
	Name = "Oddle", Theme = "Doodle", Kit = "Crayon", Size = 6, Tone = "ff8fc6", Colors = RAINBOW, Enter = "Jump", Voice = "Toy1", Call = "Glory", Pitch = 0.8, Trip = { Calm = 0.22 } :: any,
	Scatter = ring({ "StoryPencils", "StoryCurl", "StoryHeart", "StoryRubber", "StoryPinwheel" }, 24, 290, 560, 4, 8, 15),
}, {
	Long = OEND, Theme = "Star",
	Cues = { { 0.05, "Swish", 1.2, 0.6 }, { SPIN, "Winder", 1, 0.6 }, { SPIN + 0.6, "Winder", 1.2, 0.6 }, { SUCK - 0.35, "Riser", 1.5, 0.8 }, { SUCK, "Suck", 1.1, 0.8 }, { OEND - 0.5, "Sweep", 1.4, 0.7 } },
	Setup = function(s: any)
		s.Sheet = {}
		for x = -2, 2 do
			for y = -1, 1 do
				table.insert(s.Sheet, { D.solid(s, V(258, 258, 6), if (x + y) % 2 == 0 then "322a7c" else "251f60"), V(x * 260, y * 260, -130) })
			end
		end
		s.Beads = {}
		for index = 1, BEADS do
			s.Beads[index] = D.solid(s, V(12, 12, 9), RAINBOW[index // 6 % #RAINBOW + 1], Enum.Material.Neon)
		end
	end,
	Cam = function(t: number, s: any): (Vector3, Vector3, number, number)
		local pull = D.ease((t - SUCK) / (OEND - SUCK))
		local eye = V(30 * math.sin(t * 0.8), 10 + 10 * math.cos(t * 0.7), 130 - 20 * D.span(t, 0, SUCK)):Lerp(V(0, 0, -60), pull * pull)
		return TOP + eye + V(s.Kick * math.sin(t * 50), 0, 0), WALL, 62 + 20 * pull, pull * pull * 1.6
	end,
	Play = function(s: any, t: number, dt: number)
		local boil = math.floor(t * 9)
		local function jig(key: number, much: number): Vector3
			return V(math.noise(key * 1.7, boil * 3.3) * much, math.noise(key * 2.9, boil * 4.1 + 7) * much, 0)
		end
		for _, row in s.Sheet do
			Mover.put(row[1], s.At * C(WALL + row[2]))
		end
		for index = 1, 9 do
			local spot = V((index * 173 % 760) - 380, (index * 97 % 420) - 210, -124)
			D.card(s, "Chalk" .. index, DOODLES[index % #DOODLES + 1], C(WALL + spot + jig(index + 20, 3)) * R(0, PI, 0) * R(0, 0, index * 1.3), 90 + index % 3 * 34, 0.1, "4a40a4")
		end
		local pull = math.clamp((t - SUCK) / (OEND - SUCK), 0, 1)
		local k = math.clamp((t - SPIN) / (SUCK - SPIN - 0.1), 0, 1)
		local tip: Vector3 = Vector3.zero
		if t < SPIN then
			for index, row in DRAWN do
				local before = if index == 1 then 0.05 else DRAWN[index - 1][5] :: number
				if t >= before then
					local u = D.ease((t - before) / ((row[5] :: number) - before))
					local a = u * PI * 6
					tip = PATH[index]:Lerp(PATH[index + 1], math.min(u * 2.2, 1)) + V(math.cos(a), math.sin(a), 0) * 30 * D.hump(u)
				end
			end
			if t > DRAWN[4][5] :: number then
				tip = PATH[5]:Lerp(coil(0), D.ease((t - 1.62) / 0.18))
			end
		else
			tip = coil(k)
		end
		tip += jig(1, 5)
		local hue = if t < SPIN then "ffe6b0" else RAINBOW[math.floor(k * BEADS) // 6 % #RAINBOW + 1]
		Glow.quad("Lamp", s.At * (WALL + tip + V(0, 0, 4)), 330, 330, 0, { Image = "Glow", Color = "8a7cff", Clear = 0.62 + pull * 0.4, Bright = 1.1 })
		Glow.quad("Tip", s.At * (WALL + tip + V(0, 0, 10)), 74, 74, 0, { Image = "Glow", Color = hue, Clear = 0.15 + pull, Bright = 2 })
		Glow.quad("Nib", s.At * (WALL + tip + V(0, 0, 14)), 66, 66, boil * 0.7, { Image = "Spike", Color = "ffffff", Clear = 0.15 + pull * 2, Bright = 2 })
		local lean = -0.62 + math.sin(t * 26) * 0.05
		local off = D.span(t, SUCK - 0.1, SUCK + 0.25)
		local root = C(WALL + tip + V(off * 260, off * 190, 24)) * R(0, 0, lean)
		D.card(s, "Pen", "FilmPen", root * C(0, 92, 0) * R(0, PI, 0), if off < 1 then 196 else 0, 0)
		for index, row in DRAWN do
			local born = (row[5] :: number) - 0.12
			local age = t - born
			local grow = spring(age / 0.5)
			local a = pull * pull * 7 + index
			local home = V(row[2] :: number, row[3] :: number, 0)
			local far = home.Magnitude * (1 - pull) ^ 1.4
			local base = math.atan2(home.Y, home.X) + pull * pull * 5
			local spot = if pull > 0 then V(math.cos(base) * far, math.sin(base) * far, 0) else home
			local hop = math.abs(math.sin(age * 6)) * 9 * (1 - pull)
			local size = (row[4] :: number) * grow * (1 - pull) ^ 0.7
			Glow.quad("Aura" .. index, s.At * (WALL + spot + V(0, hop, 2)), size * 2, size * 2, 0, { Image = "Glow", Color = row[6] :: string, Clear = 0.6, Bright = 1.2 })
			D.card(s, "Doodle" .. index, row[1] :: string, C(WALL + spot + V(0, hop, 6) + jig(index + 4, 4)) * R(0, PI, 0) * R(0, 0, math.sin(age * 6 + index) * 0.14 + (if pull > 0 then a * pull else 0)), if age > 0 then size else 0, 0)
			if D.at(s, born) then
				s.Kick = 0.5
				Audio.play("Arcade1", 0.9 + index * 0.1, 0.45)
				D.chunks(s, WALL + home + V(0, 0, 10), 14, 5, 46, 60, 12, { row[6] :: string, "ffffff" })
			end
			boom(s, "Dab" .. index, WALL + home + V(0, 0, 3), age, 170, row[6] :: string)
		end
		local whirl = pull * pull * 9 + D.span(t, SUCK - 0.2, SUCK) * 0.2
		for index, part in s.Beads do
			local q = index / BEADS
			local age = (k - q) * (SUCK - SPIN)
			if t < SPIN or age < 0 then
				Mover.put(part, GONE)
			else
				local spot = coil(q)
				local turn = CFrame.Angles(0, 0, -whirl)
				local wide = 1 + pull * 0.5 + 0.12 * math.sin(t * 11 - index * 0.35)
				local size = 13 * spring(age / 0.25) * (1 + pull * 0.6)
				part.Size = V(size, size, 9)
				Mover.put(part, s.At * C(WALL) * turn * C(spot * wide + jig(index, 3.4) + V(0, 0, 5 + pull * 20 * (1 - q))) * R(0, 0, index + boil * 0.3))
			end
		end
		if t > SPIN then
			local seen = D.span(t, SPIN + 0.4, SUCK)
			Glow.quad("Mouth", s.At * (WALL + V(0, 0, 3)), 250 + pull * 260, 250 + pull * 260, whirl * 1.3 + t, { Image = "Vortex", Color = "ff9be0", Clear = 1 - 0.6 * seen, Bright = 1.5 })
			Glow.quad("Throat", s.At * (WALL + V(0, 0, 8)), 50 + 60 * seen + pull * pull * 620, 50 + 60 * seen + pull * pull * 620, 0, { Image = "Glow", Color = "fff6e0", Clear = 0.95 - 0.85 * math.max(seen * 0.5, pull), Bright = 2, Front = 4 })
		end
		if pull <= 0 then
			local hold = root * V(0, 62, 12)
			D.cling(s, s.At * hold, V(-0.3 + math.sin(t * 8) * 0.3, 1, 0), t)
		else
			local a = pull * 9
			local far = 74 * (1 - pull)
			D.rider(s, s.At * C(WALL + V(math.cos(a) * far, math.sin(a) * far, 46 - 30 * pull)) * R(t * 5, t * 3, a), Pose.flail(t), false)
		end
		if D.at(s, SUCK) then
			s.Kick = 1
		end
		if t > SPIN and t < SUCK and D.tick(s, "Scrape", 0.13, dt) then
			Audio.play("Tink", 0.8 + k * 0.9, 0.35)
		end
		D.wash("fff0fa", D.span(t, OEND - 0.25, OEND - 0.02) * 1.05)
		D.tint(nil, 0.16, 0.12, 0)
	end,
})

local BOOK = TOP + V(0, -70, -210)
local OPEN, SPLASH, STAND, UEND = 0.55, 2.35, 2.95, 5.3
local UEYE = Track.new({ { 0, V(-70, 96, 96) }, { 1.5, V(-26, 60, 74) }, { 2.7, V(34, 24, 66) }, { 3.9, V(0, 6, 84) }, { 4.5, V(0, 16, 70) }, { UEND, V(0, 20, -96) } })
local UAIM = Track.new({ { 0, V(0, -74, -210) }, { 1.5, V(0, -30, -210) }, { 2.7, V(0, 10, -210) }, { 3.9, V(0, 26, -210) }, { UEND, V(0, 30, -230) } })
local LEAVES = 20

Tales.Unwritten = Fable.film({
	Name = "Unwritten", Theme = "Epilogue", Kit = "Quill", Size = 5, Tone = "ffe9a8", Colors = { "ffe9a8", "ff9be0", "7ad8ff", "b88cff", "ffffff" }, Enter = "Jump", Voice = "Harp", Call = "Glory", Pitch = 0.9, Trip = { Calm = 0.22 } :: any,
	Scatter = ring({ "StoryQuill", "StoryQuill2", "StoryBooks", "StoryCastle", "StoryInk" }, 26, 320, 600, 5, 9, 53),
}, {
	Long = UEND, Theme = "Heart", Slow = { { 3.95, 4.25, 0.45 } },
	Cues = { { 0, "Deep", 1.2, 0.5 }, { OPEN, "Page", 0.55, 1 }, { OPEN + 0.25, "Harp", 0.9, 0.7 }, { 1.3, "Page", 0.9, 0.7 }, { 1.7, "Page", 1.15, 0.6 }, { SPLASH, "Plunge", 1.3, 0.6 }, { STAND + 0.9, "Shine", 0.8, 0.9 }, { 4.4, "Riser", 1.5, 0.8 } },
	Setup = function(s: any)
		s.Book = {}
		for side = -1, 1, 2 do
			s.Book[side] = {
				{ D.solid(s, V(196, 10, 264), "3a2c9c"), C(side * 98, -19, 0) }, { D.solid(s, V(10, 12, 268), "ffc93a"), C(side * 192, -18, 0) },
				{ D.solid(s, V(196, 12, 10), "ffc93a"), C(side * 98, -18, 130) }, { D.solid(s, V(196, 12, 10), "ffc93a"), C(side * 98, -18, -130) },
				{ D.solid(s, V(176, 9, 244), "c4ab74"), C(side * 90, -9.5, 0) }, { D.solid(s, V(174, 9, 240), "e2cfa0"), C(side * 88, -3, 0) },
			}
			for index = 1, 6 do
				table.insert(s.Book[side], { D.solid(s, V(if index % 3 == 0 then 84 else 136, 1, 7), if index == 1 then "ff8fc6" else "a99cd0"), C(side * (if index % 3 == 0 then 66 else 92), 1.8, 92 - index * 30) })
			end
		end
		s.Spine = D.solid(s, V(26, 12, 264), "2b2176")
	end,
	Cam = function(t: number, s: any): (Vector3, Vector3, number, number)
		local shake = s.Kick * math.sin(t * 45) * 0.9
		return TOP + at(UEYE, t) + V(shake, shake * 0.6, 0), TOP + at(UAIM, t), 64, 0.12 * math.sin(t * 0.8 + 2)
	end,
	Play = function(s: any, t: number, dt: number)
		local wide = spring((t - OPEN) / 1.3)
		local seen = D.span(t, OPEN + 0.1, OPEN + 0.9)
		local book = s.At * C(BOOK) * C(0, math.sin(t * 1.4) * 3, 0) * R(0.14, 0, 0)
		for side = -1, 1, 2 do
			local hinge = book * C(side * 4, 0, 0) * R(0, 0, side * (1 - wide) * 1.5)
			for _, row in s.Book[side] do
				Mover.put(row[1], hinge * row[2])
			end
		end
		Mover.put(s.Spine, book * C(0, -20, 0))
		local heart = BOOK + V(0, 10, 0)
		Glow.quad("Space", s.At * (BOOK + V(0, 90, -260)), 1250, 1250, t * 0.05, { Image = "Galaxy", Color = "a98bff", Clear = 0.72 - seen * 0.2, Bright = 1.1 })
		Glow.quad("Aura", s.At * (BOOK + V(0, 70, -130)), 700, 700, 0, { Image = "Glow", Color = "d8782c", Clear = 1 - 0.34 * seen, Bright = 1 })
		Glow.quad("Rays", s.At * (BOOK + V(0, 40, -120)), 980, 980, t * 0.16, { Image = "Rays", Color = "ffc060", Clear = 1 - 0.3 * seen, Bright = 1 })
		for index = 1, 9 do
			local x = (index - 5) * 34
			local high = (150 + (index * 37 % 90)) * seen * (1 + 0.1 * math.sin(t * 4 + index))
			Glow.strip("Light" .. index, s.At * (heart + V(x, -4, -30 + index % 3 * 20)), s.At * (heart + V(x * 1.7, high, -40)), 46, { Image = if index % 2 == 0 then "Aurora" else "Silk", Color = if index % 3 == 0 then "ff9be0" elseif index % 3 == 1 then "ffe9a8" else "a9d8ff", Clear = 0.62 + (1 - seen) * 0.38, Bright = 1.1, Speed = 0.5, Taper = 0.22 }, 78)
		end
		Glow.quad("Gutter", s.At * heart, 300 * seen, 90 * seen, 0, { Image = "Glow", Color = "ffdc90", Clear = 0.5, Bright = 1.2 })
		local burst = D.out((t - 4.35) / 0.8)
		for index = 1, LEAVES do
			local lag = t - OPEN - 0.35 - index * 0.085
			if lag > 0 then
				local k = math.min(lag / 2.6, 1)
				local a = index * 2.399 + lag * (1.9 - k * 0.5)
				local far = (40 + 130 * D.out(k)) * (1 + burst * 1.2)
				local high = -6 + 190 * D.out(k) * (0.35 + index % 5 * 0.17)
				local spot = BOOK + V(math.cos(a) * far, high, math.sin(a) * far * 0.7 * (if math.abs(math.cos(a)) < 0.62 and math.sin(a) > 0 then 0.1 else 1) - 40)
				local near = math.clamp((spot.Z - BOOK.Z) / 130, -1, 1)
				local tone = Color3.fromHex("9a84c8"):Lerp(Color3.fromHex("fffaf0"), 0.55 + near * 0.45)
				D.card(s, "Leaf" .. index, "FilmPage", D.face(s, spot, math.sin(lag * 2.3 + index) * 0.7) * R(math.sin(lag * 2.9 + index) * 0.6, math.sin(lag * 2.1 + index * 2) * 0.8, 0), 46 * math.min(lag * 3, 1), 0, tone:ToHex())
			else
				D.card(s, "Leaf" .. index, "FilmPage", C(BOOK), 0, 1)
			end
		end
		local age = t - SPLASH
		if age > 0 then
			local up = spring(age / 0.55) * (1 - D.span(t, STAND + 0.2, STAND + 0.9))
			D.card(s, "Ink", "FilmInk", D.face(s, BOOK + V(0, 62 * up + 4, 26)), 205 * up, 0, "ffffff")
			D.card(s, "InkBack", "FilmInk", D.face(s, BOOK + V(-12, 74 * up + 4, -24), 0.06), 262 * up, 0, "8a7cff")
			Glow.quad("InkRing", s.At * (heart + V(0, 30, 0)), 120 + D.out(age / 0.7) * 380, 120 + D.out(age / 0.7) * 380, 0, { Image = "Hoop", Color = "b8a8ff", Clear = 0.15 + age, Bright = 1.8 })
		end
		if t > SPLASH + 0.2 then
			local rise = D.out((t - SPLASH - 0.2) / 1)
			local spread = spring((t - STAND - 0.75) / 0.9)
			local raw = t < 4
			s.Giant:ink(if raw then Color3.fromHex("2b2176") else Color3.fromHex("fffaf0"), if raw then Color3.fromHex("ffe9a8") else Color3.fromHex("2b2176"))
			s.Giant:rim(Color3.fromHex("ffe9a8"))
			local shape = Gait.stand(t)
			local flap = math.sin(t * 6) * 0.12
			shape.WingR, shape.WingL = V(0, 0, -0.9 + 1.5 * spread + flap), V(0, 0, 0.9 - 1.5 * spread - flap)
			Gait.add(shape, "Head", V(-0.5 * (1 - spread) + 0.18 * spread, 0, 0))
			local high = s.R * 0.92
			s.Giant:act(s.At * C(BOOK + V(0, (rise - 1) * high * 1.1 + spread * 12, 4)) * R(0, PI, 0), shape, dt)
			Glow.quad("Crest", s.At * (BOOK + V(0, high * 0.62, -36)), 330 * spread, 330 * spread, t * 0.3, { Image = "Seal", Color = "ffd070", Clear = 0.35, Bright = 1.2 })
			Glow.quad("Crown", s.At * (BOOK + V(0, high * 0.62, -44)), 400 * spread, 400 * spread, 0, { Image = "Glow", Color = "b85ad8", Clear = 0.65, Bright = 1 })
		else
			s.Giant:hide()
		end
		boom(s, "Dawn", BOOK + V(0, 84, 30), t - 4, 250, "ffc860")
		local a = 2.2 + t * 0.9
		local seat = BOOK + V(math.cos(a) * 96, 34 + 70 * D.out(t / 3), 60 + math.sin(a) * 20)
		if t > OPEN + 0.5 then
			D.card(s, "Raft", "FilmPage", D.face(s, seat + V(0, 12, -2), math.sin(t * 2) * 0.25), 34, 0)
			D.cling(s, s.At * (seat + V(0, 1, 0)), V(math.sin(t * 2) * 0.2, 1, 0), t)
		else
			D.rider(s, s.At * C(TOP + at(UEYE, t) + V(4, -22, -30)) * R(-0.5, 0, t), Pose.flail(t), false)
		end
		if D.at(s, SPLASH) then
			s.Kick = 0.8
			D.chunks(s, heart, 30, 8, 110, 90, 30, { "4a3fa8", "a79cff", "241d62" })
		end
		if D.at(s, 4) then
			s.Kick = 1
			Audio.play("Glory", 1.1, 0.8)
			D.chunks(s, BOOK + V(0, 84, 20), 30, 6, 70, 110, 40, s.Colors)
		end
		if t > OPEN and D.tick(s, "Spark", 0.06, dt) then
			Fx.burst("Twinkle", s.At * (heart + V(math.random(-110, 110), math.random(0, 120), math.random(-40, 40))), 2, if math.random() < 0.5 then "ffe9a8" else "ffffff", Vector3.yAxis)
		end
		D.wash("fff6e0", D.span(t, UEND - 0.3, UEND - 0.02) * 1.05)
		D.tint(nil, 0.12, 0.12, 0)
	end,
})

return Tales
