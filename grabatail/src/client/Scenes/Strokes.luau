--!strict
local Workspace = game:GetService("Workspace")

local client = script.Parent.Parent
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Glow = require(script.Parent.Glow)

local V = Vector3.new
local Strokes = {}

function Strokes.out(k: number): number
	return D.out(math.clamp(k, 0, 1))
end

function Strokes.moment(s: any, t: number, w: number, when: number): boolean
	return D.at(s, t - w + when)
end

function Strokes.mouth(s: any): (Vector3, Vector3)
	local head = s.Giant.At.Head
	local mid = (s.Giant:eye(1) + s.Giant:eye(-1)) / 2
	local face = head.LookVector
	return mid + face * 0.09 * s.R - head.UpVector * 0.07 * s.R, face
end

function Strokes.waves(s: any, t: number, k: number, image: string, color: string, reach: number)
	if k < 0.02 then
		return
	end
	local from, face = Strokes.mouth(s)
	for index = 1, 4 do
		local p = (t * 1.7 + index / 4) % 1
		local wide = s.R * (0.16 + p * 1.25)
		Glow.quad("Wave" .. index, from + face * p * s.R * reach, wide, wide, index, { Image = image, Color = if index % 2 == 0 then "ffffff" else color, Clear = 1 - (1 - p) * k * 0.85, Bright = 2, Front = 4 })
	end
end

function Strokes.breath(s: any, key: string, from: Vector3, to: Vector3, k: number, wide: number, image: string, color: string, hot: string, t: number)
	if k < 0.02 then
		return
	end
	local tip = from:Lerp(to, k)
	Glow.strip(key .. "A", tip, from, wide, { Image = image, Color = color, Clear = 0.1, Bright = 2.2, Speed = 2.6, Tile = s.R * 0.9, Front = 3 }, wide * 0.16)
	Glow.strip(key .. "B", tip, from, wide * 0.62, { Image = "Core", Color = hot, Clear = 0.1, Bright = 2.6, Speed = 3.4, Tile = s.R * 0.7, Front = 4 }, wide * 0.1)
	Glow.quad(key .. "C", from, wide * 0.6, wide * 0.6, t * 5, { Image = "Glow", Color = hot, Clear = 0.1, Bright = 3, Front = 5 })
	Glow.quad(key .. "D", tip, wide * 1.7, wide * 1.7, t * 4, { Image = "Plasma", Color = color, Clear = 0.15, Bright = 2.4, Front = 3 })
end

function Strokes.pop(s: any, key: string, spot: Vector3, age: number, wide: number, image: string, color: string)
	if age < 0 or age > 0.7 then
		return
	end
	local size = wide * Strokes.out(age / 0.35)
	Glow.quad(key, spot, size, size, age, { Image = image, Color = color, Clear = math.clamp((age - 0.15) / 0.55, 0, 1), Bright = 3 })
	Glow.quad(key .. "In", spot, size * 0.5, size * 0.5, 0, { Image = "Glow", Color = "ffffff", Clear = math.clamp(age / 0.4, 0, 1), Bright = 3 })
end

function Strokes.bolt(s: any, key: string, spot: Vector3, age: number, color: string)
	if age < 0 or age > 0.42 then
		return
	end
	local on = math.floor(age * 28) % 3 ~= 1
	local top = spot + V(s.R * 0.25, s.R * 2.3, -s.R * 0.2)
	Glow.strip(key, spot, top, s.R * 0.62, { Image = "Arc", Color = "ffffff", Clear = if on then 0 else 1, Bright = 3 })
	Glow.strip(key .. "Hue", spot, top, s.R * 1.05, { Image = "Arc", Color = color, Clear = if on then 0.25 else 1, Bright = 2 })
	Glow.quad(key .. "Foot", spot, s.R * 1.1, s.R * 0.5, 0, { Image = "Glow", Color = color, Clear = age / 0.42, Bright = 3 })
end

function Strokes.strike(s: any, t: number, w: number, when: number, loud: number)
	if Strokes.moment(s, t, w, when) then
		Audio.play("Thunder", 1 + math.random() * 0.15, loud)
		Fx.shake(0.5)
		s.Kick = math.max(s.Kick, 0.5)
	end
end

function Strokes.wild(shape: any, t: number, k: number)
	Gait.add(shape, "WingR", V(0, 0, 0.5 * k + math.sin(t * 9) * 0.12 * k))
	Gait.add(shape, "WingL", V(0, 0, -0.5 * k - math.sin(t * 9) * 0.12 * k))
end

function Strokes.camera(s: any): Vector3
	return (Workspace.CurrentCamera :: Camera).CFrame.Position
end

function Strokes.spikes(s: any, name: string, count: number, near: number, far: number, size: number)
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

function Strokes.erupt(s: any, w: number, when: number, sink: number)
	for _, row in s.Spikes do
		local p = Strokes.out((w - when - row.Wait) / 0.3)
		D.move(row.Rows, s.At * CFrame.new(row.Spot.X, -sink * (1 - p) - (if p <= 0 then 900 else 0), row.Spot.Z) * CFrame.Angles(0, row.Lean, 0) * CFrame.Angles(0.3, 0, 0))
	end
end

return Strokes
