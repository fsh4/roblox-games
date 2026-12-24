--!strict
local client = script.Parent.Parent
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Audio = require(client.Sound)
local Acts = require(script.Parent.Acts)
local D = require(script.Parent.Director)

local V = Vector3.new
local Moves = {}
local VOICE, CALL, CLOSE = 0.15, 1.15, 1.75

function Moves.measure(s: any): (Vector3, Vector3)
	s.Giant:pose(s.At * CFrame.Angles(0, math.pi, 0), {})
	local low: Vector3, high: Vector3 = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, bone in s.Giant.Bones do
		local half = bone.Part.Size / 2
		local frame = s.Giant.At[bone.Name] * bone.Centre
		for index = 0, 7 do
			local corner = V(if index % 2 == 0 then half.X else -half.X, if index // 2 % 2 == 0 then half.Y else -half.Y, if index // 4 == 0 then half.Z else -half.Z)
			local spot: Vector3 = s.At:PointToObjectSpace(frame * corner)
			low, high = low:Min(spot), high:Max(spot)
		end
	end
	return low, high
end

function Moves.play(s: any, t: number, u: number, slam: number, pose: number, dt: number)
	local row = s.Hero
	local act = Acts[row.Name]
	local r = s.R
	local w = u - slam
	local k = D.span(w, VOICE, VOICE + 0.25) * (1 - D.span(w, 1.35, 1.7)) + 0.7 * D.span(w, CLOSE + 0.2, CLOSE + 0.45) * (1 - D.span(w, CLOSE + 1.1, CLOSE + 1.45))
	local rest = -s.Low3.Y
	local lift = 0
	local shape: any = Gait.stand(t, if u < 0 then 0.6 else 1.2)
	if u < 0 then
		shape.Head = V(-0.22 + 0.2 * D.span(u, -0.7, -0.4), 0, 0)
	elseif w < 0 then
		local p = u / slam
		if row.Enter == "Rise" then
			lift = -0.75 * r * (1 - D.out(p * 1.3)) + D.hump(p) * 0.2 * r
		elseif row.Enter == "Fly" then
			lift = 0.55 * r * (1 - p * p) + 0.1 * r
			shape.WingR, shape.WingL = V(0, 0, 0.9 - p * 1.5), V(0, 0, -0.9 + p * 1.5)
		else
			lift = (1 - (2 * p - 1) ^ 2) * 0.42 * r
			shape = Gait.leap(shape, p)
		end
	else
		local sink = D.hump(w / 0.34)
		lift = -sink * 0.045 * r
		if row.Enter == "Fly" then
			lift += 0.1 * r + math.sin(w * 2.6) * 0.03 * r
		end
		shape.Body = (shape.Body or Vector3.zero) + V(-sink * 0.12, 0, 0)
	end
	local out = if act.Shape then act.Shape(s, shape, t, w, k) else nil
	if w > 0 and not act.Quiet then
		Gait.roar(shape, math.min(k, 1), t)
	end
	local push: Vector3 = out or Vector3.zero
	D.act(s, push.X, rest + lift + push.Y, push.Z, math.pi + math.sin(t * 0.8) * 0.05, shape, dt)
	s.Voice = if w > 0 then math.min(k, 1) else 0
	if w > 0 then
		if act.Show then
			act.Show(s, t, w, k, dt)
		end
		if k > 0.6 and D.tick(s, "Voice", 0.12, dt) then
			Fx.shake(0.16)
		end
	end
	if D.at(s, t - w + VOICE) then
		Audio.play(row.Voice, row.Pitch or 1, 1.2)
		Fx.shake(0.45)
	end
	if D.at(s, t - w + CALL) then
		Audio.play(row.Call, 1, 1)
	end
end

return Moves
