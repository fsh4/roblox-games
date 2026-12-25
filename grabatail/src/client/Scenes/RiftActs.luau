--!strict
local client = script.Parent.Parent
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Glow = require(script.Parent.Glow)
local Strokes = require(script.Parent.Strokes)

local V = Vector3.new
local moment, pop, waves = Strokes.moment, Strokes.pop, Strokes.waves
local OPAL = { "8ff7e8", "ff9be0", "ffe9a8", "b79bff", "9fffb8", "ffffff" }
local LIGHTS = { "6ff0c8", "8ff7a8", "5ad4ff", "b79bff", "ff9be0", "5ad4ff", "6ff0c8", "8ff7a8", "b79bff" }
local GONE, BACK = 1.15, 1.42
local CHARGE = 1.2
local STARS = {
	V(-0.2, 0.86, 0), V(-0.46, 1.08, 0), V(-0.82, 1.14, 0), V(-0.62, 1.42, 0), V(-0.98, 1.56, 0), V(-0.5, 1.74, 0),
	V(0.2, 0.86, 0), V(0.46, 1.08, 0), V(0.82, 1.14, 0), V(0.62, 1.42, 0), V(0.98, 1.56, 0), V(0.5, 1.74, 0),
}
local LINKS = { { 1, 2 }, { 7, 8 }, { 2, 3 }, { 8, 9 }, { 2, 4 }, { 8, 10 }, { 4, 5 }, { 10, 11 }, { 4, 6 }, { 10, 12 }, { 1, 7 } }

local RiftActs: { [string]: any } = {}

local function ghost(s: any, clear: number)
	if math.abs((s.Clear or 0) - clear) < 0.01 then
		return
	end
	s.Clear = clear
	for _, bone in s.Giant.Bones do
		if not bone.Eyes then
			bone.Part.Transparency = clear
		end
	end
end

local function behind(s: any, far: number): Vector3
	local eye = s.At:PointToObjectSpace(Strokes.camera(s))
	return V(-eye.X, 0, -eye.Z).Unit * far * s.R
end

local function across(away: Vector3): Vector3
	return V(-away.Z, 0, away.X).Unit
end

local function wag(shape: any, t: number, wide: number, pace: number)
	Gait.add(shape, "Tail", V(math.sin(t * pace * 0.6) * wide * 0.4, math.sin(t * pace) * wide, 0))
end

RiftActs.OpalPanther = {
	Shape = function(s: any, shape: any, t: number, w: number, k: number): Vector3?
		local hidden = if w < -0.5 then 0 else math.max(1 - D.span(w, -0.5, 0.25), D.span(w, GONE - 0.12, GONE) * (1 - D.span(w, BACK, BACK + 0.14)))
		ghost(s, hidden * 0.94)
		wag(shape, t, 0.4, 3.2)
		Gait.add(shape, "EarR", V(0, 0, -0.2 * k))
		Gait.add(shape, "EarL", V(0, 0, 0.2 * k))
		if w > BACK then
			local p = D.out((w - BACK) / 0.3)
			Gait.add(shape, "Body", V(-0.16 * p, 0, 0))
			Gait.add(shape, "Head", V(0.16 * p, 0, 0))
			return V(0.16 * s.R * p, 0, 0.34 * s.R * p)
		end
		return nil
	end,
	Show = function(s: any, t: number, w: number, k: number, dt: number)
		local r = s.R
		waves(s, t, k * (1 - D.span(w, GONE - 0.2, GONE)), "Prism", "ffffff", 1.3)
		local open = D.out(w / 0.5)
		for index = 1, 8 do
			local a = t * 1.1 + index / 8 * math.pi * 2
			local spot = s.At * (V(math.sin(a) * 1.15, 0.55 + math.sin(t * 2 + index * 1.7) * 0.32, math.cos(a) * 0.8) * r * open)
			local size = r * (0.2 + 0.07 * math.sin(t * 9 + index))
			Glow.quad("Opal" .. index, spot, size, size, a, { Image = "Cross", Color = OPAL[index % #OPAL + 1], Clear = 0.05, Bright = 3 })
		end
		if moment(s, t, w, GONE) then
			Audio.play("Sweep", 1.3, 1)
			D.chunks(s, V(0, 0.45 * r, 0), 26, r * 0.04, r * 0.5, r * 0.6, r * 0.4, OPAL)
		end
		if moment(s, t, w, BACK) then
			D.impact(s)
			Audio.play("IceBreak", 1.25, 1)
			Fx.shake(0.6)
			s.Kick, s.Rumble = 1, 0.8
			D.chunks(s, V(0.16 * r, 0.4 * r, 0.4 * r), 30, r * 0.045, r * 0.7, r * 0.8, r * 0.3, OPAL)
		end
		pop(s, "Out", s.At * V(0, 0.45 * r, 0), w - GONE, r * 2, "Prism", "ffffff")
		pop(s, "In", s.At * V(0.16 * r, 0.45 * r, 0.34 * r), w - BACK, r * 3, "Crown", "8ff7e8")
		if D.tick(s, "Opal", 0.07, dt) then
			Fx.burst("Twinkle", s.At * (V((math.random() - 0.5) * 2, math.random() * 1.1, (math.random() - 0.5) * 1.2) * r), 2, OPAL[math.random(#OPAL)])
		end
	end,
}

RiftActs.AuroraRay = {
	Quiet = true,
	Shape = function(s: any, shape: any, t: number, w: number, _: number): Vector3?
		local beat = math.sin(t * 2.6)
		shape.WingR, shape.WingL = V(0, math.sin(t * 2.6 - 0.8) * 0.12, beat * 0.42 + 0.06), V(0, -math.sin(t * 2.6 - 0.8) * 0.12, -beat * 0.42 - 0.06)
		wag(shape, t, 0.3, 2.4)
		Gait.add(shape, "Head", V(-0.06 - beat * 0.05, 0, 0))
		if w < 0 then
			return nil
		end
		local turn = D.span(w, 0.1, 1) * (1 - D.span(w, 1.9, 2.8))
		return V(math.sin(w * 1.5) * 0.12 * s.R, (0.05 - beat * 0.05) * s.R, turn * 0.22 * s.R)
	end,
	Show = function(s: any, t: number, w: number, _: number, dt: number)
		local r = s.R
		local away = behind(s, 0.95)
		local side = across(away)
		local rise = D.out(w / 0.9)
		for index, color in LIGHTS do
			local x = (index - 5) * 0.42
			local sway = math.sin(t * 1.3 + index * 0.9) * 0.16
			local foot = away * (1 + math.sin(index * 1.9) * 0.18) + side * (x + sway) * r + V(0, -0.1 * r, 0)
			local top = foot + side * sway * r * 0.8 + V(0, (1.7 + math.sin(t * 2 + index * 1.3) * 0.22) * r * rise, 0)
			Glow.strip("Light" .. index, s.At * foot, s.At * top, r * 0.75, { Image = if index % 2 == 0 then "Silk" else "Aurora", Color = color, Clear = 0.18 + 0.12 * math.sin(t * 3 + index * 2), Bright = 2, Speed = 0.35, Taper = 0.22 }, r * 0.95)
		end
		for index = 1, 2 do
			local age = w - (0.9 + index * 0.35)
			pop(s, "Song" .. index, s.At * V(0, 0.5 * r, -0.2 * r), age, r * (2.2 + index * 0.5), "Hoop", LIGHTS[index * 3])
		end
		if moment(s, t, w, 1.25) then
			D.impact(s)
			s.Kick = 0.7
			Audio.play("Shine", 0.8, 1)
		end
		if D.tick(s, "Polar", 0.06, dt) then
			Fx.burst("Twinkle", s.At * (V((math.random() - 0.5) * 2.6, math.random() * 1.5, -0.4 - math.random() * 0.5) * r), 2, LIGHTS[math.random(#LIGHTS)])
		end
	end,
}

RiftActs.AmberRaptor = {
	Setup = function(s: any)
		Strokes.spikes(s, "RiftGold", 16, 0.75, 1.5, 9)
	end,
	Shape = function(s: any, shape: any, t: number, w: number, k: number)
		wag(shape, t, 0.35, 5)
		Gait.add(shape, "WingR", V(-0.4 * k, 0, 0.5 * k + math.sin(t * 12) * 0.1 * k))
		Gait.add(shape, "WingL", V(-0.4 * k, 0, -0.5 * k - math.sin(t * 12) * 0.1 * k))
		if w > CHARGE - 0.3 then
			local wind = D.hump((w - CHARGE + 0.3) / 0.36)
			local p = D.out((w - CHARGE) / 0.18) * (1 - D.span(w, CHARGE + 0.7, CHARGE + 1.3))
			Gait.add(shape, "Body", V(0.2 * wind - 0.2 * p, 0, 0))
			shape.Jaw = V(-0.9 * (1 - D.span(w, CHARGE + 0.12, CHARGE + 0.2)) - 0.55 * D.span(w, CHARGE + 0.5, CHARGE + 0.8), 0, 0)
			return V(0, p * 0.02 * s.R, (0.42 * p - 0.14 * wind) * s.R)
		end
		return V(0, 0, 0.1 * s.R * D.out(w / 0.3))
	end,
	Show = function(s: any, t: number, w: number, k: number, dt: number)
		local r = s.R
		waves(s, t, k * (1 - D.span(w, CHARGE - 0.3, CHARGE - 0.1)), "Hoop", "ffb02e", 1.5)
		Strokes.erupt(s, w, 0.16, 0.7 * r)
		pop(s, "Crack", s.At * V(0, 0.16 * r, 0.2 * r), w - 0.02, r * 2.6, "Crack", "ffc53a")
		if moment(s, t, w, 0.16) then
			Audio.play("IceBreak", 0.75, 1)
			Fx.shake(0.6)
			D.chunks(s, V(0, 3, 0), 26, r * 0.045, r * 0.9, r, r * 0.8, { "ffb02e", "ffe27a", "4a2a5c" })
		end
		if moment(s, t, w, CHARGE + 0.14) then
			D.impact(s)
			Audio.play("Slash", 0.8, 1)
			Audio.play("Boomer", 1.1, 0.8)
			s.Kick, s.Rumble = 1, 1
			D.chunks(s, V(0, 0.6 * r, 0.6 * r), 28, r * 0.045, r * 0.6, r * 0.9, r * 0.25, { "ffb02e", "ffe27a", "ffffff" })
		end
		pop(s, "Bite", s.At * V(0, 0.68 * r, 0.7 * r), w - CHARGE - 0.14, r * 2.4, "Spike", "ffd45a")
		if D.tick(s, "Amber", 0.07, dt) then
			Fx.burst("Ember", s.At * (V((math.random() - 0.5) * 2.4, math.random() * 0.6, (math.random() - 0.5) * 1.4) * r), 2, "ffc04a", Vector3.yAxis)
		end
	end,
}

RiftActs.StarStag = {
	Quiet = true,
	Shape = function(_: any, shape: any, t: number, w: number, _: number): Vector3?
		wag(shape, t, 0.2, 2.2)
		if w < 0 then
			return nil
		end
		local up = D.span(w, 0.95, 1.3) * (1 - D.span(w, 1.75, 2.05))
		if up > 0 then
			Gait.rear(shape, up * 0.8, t)
		end
		Gait.add(shape, "Head", V(0.12 * D.out(w / 0.6), math.sin(t * 0.9) * 0.08, 0))
		return nil
	end,
	Show = function(s: any, t: number, w: number, _: number, dt: number)
		local r = s.R
		local away = behind(s, 0.75)
		local side = across(away)
		local function star(index: number): Vector3
			local p = STARS[index]
			return s.At * (away + side * p.X * r * 1.25 + V(0, p.Y * r * 0.98, 0))
		end
		local whole = D.span(w, 1.6, 2)
		Glow.quad("Milky", s.At * (away * 1.5 + V(0, 0.85 * r, 0)), r * 3.5 * D.out(w / 1.2), r * 3.5 * D.out(w / 1.2), t * 0.25, { Image = "Galaxy", Color = "8a9cff", Clear = 0.72 - whole * 0.2, Bright = 1 + whole * 0.4 })
		for index = 1, #STARS do
			local when = 0.05 + (index - 1) % 6 * 0.13
			local p = D.out((w - when) / 0.25)
			if p > 0 then
				local size = r * (0.2 + 0.24 * D.hump((w - when) / 0.4) + whole * 0.1 + math.sin(t * 7 + index) * 0.02) * p
				Glow.quad("Star" .. index, star(index), size, size, 0, { Image = "Star", Color = "fff3c4", Clear = 0, Bright = 3, Front = 1 })
				Glow.quad("StarHue" .. index, star(index), size * 0.7, size * 0.7, 0, { Image = "Glow", Color = "ffd45a", Clear = 0.45, Bright = 1.6 })
			end
			if index <= 6 and moment(s, t, w, when) then
				Audio.play("Shine", 0.75 + index * 0.13, 0.6)
			end
		end
		for index, link in LINKS do
			local when = 0.14 + (index - 1) // 2 * 0.13
			local p = D.out((w - when) / 0.18)
			if p > 0 then
				local from = star(link[1])
				Glow.strip("Link" .. index, from, from:Lerp(star(link[2]), p), r * 0.045, { Image = "Core", Color = "cfe0ff", Clear = 0.05, Bright = 3 })
			end
		end
		for index = 1, 5 do
			local p = (w - 1.7 - index * 0.13) / 0.42
			if p > 0 and p < 1 then
				local from = away * 1.2 + side * (index - 2) * 0.5 * r + V(0, (1.9 + index % 2 * 0.2) * r, 0)
				local now = from + (side * -1.1 + V(0, -0.75, 0)) * p * r
				Glow.strip("Shoot" .. index, s.At * now, s.At * (now + (side * 0.5 + V(0, 0.34, 0)) * r * math.min(p * 2, 1)), r * 0.09, { Image = "Core", Color = "ffe9a8", Clear = p * p, Bright = 3 }, 1)
			end
		end
		if moment(s, t, w, 1.72) then
			Audio.play("Harp", 1, 0.8)
		end
		if moment(s, t, w, 2.02) then
			D.impact(s)
			D.quake(s, 0, 0.4 * r, r * 2.6, 20, "fff3c4", "Quake", 0.8)
			Audio.play("Glory", 1.1, 0.7)
			s.Kick, s.Rumble = 1, 0.8
			D.chunks(s, V(0, 4, 0.4 * r), 30, r * 0.04, r * 0.9, r * 0.8, r * 0.4, { "ffe9a8", "ffffff", "8a9cff" })
		end
		pop(s, "Crown2", s.At * V(0, 0.9 * r, 0), w - 2.02, r * 3.2, "Crown", "ffe9a8")
		if D.tick(s, "Astral", 0.06, dt) then
			Fx.burst("Twinkle", s.At * (V((math.random() - 0.5) * 2.4, math.random() * 1.4, (math.random() - 0.5) * 1.2) * r), 2, if math.random() < 0.5 then "ffffff" else "ffe9a8")
		end
	end,
}

return RiftActs
