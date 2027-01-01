--!strict
local client = script.Parent.Parent
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Glow = require(script.Parent.Glow)
local Strokes = require(script.Parent.Strokes)

local V, C = Vector3.new, CFrame.new
local PI = math.pi
local moment, pop, out = Strokes.moment, Strokes.pop, Strokes.out
local CANDY = { "ff6fa8", "ffc93a", "4fd8d0", "a07bff", "ff9a4a" }
local RAINBOW = { "ff5f7e", "ff9a3c", "ffd83a", "5fe08a", "4fc8ff", "a07bff" }
local DOODLES = { "FilmStar", "FilmSun", "FilmHeart", "FilmFlower", "FilmFish" }

local TaleActs: { [string]: any } = {}

local function frame(s: any): (Vector3, Vector3)
	local eye = s.At:PointToObjectSpace(Strokes.camera(s))
	local away = V(-eye.X, 0, -eye.Z).Unit
	return away, V(-away.Z, 0, away.X)
end

local function wag(shape: any, t: number, wide: number, pace: number)
	Gait.add(shape, "Tail", V(math.sin(t * pace * 0.6) * wide * 0.4, math.sin(t * pace) * wide, 0))
end

local CATCH = 2.05
TaleActs.MoonJester = {
	Quiet = true,
	Shape = function(s: any, shape: any, t: number, w: number, _: number): Vector3?
		wag(shape, t, 0.5, 5)
		if w < 0 then
			return nil
		end
		local sway = math.sin(t * 6.2)
		local wind = D.hump((w - CATCH + 0.42) / 0.44)
		local up = D.hump((w - CATCH) / 0.7)
		local busy = D.span(w, 0.2, 0.5) * (1 - D.span(w, CATCH - 0.4, CATCH - 0.2))
		shape.LegFR, shape.LegFL = V((0.8 + sway * 0.5) * busy + 1.6 * up, 0, 0), V((0.8 - sway * 0.5) * busy + 1.6 * up, 0, 0)
		Gait.add(shape, "Body", V(0.18 * busy + 0.3 * up - 0.25 * wind, 0, sway * 0.07 * busy))
		Gait.add(shape, "Head", V(0.16 * busy + 0.3 * up - 0.3 * wind, sway * 0.16 * busy, sway * 0.14))
		return V(sway * 0.03 * s.R * busy, (up * 0.3 - wind * 0.06) * s.R, 0)
	end,
	Show = function(s: any, t: number, w: number, _: number, dt: number)
		local r = s.R
		local away, side = frame(s)
		local glee = D.out((w - CATCH) / 0.5)
		local moon = away * 0.6 * r + side * 0.08 * r + V(0, 0.92 * r, 0)
		local size = r * 1.5 * out(w / 0.7) * (1 + 0.06 * D.hump((w - CATCH) / 0.5))
		Glow.quad("MoonGlow", s.At * (moon + away * 0.1 * r), size * 1.6, size * 1.6, 0, { Image = "Glow", Color = "8a6cff", Clear = 0.65, Bright = 1 })
		D.card(s, "Moon", "Moon", D.face(s, moon, 0.12), size, 0, "f2dca4")
		for index, color in CANDY do
			local p = (t * 0.62 + index / #CANDY) % 1
			local x = if p < 0.5 then p * 2 else 2 - p * 2
			local spot = side * (x - 0.5) * 1.35 * r + V(0, (if p < 0.5 then 0.42 + 4 * x * (1 - x) * 1.05 else 0.4) * r, 0) - away * 0.42 * r
			local goal = side * (index - 3) * 0.55 * r + V(0, (1.55 - math.abs(index - 3) * 0.16) * r, 0) + away * 0.3 * r
			local throw = D.out((w - CATCH) / 0.5)
			if w < CATCH then
				s.Held = s.Held or {}
				s.Held[index] = spot
			elseif s.Held then
				spot = (s.Held[index] :: Vector3):Lerp(goal, throw)
			end
			local seen = D.out((w - 0.1 - index * 0.07) / 0.3)
			local there = w < CATCH + 0.5
			local wide = r * 0.2 * seen
			if there then
				Glow.quad("Orb" .. index, s.At * spot, wide * 2.1, wide * 2.1, 0, { Image = "Glow", Color = color, Clear = 0.5, Bright = 1.2 })
			end
			D.card(s, "Ball" .. index, "Moon", D.face(s, spot, t * 3 + index), if there then wide else 0, 0, color)
			pop(s, "Work" .. index, s.At * goal, w - CATCH - 0.5 - index % 3 * 0.1, r * 1.15, "Crown", color)
			if moment(s, t, w, CATCH + 0.5 + index % 3 * 0.1) then
				D.chunks(s, goal, 12, r * 0.035, r * 0.2, r * 0.5, r * 0.1, { color, "ffffff" })
				Audio.play("Burst", 0.85 + index * 0.09, 0.45)
			end
			if moment(s, t, w, 0.3 + index * 0.3) then
				Audio.play("Tink", 0.8 + index * 0.13, 0.5)
			end
		end
		for index = -1, 1, 2 do
			local foot = side * index * 1.05 * r
			local sweep = math.sin(t * 1.3 * index) * 0.25
			Glow.strip("Beam" .. index, s.At * (foot + side * sweep * r + V(0, 2.1 * r, 0) + away * 0.3 * r), s.At * foot, r * 0.62, { Image = "Veil", Color = if index > 0 then "ff8fc6" else "8fd8ff", Clear = 0.5, Bright = 1.1, Taper = 0.16 }, r * 0.08)
		end
		if moment(s, t, w, CATCH - 0.1) then
			Audio.play("Sweep", 1.3, 0.8)
		end
		if moment(s, t, w, CATCH + 0.5) then
			D.impact(s)
			s.Kick = 1
			Audio.play("Glory", 1.25, 0.8)
		end
		if glee > 0 and D.tick(s, "Jest", 0.06, dt) then
			Fx.burst("Confetti", s.At * (side * (math.random() - 0.5) * 2 * r + V(0, 1.3 * r, 0)), 3, CANDY[math.random(#CANDY)])
		end
	end,
}

local CHIME = { 0.25, 0.5, 0.75, 1, 1.25, 1.5, 1.72, 1.9 }
local STRIKE = 1.9
TaleActs.Clockoo = {
	Shape = function(s: any, shape: any, t: number, w: number, _: number): Vector3?
		if w < 0 then
			return nil
		end
		local beat = 0
		local even = 1
		for index, when in CHIME do
			if w >= when then
				beat, even = math.exp(-(w - when) * 8), if index % 2 == 0 then 1 else -1
			end
		end
		local coil = D.span(w, STRIKE - 0.5, STRIKE - 0.06) * (1 - D.span(w, STRIKE - 0.03, STRIKE + 0.05))
		local cry = D.out((w - STRIKE) / 0.12) * (1 - D.span(w, STRIKE + 0.9, STRIKE + 1.3))
		shape.Tail = V(0.1, even * 0.5 * (1 - beat) + even * 0.2, 0)
		Gait.add(shape, "Body", V(-0.18 * coil + 0.14 * cry, 0, even * 0.07 * (1 - beat)))
		Gait.add(shape, "Head", V(-0.35 * coil + 0.36 * cry, 0, even * 0.13 * (1 - beat * 0.5)))
		return V(0, (beat * 0.03 - coil * 0.05 + cry * 0.05) * s.R, (cry * 0.16 - coil * 0.1) * s.R)
	end,
	Show = function(s: any, t: number, w: number, _: number, dt: number)
		local r = s.R
		local away, side = frame(s)
		local count, age = 0, 9
		for index, when in CHIME do
			if w >= when then
				count, age = index, w - when
			end
		end
		local heart = away * 0.6 * r + V(0, 0.78 * r, 0)
		local size = r * 2.3 * out(w / 0.6) * (1 + 0.04 * math.exp(-age * 9))
		Glow.quad("DialGlow", s.At * (heart + away * 0.12 * r), size * 1.4, size * 1.4, 0, { Image = "Glow", Color = "ff8a3c", Clear = 0.65, Bright = 1 })
		D.card(s, "Dial", "FilmDial", D.face(s, heart), size, 0, "ecd6b8")
		local plane = D.face(s, heart) * CFrame.Angles(0, PI, 0)
		for index = 1, count do
			local a = (index + 4) * PI / 6
			local late = if index == count then math.exp(-age * 6) else 0
			local wide = r * (0.24 + 0.24 * late)
			D.card(s, "Hour" .. index, "FilmStar", plane * C(math.sin(a) * 0.32 * size, math.cos(a) * 0.32 * size, r * 0.03) * CFrame.Angles(0, PI, 0), wide, 0, "ffb0a0")
		end
		for index = 1, 6 do
			local flip = if index % 2 == 0 then 1 else -1
			local spot = away * (0.52 + index % 3 * 0.05) * r + side * flip * (0.95 + (index // 2) * 0.3) * r + V(0, (0.3 + index % 3 * 0.42) * r, 0)
			local turn = (count + math.min(age * 6, 1)) * 0.4 * flip
			D.card(s, "Cog" .. index, "FilmGear", D.face(s, spot, turn), r * (0.6 + index % 3 * 0.14) * out((w - index * 0.05) / 0.4), 0, if index > 3 then "d8a070" else "ffe6b8")
		end
		for index, when in CHIME do
			if moment(s, t, w, when) then
				Audio.play(if index % 2 == 0 then "Tink" else "Knock", 0.85 + index * 0.06, 0.7)
			end
		end
		if moment(s, t, w, STRIKE) then
			D.impact(s)
			s.Kick, s.Rumble = 1, 0.8
			Audio.play("Gong", 1.2, 0.7)
			Audio.play("Glory", 1.2, 0.7)
			D.chunks(s, V(0, 0.9 * r, 0.3 * r), 30, r * 0.045, r * 0.6, r * 0.9, r * 0.4, { "ffc22e", "fff6dc", "e2483f" })
		end
		local from, face = Strokes.mouth(s)
		for index = 1, 4 do
			local p = (w - STRIKE - index * 0.16) / 0.75
			if p > 0 and p < 1 then
				local wide = r * (0.3 + p * 1.9)
				Glow.quad("Cuckoo" .. index, from + face * p * 0.9 * r, wide, wide, index, { Image = if index % 2 == 0 then "Hoop" else "Halo", Color = if index % 2 == 0 then "fff3d2" else "ffb83a", Clear = p * p, Bright = 1.8, Front = 3 })
			end
		end
		if D.tick(s, "Gold", 0.08, dt) then
			Fx.burst("Coin", s.At * (side * (math.random() - 0.5) * 2 * r + V(0, math.random() * 1.2 * r, 0)), 3, "ffd45a")
		end
	end,
}

local BEAT1, BEAT2 = 0.75, 1.75
TaleActs.LampMoth = {
	Quiet = true,
	Shape = function(s: any, shape: any, t: number, w: number, _: number): Vector3?
		local soft = math.sin(t * 5)
		local wind, down = 0, 0
		for _, when in { BEAT1, BEAT2 } do
			wind += D.hump((w - when + 0.42) / 0.46)
			down += D.hump((w - when) / 0.42)
		end
		local lift = soft * 0.3 + wind * 0.75 - down * 1.05
		shape.WingR, shape.WingL = V(0, -0.15 * down, lift), V(0, 0.15 * down, -lift)
		wag(shape, t, 0.3, 3)
		Gait.add(shape, "Body", V(0.16 * wind - 0.12 * down, 0, 0))
		Gait.add(shape, "Head", V(-0.16 * wind + 0.14 * down, 0, 0))
		return if w < 0 then nil else V(math.sin(w * 1.5) * 0.05 * s.R, (0.06 - wind * 0.06 + down * 0.16 - soft * 0.02) * s.R, 0)
	end,
	Show = function(s: any, t: number, w: number, _: number, dt: number)
		local r = s.R
		local away, side = frame(s)
		local beat = D.hump((w - BEAT1) / 0.42) + D.hump((w - BEAT2) / 0.42)
		local wind = D.hump((w - BEAT1 + 0.42) / 0.46) + D.hump((w - BEAT2 + 0.42) / 0.46)
		local open = out(w / 0.6)
		local heart = away * 0.55 * r + V(0, 0.9 * r, 0)
		local plane = D.face(s, heart) * CFrame.Angles(0, PI, 0)
		for _, flip in { -1, 1 } do
			local hinge = plane * CFrame.Angles(0, flip * ((1 - open) * 1.3 + beat * 0.55 - wind * 0.2), 0)
			local size = 1.35 * r
			D.card(s, "Wing" .. flip, if flip > 0 then "FilmWingR" else "FilmWingL", hinge * C(flip * size * 0.5, 0.1 * r, 0) * CFrame.Angles(0, PI, 0), size, 0, "f0d0a0")
			for row, spot in { V(0.64, 0.25, 0.12), V(0.4, -0.28, 0.12) } do
				local eye = s.At * (hinge * V(flip * spot.X * size, spot.Y * size + 0.1 * r, spot.Z * r))
				local wide = r * (if row == 1 then 0.85 else 0.56) * (1 + beat * 0.5) * open
				Glow.quad("Gaze" .. row .. flip, eye, wide, wide, 0, { Image = "Glow", Color = "39e0e0", Clear = 0.85 - beat * 0.35, Bright = 1.1 })
				Glow.quad("Glint" .. row .. flip, eye, wide * 0.7, wide * 0.7, 0, { Image = "Cross", Color = "a8ffff", Clear = 0.92 - beat * 0.6, Bright = 1.3 })
			end
		end
		local lamp = s.Giant:top("Head")
		local bloom = 1 + beat * 0.9 + math.sin(t * 8) * 0.05
		Glow.quad("Lamp", lamp, r * 0.5 * bloom, r * 0.5 * bloom, 0, { Image = "Glow", Color = "ffdc90", Clear = 0.4, Bright = 1.3, Front = 2 })
		Glow.quad("LampHue", lamp, r * 1.5 * bloom, r * 1.5 * bloom, 0, { Image = "Glow", Color = "ff8a2c", Clear = 0.78, Bright = 1 })
		for index, when in { BEAT1, BEAT2 } do
			local age = w - when - 0.12
			if age > 0 and age < 1 then
				local far = out(age / 0.9)
				for part = 1, 8 do
					local a = part / 8 * PI * 2
					local spot = V(math.sin(a) * (0.5 + far * 0.95) * r, 0.1 * r, math.cos(a) * (0.5 + far * 0.95) * r)
					Glow.quad("Dust" .. index .. part, s.At * spot, r * (0.45 + age * 0.5), r * (0.32 + age * 0.3), a + age, { Image = if part % 2 == 0 then "Billow" else "Puff", Color = if part % 3 == 0 then "ffe9c0" else "c89058", Clear = 0.3 + age * 0.7, Bright = 1.1, Soft = true })
				end
			end
			pop(s, "Gust" .. index, s.At * V(0, 0.6 * r, 0), w - when - 0.1, r * 3, "Hoop", if index == 1 then "ffb04a" else "39d6d6")
			if moment(s, t, w, when + 0.08) then
				Audio.play("Swish", 0.55, 1)
				Audio.play("Boomer", 1.2, 0.6)
				s.Kick, s.Rumble = 0.8, 0.4
			end
		end
		if moment(s, t, w, BEAT2 + 0.1) then
			D.impact(s)
			Audio.play("Glory", 0.95, 0.7)
		end
		for index = 1, 14 do
			local a = index * 2.399 + t * (1.1 + index % 3 * 0.4)
			local far = (0.75 + index % 4 * 0.16) * r * open * (1 + beat * 0.3)
			local spot = V(math.cos(a) * far, (0.35 + index % 5 * 0.2 + math.sin(t * 2 + index) * 0.07) * r, math.sin(a) * far * 0.8)
			local flap = 0.35 + 0.65 * math.abs(math.sin(t * 15 + index))
			for flip = -1, 1, 2 do
				Glow.quad("Moth" .. index .. flip, s.At * (spot + side * flip * 0.02 * r * flap), r * 0.05 * flap, r * 0.07, flip * -0.5, { Image = "Glow", Color = if index % 3 == 0 then "9ff5f0" else "ffe2a0", Clear = 0, Bright = 2 })
			end
		end
		if D.tick(s, "Scale", 0.07, dt) then
			Fx.burst("Ember", s.At * (side * (math.random() - 0.5) * 2 * r + V(0, math.random() * 1.1 * r, 0)), 2, "ffd27a", Vector3.yAxis)
		end
	end,
}

local STAMPS = { 0.35, 0.7, 1.05, 1.4, 1.75 }
TaleActs.Oddle = {
	Shape = function(s: any, shape: any, t: number, w: number, _: number): Vector3?
		if w < 0 then
			return nil
		end
		local hop = 0
		for _, when in STAMPS do
			hop += D.hump((w - when + 0.3) / 0.3)
		end
		local wob = math.sin(t * 19) * math.exp(-((w % 0.35) * 7))
		local boil = math.floor(t * 9)
		wag(shape, t, 0.6, 7)
		Gait.add(shape, "Head", V(0.1 * hop, wob * 0.25, math.noise(boil * 1.3) * 0.16 + math.sin(t * 5) * 0.12))
		Gait.add(shape, "Body", V(-0.08 * hop, wob * 0.12, math.noise(boil * 2.1, 4) * 0.07))
		shape.LegFR, shape.LegFL = V(0.7 * hop, 0, 0), V(0.5 * hop, 0, 0)
		shape.ShinFR, shape.ShinFL = V(-1 * hop, 0, 0), V(-0.8 * hop, 0, 0)
		return V(0, hop * 0.16 * s.R, 0)
	end,
	Show = function(s: any, t: number, w: number, _: number, dt: number)
		local r = s.R
		local away, side = frame(s)
		local boil = math.floor(t * 9)
		for index, color in RAINBOW do
			local p = D.out((w - 0.1 - index * 0.06) / 0.7)
			if p > 0.02 then
				local wide = (1.5 - index * 0.13) * r
				local last: Vector3? = nil
				for part = 0, 9 do
					local a = PI * (part / 9) * p
					local wiggle = math.noise(part * 1.9 + index, boil * 1.7) * 0.05 * r
					local spot = s.At * (away * (0.5 + index * 0.015) * r - side * math.cos(a) * (wide + wiggle) + V(0, math.sin(a) * (wide + wiggle) - 0.05 * r, 0))
					if last then
						Glow.strip("Arch" .. index .. part, last, spot + (spot - last) * 0.2, r * 0.19, { Image = "Smear", Color = color, Clear = 0, Bright = 1, Soft = true })
					end
					last = spot
				end
			end
		end
		for index, when in STAMPS do
			local a = (index - 3) * 0.62
			local spot = side * math.sin(a) * 1.45 * r + away * 0.3 * r + V(0, (0.55 + (index * 2 % 5) * 0.2) * r, 0)
			local age = w - when
			local grow = if age <= 0 then 0 elseif age < 0.5 then 1 - math.exp(-age * 11) * math.cos(age * 19) else 1
			local hue = CANDY[index]
			Glow.quad("Glee" .. index, s.At * (spot + away * 0.05 * r), r * 0.95 * grow, r * 0.95 * grow, 0, { Image = "Glow", Color = hue, Clear = 0.72, Bright = 1 })
			D.card(s, "Doodle" .. index, DOODLES[index], D.face(s, spot + V(0, math.abs(math.sin(t * 5 + index)) * 0.06 * r, 0), math.noise(boil * 0.9, index) * 0.3 + math.sin(t * 4 + index) * 0.12), r * 0.46 * grow, 0)
			pop(s, "Dab" .. index, s.At * spot, age, r * 1.1, "Crown", hue)
			if moment(s, t, w, when) then
				Audio.play("Arcade1", 0.8 + index * 0.12, 0.55)
				Audio.play("Stomp", 1.3, 0.35)
				s.Kick = 0.5
				D.chunks(s, V((index % 2 - 0.5) * 0.5 * r, 3, 0.3 * r), 10, r * 0.04, r * 0.6, r * 0.6, r * 0.3, { hue, "ffffff" })
				Fx.burst("Smoke", s.At * V(0, 3, 0.25 * r), 5, "ffe6f4")
			end
		end
		if moment(s, t, w, STAMPS[5]) then
			D.impact(s)
			s.Kick = 1
		end
		if D.tick(s, "Bits", 0.08, dt) then
			Fx.burst("Confetti", s.At * (side * (math.random() - 0.5) * 2.2 * r + V(0, 1.2 * r, 0)), 2, RAINBOW[math.random(#RAINBOW)])
		end
	end,
}

local BLOOM = 1.45
TaleActs.Unwritten = {
	Quiet = true,
	Shape = function(s: any, shape: any, t: number, w: number, _: number): Vector3?
		wag(shape, t, 0.25, 2.4)
		if w < 0 then
			return nil
		end
		local fold = D.span(w, 0.5, BLOOM - 0.15) * (1 - D.span(w, BLOOM - 0.05, BLOOM + 0.08))
		local wide = if w > BLOOM then 1 - math.exp(-(w - BLOOM) * 6) * math.cos((w - BLOOM) * 9) else 0
		local up = D.out((w - BLOOM) / 0.3) * (1 - D.span(w, BLOOM + 0.95, BLOOM + 1.3))
		if up > 0 then
			Gait.rear(shape, up * 0.75, t)
		end
		local flap = math.sin(t * 5) * 0.1
		shape.WingR, shape.WingL = V(0, 0, 0.1 + flap - fold * 0.9 + wide * 0.75), V(0, 0, -0.1 - flap + fold * 0.9 - wide * 0.75)
		Gait.add(shape, "Head", V(-0.5 * fold + 0.16 * up, 0, 0))
		Gait.add(shape, "Body", V(-0.16 * fold, 0, 0))
		return V(0, (-0.05 * fold + 0.05 * up) * s.R, 0)
	end,
	Show = function(s: any, t: number, w: number, _: number, dt: number)
		local r = s.R
		local away, side = frame(s)
		local grow = D.out((w - BLOOM) / 0.5)
		for index = 1, 9 do
			local a = (index - 5) * 0.3
			local long = r * (0.5 + 1.35 * grow) * (1 - math.abs(index - 5) * 0.05) * D.out((w - 0.1) / 0.5)
			local root = away * 0.5 * r + V(0, 0.62 * r, 0)
			local tip = root + (side * math.sin(a * 1.15) + V(0, math.cos(a * 1.15), 0)) * long
			local hue = RAINBOW[(index - 1) % #RAINBOW + 1]
			Glow.strip("Plume" .. index, s.At * root, s.At * tip, r * 0.16, { Image = "Silk", Color = hue, Clear = 0.2, Bright = 1.5, Speed = 0.7, Taper = 0.12 }, r * 0.5)
			if grow > 0.3 then
				local wide = r * 0.3 * grow * (1 + 0.1 * math.sin(t * 6 + index))
				Glow.quad("Quill" .. index, s.At * tip, wide, wide, 0, { Image = "Star", Color = "fff6d8", Clear = 0, Bright = 2 })
			end
		end
		local sweep = D.out((w - BLOOM) / 0.8)
		for index = 1, 16 do
			local lag = w - 0.05 - index * 0.04
			if lag > 0 then
				local a = index * 2.399 + lag * (2.6 - math.min(lag, 2) * 0.7)
				local far = (1.05 - 0.45 * D.span(w, 0.5, BLOOM - 0.1) * (1 - sweep) + sweep * 0.55 + index % 3 * 0.08) * r
				local spot = V(math.cos(a) * far, (0.1 + (index * 0.13 % 1) * 1.35) * r * D.out(lag), math.sin(a) * far * 0.85)
				local front = spot:Dot(away) < 0
				local tone = if front then "fff8ea" else "b0a0d8"
				D.card(s, "Leaf" .. index, "FilmPage", D.face(s, spot, math.sin(lag * 2 + index) * 0.6) * CFrame.Angles(math.sin(lag * 3 + index) * 0.5, math.sin(lag * 2.3 + index * 2) * 0.7, 0), r * 0.24 * math.min(lag * 4, 1), 0, tone)
			else
				D.card(s, "Leaf" .. index, "FilmPage", C(Vector3.zero), 0, 1)
			end
		end
		for index = 1, 2 do
			pop(s, "Dawn" .. index, s.At * V(0, 0.7 * r, 0), w - BLOOM - index * 0.14, r * (1.5 + index * 0.6), if index == 1 then "Crown" else "Hoop", if index == 1 then "ffe9a8" else "ff9be0")
		end
		if moment(s, t, w, 0.55) then
			Audio.play("Riser", 1.9, 0.6)
			Audio.play("Page", 0.9, 0.8)
		end
		if moment(s, t, w, BLOOM) then
			D.impact(s)
			s.Kick, s.Rumble = 1, 0.7
			Audio.play("Glory", 1, 1)
			Audio.play("Boomer", 1, 0.7)
			Audio.play("Page", 0.7, 0.8)
			D.chunks(s, V(0, 0.7 * r, 0.1 * r), 34, r * 0.04, r * 0.7, r * 0.9, r * 0.3, s.Colors)
		end
		if moment(s, t, w, BLOOM + 1.2) then
			D.quake(s, 0, 0.3 * r, r * 2.4, 14, "fff3d2", "Stomp", 0.7)
		end
		if D.tick(s, "Ink", 0.05, dt) then
			Fx.burst("Twinkle", s.At * (side * (math.random() - 0.5) * 2.4 * r + V(0, math.random() * 1.5 * r, 0)), 2, RAINBOW[math.random(#RAINBOW)], Vector3.yAxis)
		end
	end,
}

return TaleActs
