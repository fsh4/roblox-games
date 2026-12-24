--!strict
export type Shape = { [string]: Vector3 }

local Gait = {}
local sin, cos, max = math.sin, math.cos, math.max
local v = Vector3.new

local function tail(shape: Shape, p: number, side: number, lift: number)
	shape.Tail = v(lift + sin(p) * side * 0.4, sin(p * 0.5) * side, 0)
	shape.Tail2 = v(lift * 0.7 + sin(p - 0.8) * side * 0.5, sin(p * 0.5 - 0.7) * side, 0)
	shape.Tail3 = v(lift * 0.5 + sin(p - 1.6) * side * 0.6, sin(p * 0.5 - 1.4) * side * 1.2, 0)
	shape.Tail4 = v(lift * 0.4 + sin(p - 2.4) * side * 0.7, sin(p * 0.5 - 2.1) * side * 1.4, 0)
end

local function trunk(shape: Shape, p: number, k: number)
	shape.Trunk = v(0.25 * k + sin(p) * 0.18 * k, sin(p * 0.5) * 0.2 * k, 0)
	shape.Trunk2 = v(0.1 * k + sin(p - 0.8) * 0.26 * k, sin(p * 0.5 - 0.6) * 0.24 * k, 0)
	shape.Trunk3 = v(sin(p - 1.6) * 0.34 * k, sin(p * 0.5 - 1.2) * 0.3 * k, 0)
	shape.EarR = v(0, -(0.35 + sin(p) * 0.4) * k, 0)
	shape.EarL = v(0, (0.35 + sin(p) * 0.4) * k, 0)
end

local function leg(shape: Shape, key: string, side: string, p: number, amount: number, flex: number)
	shape["Leg" .. key .. side] = v(sin(p) * amount, 0, 0)
	shape["Shin" .. key .. side] = v(-max(0, cos(p + 0.25)) * flex, 0, 0)
end

function Gait.gallop(p: number, k: number?): Shape
	local a = k or 1
	local shape: Shape = {
		Body = v(sin(p + 1.2) * 0.14 * a, 0, 0),
		Neck = v(-sin(p + 1.4) * 0.12 * a, 0, 0),
		Head = v(-sin(p + 1.1) * 0.12 * a, 0, 0),
		Jaw = v(-0.16 - max(0, sin(p)) * 0.14, 0, 0),
	}
	leg(shape, "F", "R", p, 0.95 * a, 1.35 * a)
	leg(shape, "F", "L", p + 0.6, 0.95 * a, 1.35 * a)
	leg(shape, "B", "R", p + 2.5, 0.95 * a, 1.2 * a)
	leg(shape, "B", "L", p + 3.1, 0.95 * a, 1.2 * a)
	tail(shape, p, 0.3, 0.1)
	trunk(shape, p, a)
	return shape
end

function Gait.walk(p: number, k: number?): Shape
	local a = k or 1
	local shape: Shape = {
		Body = v(sin(p * 2) * 0.03, 0, sin(p) * 0.04) * a,
		Neck = v(-sin(p * 2 + 0.6) * 0.07 * a, sin(p) * 0.05, 0),
		Head = v(-sin(p * 2 + 0.2) * 0.06 * a, -sin(p) * 0.05, 0),
	}
	leg(shape, "F", "R", p, 0.5 * a, 0.85 * a)
	leg(shape, "F", "L", p + math.pi, 0.5 * a, 0.85 * a)
	leg(shape, "B", "R", p + math.pi * 1.5, 0.45 * a, 0.7 * a)
	leg(shape, "B", "L", p + math.pi * 0.5, 0.45 * a, 0.7 * a)
	tail(shape, p, 0.22, 0)
	trunk(shape, p, 0.5 * a)
	return shape
end

function Gait.biped(p: number, k: number?): Shape
	local a = k or 1
	local shape: Shape = {
		Body = v(-0.12 * a + sin(p * 2) * 0.05 * a, sin(p) * 0.06 * a, sin(p) * 0.07 * a),
		Neck = v(0.1 * a - sin(p * 2 + 0.5) * 0.09 * a, -sin(p) * 0.06 * a, 0),
		Head = v(0.04 - sin(p * 2) * 0.07 * a, 0, -sin(p) * 0.05 * a),
		Jaw = v(-0.12 - max(0, sin(p)) * 0.16 * a, 0, 0),
		WingR = v(sin(p * 2) * 0.25 * a, 0, 0),
		WingL = v(sin(p * 2 + 1) * 0.25 * a, 0, 0),
	}
	for index, side in { "R", "L" } do
		local q = p + (index - 1) * math.pi
		leg(shape, "B", side, q, 0.72 * a, 1.05 * a)
		shape["FootB" .. side] = v(-(shape["LegB" .. side].X + shape["ShinB" .. side].X) * 0.75, 0, 0)
	end
	tail(shape, p, 0.2, 0.06)
	return shape
end

function Gait.fly(p: number, k: number?): Shape
	local a = k or 1
	local shape: Shape = {
		Body = v(sin(p + 2) * 0.05 * a, 0, 0),
		Neck = v(-0.5 - sin(p + 0.6) * 0.1, 0, 0),
		Head = v(0.4 + sin(p) * 0.08, 0, 0),
		Jaw = v(-0.14, 0, 0),
		WingR = v(0, 0, 0.16 + sin(p) * 0.75 * a), WingL = v(0, 0, -0.16 - sin(p) * 0.75 * a),
		TipR = v(0, 0, sin(p - 1.1) * 0.7 * a), TipL = v(0, 0, -sin(p - 1.1) * 0.7 * a),
	}
	for index, side in { "R", "L" } do
		local late = (index - 1) * 0.4
		shape["LegF" .. side] = v(-0.75 + sin(p - late) * 0.1, 0, 0)
		shape["ShinF" .. side] = v(-0.8, 0, 0)
		shape["LegB" .. side] = v(-1 + sin(p - 0.5 - late) * 0.1, 0, 0)
		shape["ShinB" .. side] = v(-0.5, 0, 0)
	end
	tail(shape, p * 0.7, 0.24, 0)
	return shape
end

function Gait.stand(t: number, k: number?): Shape
	local a = k or 1
	local shape: Shape = {
		Body = v(sin(t * 1.8) * 0.015 * a, 0, 0),
		Neck = v(sin(t * 1.8 - 0.4) * 0.04 * a, sin(t * 0.8) * 0.05 * a, 0),
		Head = v(sin(t * 1.8 - 0.8) * 0.03 * a, sin(t * 0.8 - 0.5) * 0.06 * a, 0),
		WingR = v(0, 0, sin(t * 1.8) * 0.06), WingL = v(0, 0, -sin(t * 1.8) * 0.06),
	}
	tail(shape, t * 2.6, 0.2 * a, 0)
	trunk(shape, t * 2, 0.5 * a)
	return shape
end

function Gait.rear(shape: Shape, k: number, t: number): Shape
	local kick = sin(t * 11) * 0.35 * k
	shape.Body = v(0.75 * k, 0, 0)
	shape.Neck = v(-0.3 * k, 0, 0)
	shape.Head = v(-0.25 * k, 0, 0)
	shape.LegFR, shape.LegFL = v(0.7 * k + kick, 0, 0), v(0.7 * k - kick, 0, 0)
	shape.ShinFR, shape.ShinFL = v(-1.25 * k + kick, 0, 0), v(-1.25 * k - kick, 0, 0)
	shape.LegBR, shape.LegBL = v(-0.62 * k, 0, 0), v(-0.5 * k, 0, 0)
	shape.ShinBR, shape.ShinBL = v(-0.12 * k, 0, 0), v(-0.2 * k, 0, 0)
	return shape
end

function Gait.leap(shape: Shape, k: number): Shape
	local out = sin(k * math.pi)
	local down = max(0, k - 0.6) * 2.5
	shape.Body = v(0.45 - k * 0.95, 0, 0)
	shape.LegFR, shape.LegFL = v(0.5 + out * 0.9, 0, 0), v(0.3 + out * 0.95, 0, 0)
	shape.ShinFR, shape.ShinFL = v(-1.3 * (1 - out * 0.7) * (1 - down * 0.7), 0, 0), v(-1.1 * (1 - out * 0.7) * (1 - down * 0.7), 0, 0)
	shape.LegBR, shape.LegBL = v(-1 + down * 1.3, 0, 0), v(-0.85 + down * 1.2, 0, 0)
	shape.ShinBR, shape.ShinBL = v(-0.25 - down * 0.8, 0, 0), v(-0.35 - down * 0.8, 0, 0)
	shape.Neck = v(-0.12 + k * 0.4, 0, 0)
	shape.Head = v(0.05 + k * 0.3, 0, 0)
	return shape
end

function Gait.roar(shape: Shape, k: number, t: number): Shape
	local shiver = sin(t * 41) * 0.025 * k
	shape.Jaw = v(-0.85 * k + shiver * 2, 0, 0)
	shape.Head = (shape.Head or Vector3.zero) + v(0.34 * k + shiver, shiver, 0)
	shape.Neck = (shape.Neck or Vector3.zero) + v(0.16 * k, sin(t * 9) * 0.05 * k, 0)
	return shape
end

function Gait.trumpet(shape: Shape, k: number, t: number): Shape
	local shiver = sin(t * 37) * 0.04 * k
	shape.Trunk = v(1.05 * k + shiver, 0, 0)
	shape.Trunk2 = v(1.15 * k + shiver, 0, 0)
	shape.Trunk3 = v(0.55 * k - shiver, 0, 0)
	shape.EarR = v(0, -1.05 * k - sin(t * 16) * 0.12 * k, 0)
	shape.EarL = v(0, 1.05 * k + sin(t * 16) * 0.12 * k, 0)
	shape.Head = (shape.Head or Vector3.zero) + v(0.3 * k, 0, 0)
	return shape
end

function Gait.add(shape: Shape, key: string, turn: Vector3): Shape
	shape[key] = (shape[key] or Vector3.zero) + turn
	return shape
end

function Gait.mix(a: Shape, b: Shape, k: number): Shape
	local shape: Shape = {}
	for key, turn in a do
		shape[key] = turn:Lerp(b[key] or Vector3.zero, k)
	end
	for key, turn in b do
		if not a[key] then
			shape[key] = turn * k
		end
	end
	return shape
end

return Gait
