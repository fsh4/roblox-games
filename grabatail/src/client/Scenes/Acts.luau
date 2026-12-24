--!strict
local Workspace = game:GetService("Workspace")

local client = script.Parent.Parent
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Glow = require(script.Parent.Glow)

type Act = {
	Shape: ((s: any, shape: any, t: number, w: number, k: number) -> Vector3?)?,
	Show: ((s: any, t: number, w: number, k: number, dt: number) -> ())?,
	Setup: ((s: any) -> ())?,
	Quiet: boolean?,
}

local V = Vector3.new
local AWAY = CFrame.new(0, -4000, 0)
local RAINBOW = { "ff5a6e", "ff9d3f", "ffe14a", "5fe87a", "4ac8ff", "7a7cff", "d56bff" }
local HEADS = { { 0.85, 0.1, 1 }, { -0.85, 0.05, 0.96 }, { 0.42, 0.42, 0.9 }, { -0.42, 0.44, 0.92 }, { 1.3, 0.3, 0.86 }, { -1.3, 0.28, 0.84 } }
local ARMS = { { 0, 0.95, -0.35 }, { 0.16, -0.95, -0.3 }, { 0.32, 1.25, 0.5 }, { 0.48, -1.25, 0.45 }, { 0.6, 0.55, -1 }, { 0.72, -0.55, -1.05 } }
local LEAN = { -1.2, -0.9, -0.6, -0.3, 0, 0.3, 0.6, 0.9, 1.2 }

local function out(k: number): number
	return D.out(math.clamp(k, 0, 1))
end

local function moment(s: any, t: number, w: number, when: number): boolean
	return D.at(s, t - w + when)
end

local function mouth(s: any): (Vector3, Vector3)
	local head = s.Giant.At.Head
	local mid = (s.Giant:eye(1) + s.Giant:eye(-1)) / 2
	local face = head.LookVector
	return mid + face * 0.09 * s.R - head.UpVector * 0.07 * s.R, face
end

local function waves(s: any, t: number, k: number, image: string, color: string, reach: number)
	if k < 0.02 then
		return
	end
	local from, face = mouth(s)
	for index = 1, 4 do
		local p = (t * 1.7 + index / 4) % 1
		local wide = s.R * (0.16 + p * 1.25)
		Glow.quad("Wave" .. index, from + face * p * s.R * reach, wide, wide, index, { Image = image, Color = if index % 2 == 0 then "ffffff" else color, Clear = 1 - (1 - p) * k * 0.85, Bright = 2, Front = 4 })
	end
end

local function breath(s: any, key: string, from: Vector3, to: Vector3, k: number, wide: number, image: string, color: string, hot: string, t: number)
	if k < 0.02 then
		return
	end
	local tip = from:Lerp(to, k)
	Glow.strip(key .. "A", tip, from, wide, { Image = image, Color = color, Clear = 0.1, Bright = 2.2, Speed = 2.6, Tile = s.R * 0.9, Front = 3 }, wide * 0.16)
	Glow.strip(key .. "B", tip, from, wide * 0.62, { Image = "Core", Color = hot, Clear = 0.1, Bright = 2.6, Speed = 3.4, Tile = s.R * 0.7, Front = 4 }, wide * 0.1)
	Glow.quad(key .. "C", from, wide * 0.6, wide * 0.6, t * 5, { Image = "Glow", Color = hot, Clear = 0.1, Bright = 3, Front = 5 })
	Glow.quad(key .. "D", tip, wide * 1.7, wide * 1.7, t * 4, { Image = "Plasma", Color = color, Clear = 0.15, Bright = 2.4, Front = 3 })
end

local function pop(s: any, key: string, spot: Vector3, age: number, wide: number, image: string, color: string)
	if age < 0 or age > 0.7 then
		return
	end
	local size = wide * out(age / 0.35)
	Glow.quad(key, spot, size, size, age, { Image = image, Color = color, Clear = math.clamp((age - 0.15) / 0.55, 0, 1), Bright = 3 })
	Glow.quad(key .. "In", spot, size * 0.5, size * 0.5, 0, { Image = "Glow", Color = "ffffff", Clear = math.clamp(age / 0.4, 0, 1), Bright = 3 })
end

local function bolt(s: any, key: string, spot: Vector3, age: number, color: string)
	if age < 0 or age > 0.42 then
		return
	end
	local on = math.floor(age * 28) % 3 ~= 1
	local top = spot + V(s.R * 0.25, s.R * 2.3, -s.R * 0.2)
	Glow.strip(key, spot, top, s.R * 0.62, { Image = "Arc", Color = "ffffff", Clear = if on then 0 else 1, Bright = 3 })
	Glow.strip(key .. "Hue", spot, top, s.R * 1.05, { Image = "Arc", Color = color, Clear = if on then 0.25 else 1, Bright = 2 })
	Glow.quad(key .. "Foot", spot, s.R * 1.1, s.R * 0.5, 0, { Image = "Glow", Color = color, Clear = age / 0.42, Bright = 3 })
end

local function strike(s: any, t: number, w: number, when: number, loud: number)
	if moment(s, t, w, when) then
		Audio.play("Thunder", 1 + math.random() * 0.15, loud)
		Fx.shake(0.5)
		s.Kick = math.max(s.Kick, 0.5)
	end
end

local function wild(shape: any, t: number, k: number)
	Gait.add(shape, "WingR", V(0, 0, 0.5 * k + math.sin(t * 9) * 0.12 * k))
	Gait.add(shape, "WingL", V(0, 0, -0.5 * k - math.sin(t * 9) * 0.12 * k))
end

local function camera(s: any): Vector3
	return (Workspace.CurrentCamera :: Camera).CFrame.Position
end

local function spikes(s: any, name: string, count: number, near: number, far: number, size: number)
	s.Spikes = {}
	for index = 1, count do
		local a = (index - 0.5) / count * math.pi * 2 + 0.2
		local reach = s.R * (near + (index * 7 % 5) / 5 * (far - near))
		local spot = V(math.sin(a) * reach, 0, math.cos(a) * reach * 0.8)
		if spot.Z < s.R * 0.1 then
			table.insert(s.Spikes, { Rows = D.extra(s, name, spot.X, -900, spot.Z, size * (0.8 + index % 3 * 0.25)), Spot = spot, Lean = a, Wait = index % 5 * 0.05 })
		end
	end
end

local function erupt(s: any, w: number, when: number, sink: number)
	for _, row in s.Spikes do
		local p = out((w - when - row.Wait) / 0.3)
		D.move(row.Rows, s.At * CFrame.new(row.Spot.X, -sink * (1 - p) - (if p <= 0 then 900 else 0), row.Spot.Z) * CFrame.Angles(0, row.Lean, 0) * CFrame.Angles(0.3, 0, 0))
	end
end

local Acts: { [string]: Act } = {}

Acts.TRex = {
	Shape = function(s: any, shape: any, t: number, w: number, k: number)
		Gait.add(shape, "Body", V(-0.12 * k, math.sin(t * 7) * 0.05 * k, 0))
		Gait.add(shape, "Tail", V(0, math.sin(t * 6) * 0.35 * k, 0))
		return V(0, 0, s.R * 0.16 * out(w / 0.3))
	end,
	Show = function(s: any, t: number, w: number, k: number)
		waves(s, t, k, "Hoop", s.Tone, 1.5)
		bolt(s, "BoltA", s.At * V(-0.95, 0, -0.75) * s.R, w - 0.1, s.Tone)
		for index, spot in { V(-1.05, 0, -0.7), V(1.1, 0, -0.9), V(0.7, 0, -1.3), V(-0.8, 0, -1.2) } do
			local when = 0.1 + (index - 1) * 0.55
			bolt(s, "Bolt" .. index, s.At * (spot * s.R), w - when, s.Tone)
			strike(s, t, w, when, 0.7)
		end
	end,
}

Acts.Dragon = {
	Shape = function(_: any, shape: any, t: number, w: number, k: number)
		local beat = Gait.fly(t * 5, 0.9)
		for _, key in { "WingR", "WingL", "TipR", "TipL" } do
			shape[key] = beat[key]
		end
		wild(shape, t, k * 0.6)
		local aim = D.span(w, 0.1, 0.3) * (1 - D.span(w, 1.55, 1.85))
		Gait.add(shape, "Neck", V(-0.3 * aim, (0.55 - 1.1 * D.span(w, 0.3, 1.5)) * aim, 0))
		Gait.add(shape, "Head", V(-0.4 * aim, 0, 0))
		return nil
	end,
	Show = function(s: any, t: number, w: number, k: number, dt: number)
		local from = mouth(s)
		local fire = D.span(w, 0.15, 0.35) * (1 - D.span(w, 1.55, 1.75))
		local sweep = D.span(w, 0.3, 1.5)
		local to = s.At * (V(-1.35 + sweep * 2.7, 0.04, 0.55) * s.R)
		for index = 1, 8 do
			local lit = (index - 0.5) / 8
			local age = sweep - lit
			if age > 0 and fire > 0 or age > 0 and w < 2.8 then
				local foot = V(-1.35 + lit * 2.7, 0, 0.55) * s.R
				local high = s.R * 0.4 * D.out(age / 0.12) * (1 - D.span(w, 1.8, 2.8)) * (1 + math.sin(t * 17 + index * 2) * 0.15)
				Glow.strip("Burn" .. index, s.At * foot, s.At * (foot + V(0, high, 0)), s.R * 0.34, { Image = "Fire", Color = "ff8a2a", Clear = 0.05, Bright = 2.2, Speed = 2 }, s.R * 0.2)
			end
		end
		breath(s, "Fire", from, to, fire, s.R * 0.75, "Fire", "ff7a1f", "ffe27a", t)
		if fire > 0.5 and D.tick(s, "Fire", 0.06, dt) then
			Fx.burst("Ember", from:Lerp(to, math.random()), 5, "ffb04a")
		end
		if moment(s, t, w, 0.2) then
			Audio.play("Flames", 0.9, 1)
		end
		s.Kick = math.max(s.Kick, fire * 0.25)
		if k > 0.9 then
			s.Rumble = math.max(s.Rumble, 0.4)
		end
	end,
}

Acts.Hydra = {
	Setup = function(s: any)
		s.Heads = {}
		for index, row in HEADS do
			s.Heads[index] = D.giant(s, "Hydra", s.Film.Size * row[3], "Neck")
		end
	end,
	Shape = function(_: any, shape: any, t: number, _: any, k: number)
		Gait.add(shape, "Neck", V(0.12 * k, math.sin(t * 2) * 0.1, 0))
		return nil
	end,
	Show = function(s: any, t: number, w: number, k: number, dt: number)
		local size = s.Film.Size
		local perch = CFrame.new((s.Giant.Pivots.Neck - s.Giant.Pivots.Body) * size)
		for index, row in HEADS do
			local head, when = s.Heads[index], 0.1 + index * 0.13
			local p = out((w - when) / 0.35)
			local a = t * 1.8 + index * 1.9
			if w > when then
				local wide, back = row[1], row[2]
				local burst = D.hump((w - when) / 0.6)
				head:act(s.Giant.At.Body * perch * CFrame.new(wide * 2.6 * size, -1.4 * size * math.abs(wide), (0.6 + back * 3) * size), {
					Neck = V(-0.12 + back + math.sin(a) * 0.12 - 1.5 * (1 - p) - 0.4 * burst, -wide * 0.5, -wide * 0.62 + math.cos(a * 0.9) * 0.08),
					Head = V(-0.06 - back * 0.7 + math.sin(a - 0.8) * 0.14 + k * 0.3, wide * 0.35, wide * 0.5),
					Jaw = V(-0.1 - 0.8 * math.max(burst, k), 0, 0),
				}, dt)
				head:face("Mad")
				if index <= 4 then
					local at = head.At.Head
					local from = at.Position + at.LookVector * s.R * 0.12
					local gas = D.span(w, when + 0.25, when + 0.45) * k
					breath(s, "Gas" .. index, from, from + (at.LookVector + V(0, 0.35, 0)).Unit * s.R * 0.8, gas, s.R * 0.34, "Silk", "7bff4a", "eaffb0", t)
				end
			else
				head:hide()
			end
			if moment(s, t, w, when) then
				Audio.play("Snap", 0.8 + index * 0.08, 1)
				Fx.shake(0.3)
				D.chunks(s, D.near(s, head:spot("Neck", V(0, 8, 0))), 10, 4, 50, 40, 10, s.Colors)
			end
		end
	end,
}

Acts.Kraken = {
	Setup = function(s: any)
		s.Arms = {}
		for index = 1, #ARMS do
			s.Arms[index] = D.giant(s, "Kraken", 6.4, "Tail")
		end
	end,
	Shape = function(_: any, shape: any, t: number, _: any, k: number)
		shape.WingR = V(1.6 + math.sin(t * 2.6) * 0.2 + k * 0.6, 0.3, 0.3)
		shape.WingL = V(1.6 + math.sin(t * 2.6 + 1.4) * 0.2 + k * 0.6, -0.3, -0.3)
		return nil
	end,
	Show = function(s: any, t: number, w: number, k: number, dt: number)
		for index, row in ARMS do
			local arm, p = s.Arms[index], out((w - row[1]) / 0.45)
			if w > row[1] then
				local a = t * 1.9 + index * 1.7
				local spot = V(row[2] * s.R, -110 * (1 - p), row[3] * s.R)
				arm:act(D.look(s, spot, V(0, spot.Y, 0)) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(-0.68, 0, 0), {
					Tail = V(math.sin(a) * 0.16, 0, math.cos(a * 0.8) * 0.16), Tail2 = V(0.05 + math.sin(a - 0.7) * 0.24, 0, math.cos(a * 0.8 - 0.7) * 0.22),
					Tail3 = V(0.1 + math.sin(a - 1.4) * 0.34, 0, math.cos(a * 0.8 - 1.4) * 0.28), Tail4 = V(0.1 + math.sin(a - 2.1) * 0.46, 0, 0),
				}, dt)
			else
				arm:hide()
			end
			if moment(s, t, w, row[1] + 0.02) then
				local spot = V(row[2], 0.02, row[3]) * s.R
				D.chunks(s, spot, 14, 6, 100, 40, 16, { "ffffff", "bfeaf4", "5fb4cc" })
				Fx.burst("Geyser", s.At * spot, 5, "dff6ff", Vector3.yAxis)
				Audio.play("Geyser", 0.9 + index * 0.05, 0.6)
			end
		end
		waves(s, t, k, "Halo", s.Tone, 1.2)
	end,
}

Acts.WorldSerpent = {
	Setup = function(s: any)
		s.Coils = {}
		for index = 1, 3 do
			s.Coils[index] = D.giant(s, "WorldSerpent", 4.6, "Tail")
		end
	end,
	Shape = function(_: any, shape: any, t: number, _: any, k: number)
		shape.Hind, shape.Hind2 = V(-0.5, 0, 0), V(-0.5, 0, 0)
		Gait.add(shape, "Neck", V(0.05 * k, math.sin(t * 1.4) * 0.12, 0))
		return nil
	end,
	Show = function(s: any, t: number, w: number, k: number, dt: number)
		for index, coil in s.Coils do
			local side = if index == 2 then -1 else 1
			local x, z = side * (0.95 + index * 0.12) * s.R, -0.5 * s.R + index * 0.2 * s.R
			local p = out((w - index * 0.16) / 0.5)
			local a = t * 1.6 + index * 2
			if p > 0 then
				coil:act(D.look(s, V(x, -150 * (1 - p) - 20, z), V(0, -150 * (1 - p) - 20, z - 200)) * CFrame.Angles(-1.2, 0, 0), { Tail = V(math.sin(a) * 0.14, 0, side * -0.2), Tail2 = V(math.sin(a - 0.8) * 0.24, 0, side * -0.3) }, dt)
			else
				coil:hide()
			end
			if moment(s, t, w, index * 0.16 + 0.03) then
				D.chunks(s, V(x, 4, z), 14, 6, 90, 40, 16, { "ffffff", "bfeaf4", "4ae0d0" })
				Audio.play("Plunge", 0.8 + index * 0.1, 0.7)
			end
		end
		for index, x in { -0.75, 0.9, -1.2, 0.35 } do
			local when = 0.15 + (index - 1) * 0.42
			bolt(s, "Bolt" .. index, s.At * V(x * s.R, 0, -0.9 * s.R), w - when, s.Tone)
			strike(s, t, w, when, 0.6)
		end
		waves(s, t, k, "Halo", s.Tone, 1.3)
	end,
}

Acts.GarbageKing = {
	Shape = function(_: any, shape: any, t: number, _: any, k: number)
		for index, side in { "R", "L" } do
			local hit = math.max(0, math.sin(t * 17 + (index - 1) * math.pi))
			local sign = if side == "R" then 1 else -1
			shape["Wing" .. side] = V((0.55 + hit * 0.75) * k, sign * 0.35 * k, sign * (0.95 - hit * 0.5) * k + sign * 0.15)
			shape["Tip" .. side] = V((1.15 + hit * 0.45) * k, 0, -sign * 0.55 * k)
		end
		shape.Body = V(0.16 * k, math.sin(t * 8.5) * 0.08 * k, 0)
		return nil
	end,
	Show = function(s: any, t: number, w: number, k: number, dt: number)
		if k > 0.6 and D.tick(s, "Drum", 0.185, dt) then
			Audio.play("Boomer", 1.5 + math.random() * 0.2, 0.5)
			s.Beat = t
			s.Kick = math.max(s.Kick, 0.25)
		end
		if s.Beat then
			local chest = s.Giant.At.Body.Position:Lerp(s.Giant.At.Head.Position, 0.45) + s.At:VectorToWorldSpace(V(0, 0, 0.2 * s.R))
			pop(s, "Thump", chest, t - s.Beat, s.R * 1.1, "Hoop", s.Tone)
		end
		if w > 0.2 and w < 2.6 and D.tick(s, "Coins", 0.07, dt) then
			D.chunks(s, V((math.random() - 0.5) * 2 * s.R, 1.35 * s.R, (math.random() - 0.6) * s.R), 3, s.R * 0.035, 10, 20, 10, { "ffd84a", "fff0a0", "ffb02e" })
			Fx.burst("Coin", s.At * V((math.random() - 0.5) * 1.6 * s.R, math.random() * s.R, 0.5 * s.R), 3, "ffd84a")
		end
	end,
}

Acts.ClawMachine = {
	Setup = function(s: any)
		s.Toys = {}
		for index, name in { "ToyDuck", "Dice", "StackRings", "ToyBlock", "Marbles", "ToyDuck", "Dice", "StackRings" } do
			s.Toys[index] = D.extra(s, name, 0, -900, 0, 2.2)
		end
	end,
	Shape = function(_: any, shape: any, t: number, w: number, k: number)
		local whirl = D.span(w, 0.1, 0.5) * (1 - D.span(w, 1.5, 2))
		shape.WingR = V(0.3, -1.1 * whirl, 0.5 * k)
		shape.WingL = V(0.3, 1.1 * whirl, -0.5 * k)
		shape.GrabR, shape.GrabL = V(0, 0, 0.35 + math.sin(t * 12) * 0.3), V(0, 0, -0.35 - math.sin(t * 12) * 0.3)
		return nil
	end,
	Show = function(s: any, t: number, w: number, _: any, dt: number)
		local open = D.out(w / 0.6)
		for index, toy in s.Toys do
			local a = t * 3.2 + index / #s.Toys * math.pi * 2
			D.move(toy, s.At * CFrame.new(math.cos(a) * s.R * 0.95 * open, s.R * (0.25 + index % 3 * 0.28) + math.sin(t * 4 + index) * 8, math.sin(a) * s.R * 0.8 * open) * CFrame.Angles(t * 3 + index, t * 2, 0))
		end
		if D.tick(s, "Prize", 0.16, dt) then
			local spot = V((math.random() - 0.5) * 2 * s.R, (0.3 + math.random() * 0.8) * s.R, -0.2 * s.R)
			D.chunks(s, spot, 6, s.R * 0.035, 40, 50, 10, { "ffd84a", "ff6ab0", "6ae0ff", "ffffff" })
			Fx.burst("Confetti", s.At * spot, 6, RAINBOW[math.random(1, 7)])
		end
		if D.tick(s, "Beep", 0.3, dt) and w < 1.8 then
			Audio.play("Arcade1", 1 + w * 0.3, 0.5)
		end
	end,
}

Acts.GoldenPoodle = {
	Quiet = true,
	Shape = function(_: any, shape: any, t: number, w: number, _: any)
		local up = D.span(w, 0.1, 0.45) * (1 - D.span(w, 1.4, 1.7))
		if up > 0.02 then
			Gait.rear(shape, up, t * 0.6)
		end
		Gait.add(shape, "Tail", V(0, 0, math.sin(t * 9) * 0.34))
		return nil
	end,
	Show = function(s: any, t: number, w: number)
		for index = 1, 7 do
			local when = 0.1 + index * 0.27
				local spot = s.At * (V(math.sin(index * 2.4) * 1.25, 0.75 + index % 3 * 0.3, -0.5) * s.R)
			pop(s, "Rocket" .. index, spot, w - when, s.R * 1.1, if index % 2 == 0 then "Crown" else "Spike", s.Colors[index % #s.Colors + 1])
			if moment(s, t, w, when) then
				Audio.play("Build", 1.4 + index * 0.05, 0.5)
				Fx.burst("Sky", spot, 16, s.Colors[index % #s.Colors + 1])
			end
		end
	end,
}

Acts.Mermaid = {
	Quiet = true,
	Shape = function(_: any, shape: any, t: number, w: number, k: number)
		for _, side in { "R", "L" } do
			local sign = if side == "R" then 1 else -1
			shape["Wing" .. side] = V(-0.2 + k * (1.6 + math.sin(t * 2.4) * 0.2), 0, sign * (0.3 + k * 0.95))
			shape["Tip" .. side] = V(k * 0.35 + 0.1, 0, sign * k * 0.2)
		end
		shape.Hind = V(-0.2 + math.sin(t * 3) * 0.12, 0, 0)
		shape.Tail = V(math.sin(t * 3 - 0.8) * 0.3, 0, 0)
		return V(0, 0.1 + math.sin(w * 2) * 0.03, 0)
	end,
	Show = function(s: any, t: number, w: number, k: number, dt: number)
		for index = 1, 3 do
			local a = t * 2.6 + index * math.pi * 2 / 3
			local last: Vector3?
			for step = 0, 7 do
				local b = a + step * 0.62
				local spot = s.At * (V(math.sin(b) * 0.72, step / 7 * 1.15 * D.out(w / 0.7), math.cos(b) * 0.55) * s.R)
				if last then
					Glow.strip("Ribbon" .. index .. step, last, spot, s.R * 0.11, { Image = "Core", Color = if index == 2 then "ff9ad8" else s.Tone, Clear = 0.15 + step * 0.05, Bright = 2, Speed = 1.5 })
				end
				last = spot
			end
		end
		waves(s, t, k * 0.8, "Halo", "ff9ad8", 1.1)
		if k > 0.4 and D.tick(s, "Heart", 0.1, dt) then
			local from = mouth(s)
			Fx.burst("Hearts", from + V(0, 6, 0), 2, "ff8ac8")
		end
	end,
}

Acts.Yeti = {
	Setup = function(s: any)
		s.Rock = D.extra(s, "SnowRock", 0, -900, 0, 9)
		spikes(s, "IceSpike", 12, 0.75, 1.5, 3.4)
	end,
	Shape = function(_: any, shape: any, t: number, w: number, k: number)
		local up = D.span(w, 0, 0.3) * (1 - D.span(w, 0.85, 1))
		local down = D.span(w, 0.85, 1) * (1 - D.span(w, 1.5, 2))
		for _, side in { "R", "L" } do
			local sign = if side == "R" then 1 else -1
			shape["Wing" .. side] = V(2.75 * up + 0.9 * down, 0, sign * (0.12 + 0.6 * (1 - up) * (1 - down)))
			shape["Tip" .. side] = V(0.2, 0, 0)
		end
		shape.Body = V(0.12 * up - 0.4 * down, math.sin(t * 6) * 0.04 * k, 0)
		return nil
	end,
	Show = function(s: any, t: number, w: number, k: number)
		local high = s.High3.Y - s.Low3.Y
		if w < 0.98 then
			D.move(s.Rock, s.At * CFrame.new(0, high * (0.7 + 0.42 * D.out(w / 0.3)), 0.12 * s.R + 0.5 * s.R * D.span(w, 0.86, 0.98)) * CFrame.new(0, -high * 0.9 * D.span(w, 0.86, 0.98), 0) * CFrame.Angles(w, w * 2, 0))
		else
			D.move(s.Rock, AWAY)
		end
		erupt(s, w, 1, s.R * 0.6)
		if moment(s, t, w, 0.98) then
			D.impact(s)
			D.quake(s, 0, 0.6 * s.R, s.R * 2.6, 24, "f4fbff", "IceBreak", 1.2)
			D.chunks(s, V(0, 5, 0.6 * s.R), 34, s.R * 0.05, s.R * 0.9, s.R, 20, { "ffffff", "bfe6ff", "7ad8ff" })
			s.Kick, s.Rumble = 1, 1
		end
		waves(s, t, D.span(w, 1.1, 1.3) * (1 - D.span(w, 1.9, 2.2)) + (if w > 2.2 then k else 0), "Hoop", s.Tone, 1.4)
	end,
}

Acts.Brachiosaurus = {
	Setup = function(s: any)
		spikes(s, "FernTree", 9, 1.1, 1.7, 3.6)
	end,
	Shape = function(_: any, shape: any, t: number, w: number, k: number)
		local up = D.span(w, 0.05, 0.6) * (1 - D.span(w, 0.95, 1.12) ^ 2)
		if up > 0.02 then
			Gait.rear(shape, up * 0.75, t * 0.4)
		end
		Gait.add(shape, "Neck2", V(-0.12 + 0.2 * k, math.sin(t * 1.6) * 0.1, 0))
		return nil
	end,
	Show = function(s: any, t: number, w: number, _: any, dt: number)
		erupt(s, w, 0, s.R * 0.8)
		if moment(s, t, w, 1.1) then
			D.impact(s)
			D.quake(s, 0, 0.5 * s.R, s.R * 3.2, 28, "e8ffc8", "Quake", 1.2)
			D.chunks(s, V(0, 4, 0.5 * s.R), 34, s.R * 0.05, s.R * 0.9, s.R, 20, s.Colors)
			s.Kick, s.Rumble = 1, 1
		end
		if D.tick(s, "Petal", 0.06, dt) then
			Fx.burst("Leaves", s.At * V((math.random() - 0.5) * 2.4 * s.R, (0.6 + math.random() * 0.7) * s.R, (math.random() - 0.3) * s.R), 2, if math.random() < 0.5 then "ff9ad0" else "7fe05a")
		end
	end,
}

Acts.CometFox = {
	Shape = function(_: any, shape: any, t: number, _: any, k: number)
		for index, key in { "Tail", "Tail2", "Tail3", "Tail4" } do
			Gait.add(shape, key, V(0.12 + math.sin(t * 5 - index * 0.7) * 0.14, math.sin(t * 3.4 - index * 0.6) * 0.16, 0))
		end
		Gait.add(shape, "Neck", V(0.35 * k, 0, 0))
		return nil
	end,
	Show = function(s: any, t: number, w: number)
		for index = 1, 9 do
			local when = 0.05 + index * 0.24
			local p = (w - when) / 0.34
			local foot = V(math.sin(index * 2.3) * (0.7 + index % 3 * 0.35), 0, -0.35 - index % 4 * 0.3) * s.R
			local color = s.Colors[index % #s.Colors + 1]
			if p > 0 and p < 1 then
				local from = foot + V(1.1, 2.1, -0.3) * s.R
				local now = from:Lerp(foot, p * p)
				Glow.strip("Fall" .. index, s.At * now, s.At * now:Lerp(from, 0.45), s.R * 0.16, { Image = "Core", Color = color, Clear = 0, Bright = 3 }, 1)
				Glow.quad("FallTip" .. index, s.At * now, s.R * 0.5, s.R * 0.5, t * 4, { Image = "Star", Color = "ffffff", Clear = 0, Bright = 3 })
			end
			pop(s, "Land" .. index, s.At * (foot + V(0, 0.1 * s.R, 0)), w - when - 0.34, s.R * 0.95, "Crown", color)
			if moment(s, t, w, when + 0.34) then
				Audio.play("Build", 0.8 + index * 0.06, 0.55)
				Fx.shake(0.28)
				D.chunks(s, foot, 8, s.R * 0.035, s.R * 0.6, s.R * 0.4, 8, s.Colors)
			end
		end
	end,
}

Acts.Kitsune = {
	Quiet = true,
	Shape = function(_: any, shape: any, t: number, w: number, _: any)
		for index, lean in LEAN do
			local p = D.out((w - 0.05 - index * 0.09) / 0.3)
			local wave = math.sin(t * 2.4 + lean * 3.1) * 0.12
			shape["Fan" .. index] = V((1 - p) * -0.4 + wave * 0.5, 0, lean * -1.1 * (1 - p) + wave * 0.6)
		end
		Gait.add(shape, "Head", V(0.08, 0, math.sin(t * 1.3) * 0.1))
		return nil
	end,
	Show = function(s: any, t: number, w: number)
		for index = 1, 9 do
			local when = 0.05 + index * 0.09
			local p = D.out((w - when) / 0.35)
			if p > 0 then
				local a = t * 0.9 + index / 9 * math.pi * 2
				local spot = s.At * (V(math.sin(a) * 1.05, 0.62 + math.cos(a) * 0.62, -0.1) * s.R)
				local beat = 1 + math.sin(t * 17 + index * 2) * 0.12
				Glow.quad("Fox" .. index, spot, s.R * 0.36 * p * beat, s.R * 0.36 * p * beat, 0, { Image = "Flame", Color = "5ad4ff", Clear = 0.05, Bright = 2.6 })
				Glow.quad("FoxIn" .. index, spot, s.R * 0.2 * p, s.R * 0.2 * p, t * 2, { Image = "Glow", Color = "ffffff", Clear = 0.1, Bright = 3 })
			end
			if moment(s, t, w, when) then
				Audio.play("Shine", 0.8 + index * 0.1, 0.55)
				s.Kick = math.max(s.Kick, 0.15)
			end
		end
		if moment(s, t, w, 1.1) then
			D.impact(s)
			Audio.play("Flames", 1.2, 0.8)
			s.Kick = 0.8
		end
		pop(s, "Bloom", s.At * V(0, 0.6 * s.R, -0.2 * s.R), w - 1.1, s.R * 3, "Crown", "8ae0ff")
	end,
}

Acts.Phoenix = {
	Shape = function(_: any, shape: any, t: number, _: any, k: number)
		local beat = Gait.fly(t * 5.5, 1)
		for key, turn in beat do
			shape[key] = turn
		end
		shape.Neck = V(-0.1, 0, 0)
		shape.Head = V(0.1, 0, 0)
		shape.Body = V(0.45, 0, 0)
		wild(shape, t, 0.5 * k)
		return nil
	end,
	Show = function(s: any, t: number, w: number, k: number, dt: number)
		local rise = D.out(w / 0.6) * (1 - D.span(w, 2.4, 3.2) * 0.6)
		for index = 1, 6 do
			local a = t * 4 + index / 6 * math.pi * 2
			local low = V(math.sin(a) * 0.55, 0, math.cos(a) * 0.55) * s.R
			local high = V(math.sin(a + 1.3) * 1, 1.5 * rise, math.cos(a + 1.3) * 0.9 - 0.2) * s.R
			Glow.strip("Twist" .. index, s.At * low, s.At * high, s.R * 0.5, { Image = "Fire", Color = if index % 2 == 0 then "ffc23a" else "ff6a1f", Clear = 0.3 + 0.2 * (1 - k), Bright = 2, Speed = 2.4, Tile = s.R, Taper = 0.18 }, s.R * 0.8)
		end
		if D.tick(s, "Feather", 0.05, dt) then
			Fx.burst("Ember", s.At * V((math.random() - 0.5) * 1.8 * s.R, math.random() * s.R, (math.random() - 0.5) * s.R), 3, "ffc04a")
		end
		if moment(s, t, w, 0.1) then
			Audio.play("Flames", 1, 1)
		end
	end,
}

Acts.Unicorn = {
	Quiet = true,
	Shape = function(_: any, shape: any, t: number, w: number, _: any)
		local up = D.span(w, 0, 0.4) * (1 - D.span(w, 1.5, 1.8))
		if up > 0.02 then
			Gait.rear(shape, up, t * 0.7)
		end
		return nil
	end,
	Show = function(s: any, t: number, w: number, _: any, dt: number)
		local horn = s.Giant:top("Head", -0.6)
		local k = D.span(w, 0.25, 0.5)
		local bow = D.span(w, 0.25, 0.95)
		for index, color in { "ff4a5e", "ffa02e", "ffe93a", "4aea6a", "3ab8ff", "b05aff" } do
			local last: Vector3?
			for step = 0, 6 do
				local a = math.pi * (step / 6) * bow
				local far = (1.62 - index * 0.1) * s.R
				local spot = s.At * V(-math.cos(a) * far, math.sin(a) * far * 0.82, -0.5 * s.R)
				if last and bow > 0 then
					Glow.strip("Arch" .. index .. step, last, spot, s.R * 0.115, { Image = "Solid", Color = color, Clear = 0.12, Bright = 1.6, Soft = true })
				end
				last = spot
			end
		end
		local beat = 1 + math.sin(t * 20) * 0.1
		Glow.quad("Horn", horn, s.R * 0.9 * k * beat, s.R * 0.9 * k * beat, t, { Image = "Star", Color = "ffffff", Clear = 0, Bright = 3, Front = 2 })
		if D.tick(s, "Bits", 0.06, dt) then
			Fx.burst("Sky", s.At * V((math.random() - 0.5) * 2 * s.R, math.random() * 1.2 * s.R, 0), 2, RAINBOW[math.random(1, 7)])
		end
		if moment(s, t, w, 0.25) then
			Audio.play("Harp", 1, 1)
			s.Kick = 0.8
		end
	end,
}

Acts.Mammoth = {
	Setup = function(s: any)
		spikes(s, "IceSpike", 16, 0.8, 1.6, 4)
	end,
	Shape = function(_: any, shape: any, t: number, _: any, k: number)
		Gait.trumpet(shape, k, t)
		return nil
	end,
	Show = function(s: any, t: number, w: number, k: number, dt: number)
		erupt(s, w, 0.02, s.R * 0.7)
		local from = s.Giant:spot("Trunk3", V(0, -1, 0))
		if k > 0.05 then
			local up = from + s.At:VectorToWorldSpace(V(math.sin(t * 3) * 0.3, 1.1, 0.35)) * s.R
			breath(s, "Snow", from, up, k, s.R * 0.6, "Dust", "bfe6ff", "ffffff", t)
		end
		if D.tick(s, "Flake", 0.05, dt) then
			Fx.burst("Twinkle", s.At * V((math.random() - 0.5) * 2.4 * s.R, math.random() * 1.2 * s.R, (math.random() - 0.4) * s.R), 2, "ffffff")
		end
	end,
}

Acts.MoonWolf = {
	Shape = function(_: any, shape: any, t: number, _: any, k: number)
		Gait.add(shape, "Neck", V(0.42 * k, 0, 0))
		Gait.add(shape, "Head", V(0.3 * k, 0, 0))
		Gait.add(shape, "Tail", V(0, math.sin(t * 2.4) * 0.25, 0))
		return nil
	end,
	Show = function(s: any, t: number, w: number, k: number)
		local rise = D.out(w / 1.1)
		local eye = s.At:PointToObjectSpace(camera(s))
		local away = V(-eye.X, 0, -eye.Z).Unit
		local spot = s.At * (away * 1.5 * s.R + V(0, (0.35 + rise * 0.55) * s.R, 0))
		Glow.quad("MoonGlow", spot, s.R * 3.4, s.R * 3.4, 0, { Image = "Glow", Color = "ffe9a0", Clear = 0.35, Bright = 1.6 })
		Glow.quad("Moon", spot, s.R * 1.75, s.R * 1.75, 0, { Image = "Disc", Color = "fff6d8", Clear = 0, Bright = 2.4 })
		Glow.quad("MoonRing", spot, s.R * 2.5, s.R * 2.5, t * 0.2, { Image = "Rune", Color = "9fb6ff", Clear = 0.35, Bright = 1.8 })
		waves(s, t, k, "Halo", "cfd8ff", 1.3)
	end,
}

Acts.Tiger = {
	Shape = function(s: any, shape: any, _: any, w: number, _: any)
		local p = math.clamp((w - 0.55) / 0.4, 0, 1)
		if p > 0 and p < 1 then
			Gait.leap(shape, p)
		end
		return V(0, math.sin(p * math.pi) * 0.3 * s.R, (0.42 * D.out(p)) * s.R * (1 - D.span(w, 1.6, 2.2)))
	end,
	Show = function(s: any, t: number, w: number, k: number)
		waves(s, t, k * (1 - D.span(w, 0.5, 0.6)), "Hoop", s.Tone, 1.3)
		local age = w - 0.92
		if age > 0 and age < 0.6 then
			local at = (Workspace.CurrentCamera :: Camera).CFrame
			local mid = at.Position + at.LookVector * 14
			for index = -1, 1 do
				local side = at.RightVector * (index * 3.2)
				local grow = D.out(age / 0.12)
				local from = mid + side + at.UpVector * 7 + at.RightVector * 4
				local to = from:Lerp(mid + side - at.UpVector * 7 - at.RightVector * 4, grow)
				Glow.strip("Claw" .. index, from, to, 2.6, { Image = "Core", Color = if index == 0 then "ffffff" else "ffd27a", Clear = D.span(age, 0.2, 0.6), Bright = 3, Taper = 0.2 })
			end
		end
		if moment(s, t, w, 0.92) then
			D.impact(s)
			Audio.play("Slash", 1, 1.2)
			Fx.shake(0.8)
			s.Kick, s.Rumble = 1, 1
			D.chunks(s, V(0, 4, 0.7 * s.R), 26, s.R * 0.045, s.R * 0.7, s.R * 0.8, 16, s.Colors)
		end
	end,
}

Acts.Elephant = {
	Shape = function(_: any, shape: any, t: number, _: any, k: number)
		Gait.trumpet(shape, k, t)
		return nil
	end,
	Show = function(s: any, t: number, w: number, k: number, dt: number)
		local from = s.Giant:spot("Trunk3", V(0, -1, 0))
		local up = from + s.At:VectorToWorldSpace(V(math.sin(t * 2.4) * 0.25, 1, 0.1)) * s.R
		breath(s, "Jet", from, up, math.min(k * 1.2, 1), s.R * 0.5, "Foam", "8fdcff", "ffffff", t)
		if k > 0.3 and D.tick(s, "Drop", 0.06, dt) then
			Fx.burst("Foam", up, 3, "dff6ff", Vector3.yAxis)
		end
		for side = -1, 1, 2 do
			local foot = V(side * 0.95, 0, -0.35) * s.R
			local high = V(side * (0.95 + math.sin(t * 3) * 0.06), 1.25 * D.out((w - 0.3) / 0.5) * (1 - D.span(w, 2.6, 3.2)), -0.35) * s.R
			if w > 0.3 then
				Glow.strip("Spout" .. side, s.At * high, s.At * foot, s.R * 0.5, { Image = "Foam", Color = "8fdcff", Clear = 0.15, Bright = 2, Speed = 2.4 }, s.R * 0.2)
				Glow.quad("SpoutTop" .. side, s.At * high, s.R * 0.7, s.R * 0.45, t, { Image = "Puff", Color = "dff6ff", Clear = 0.2, Bright = 1.6 })
			end
		end
	end,
}

return Acts
