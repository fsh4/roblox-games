--!strict
local client = script.Parent.Parent
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Pose = require(client.Pose)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)

local V = Vector3.new
local PI = math.pi
local sin = math.sin
local shots: { [string]: D.Shot } = {}

function shots.Dark(s: any, u: number, k: number, dt: number)
	if D.cue(s, "ink") then
		s.Giant:ink(Color3.fromRGB(3, 14, 9), Color3.fromRGB(230, 255, 90))
		s.Giant:face("Shut")
		Audio.play("Growl", 0.9, 1)
	end
	local shape = Gait.walk(s.Clock * 3, 0.7)
	shape.Neck = V(-0.2, 0, 0)
	shape.Head = V(0.1, 0, 0)
	D.pose(s, 0, -6, -250 + u * 36, PI, shape)
	local blink = u > 0.95 and u < 1.04
	s.Giant:face(if u < 0.4 or blink then "Shut" else "Mad")
	if D.cue(s, "open", u > 0.4) then
		Audio.play("Heart", 0.8, 1)
		Fx.shake(0.4)
		for _, side in { 0.8, -0.8 } do
			Fx.burst("Flare", s.Giant:eye(side), 1, "e4ff5a")
		end
	end
	if D.cue(s, "birds", u > 0.7) then
		Fx.burst("Leaves", s.At * V(0, 30, -110), 24, "3f8a44")
	end
	D.tint(nil, -0.1, 0.24, -0.05)
	D.stand(s, 0, 0, 0, 0, 0, Pose.brace(s.Clock), false)
	D.look(s, V(5 - k, 2.4, 14 - k * 3), V(0, 32, -130), 66 - k * 14, dt, 0.03)
end

function shots.Stalk(s: any, u: number, k: number, dt: number)
	if D.cue(s, "stalk") then
		s.Giant:ink(nil)
		s.Giant:face("Mad")
		s.Giant:rim(Color3.fromRGB(230, 255, 140))
		D.tint(nil, 0.08, 0.14, 0)
		Audio.play("Growl", 1.2, 0.9)
	end
	local shape = Gait.walk(s.Clock * 4.4, 0.9)
	local crouch = D.ease((k - 0.55) / 0.35)
	shape.Neck = V(-0.4, 0.1, 0)
	shape.Head = V(0.36, -0.1, 0)
	shape.Body = V(0.05 * crouch, 0, sin(s.Clock * 4.4) * 0.05)
	for _, side in { "R", "L" } do
		shape["LegF" .. side] += V(0.5 * crouch, 0, 0)
		shape["ShinF" .. side] += V(-0.95 * crouch, 0, 0)
	end
	D.pose(s, -46 + u * 20, -8 * crouch, -120 + u * 26, PI - 0.7, shape)
	D.steps(s, u, 0.62, "2f6a3c", "Stomp", 0.5, 5)
	local head = D.head(s)
	D.look(s, head + V(74 - k * 22, -22, 104 - k * 30), head + V(-12, -4, -30), 54 - k * 4, dt, -0.04)
end

function shots.Pounce(s: any, u: number, k: number, dt: number)
	if D.cue(s, "pounce") then
		Audio.play("Sweep", 0.7, 1.2)
		Audio.play("TigerRoar", 0.9, 0.9)
		Fx.shake(0.6)
	end
	local slow = k + 0.08 * sin(k * PI * 2)
	local shape = Gait.leap({ Tail = V(0.2, 0.2, 0), Tail2 = V(0.2, 0.2, 0), Tail3 = V(0.2, 0, 0) }, slow)
	shape.Jaw = V(-0.8 * D.hump(slow * 1.2), 0, 0)
	D.pose(s, 0, 4 + sin(slow * PI) * 74, -250 + slow * 250, PI, shape)
	D.tint(nil, -0.25 + 0.3 * math.abs(k - 0.5), 0.2, 0)
	if D.every(s, 0.07, dt) then
		Fx.burst("Leaves", s.At * V(math.random(-50, 50), 30, -60 + k * 60), 6, "5fb84a")
	end
	D.stand(s, 0, 0, 2, 0, 0.7 * D.ease(k * 1.6), Pose.flail(s.Clock * 0.35), false)
	D.look(s, V(-12, 2, 20), V(2, 34 + sin(k * PI) * 52, -90 + k * 66), 80, dt, -0.08 + k * 0.14)
end

function shots.Claw(s: any, u: number, k: number, dt: number)
	local swipe = D.ease((u - 0.16) / 0.12)
	local shape = Gait.stand(s.Clock)
	shape.Body = V(0.3, 0.2, 0)
	shape.LegFR = V(1.5 - swipe * 1.4, 0.3 - swipe * 1.2, -0.5 + swipe * 0.7)
	shape.ShinFR = V(-0.5 + swipe * 0.3, 0, 0)
	shape.LegBR, shape.LegBL = V(-0.3, 0, 0), V(-0.3, 0, 0)
	shape.Jaw = V(-0.7, 0, 0)
	D.pose(s, 0, -4, -86, PI, shape)
	D.look(s, V(0, 26, 24), V(0, 54, -60), 74, dt, 0)
	if D.cue(s, "slash", u > 0.2) then
		Audio.play("Slash", 0.9, 1.4)
		Audio.play("Sweep", 1.6, 0.8)
		Fx.shake(1)
	end
	local cut = math.clamp((u - 0.2) / 0.1, 0, 1)
	local fade = D.ease((u - 0.42) / 0.3)
	if u > 0.2 then
		D.panel(s, "Claws", V(0, 28, 8), 9 + cut * 9, 0.02 + fade * 0.98, if u < 0.28 then "ffffff" else "e4ff7a", -0.5)
	end
	D.tint(nil, if u > 0.2 and u < 0.3 then -1 else 0.05, if u > 0.2 and u < 0.3 then 1.2 else 0.14, 0)
end

function shots.Ride(s: any, u: number, k: number, dt: number)
	if D.cue(s, "ride") then
		D.panel(s, "Claws", nil, 1, 1)
		D.tint(nil, 0.1, 0.1, 0)
		s.Giant:ink(nil)
		s.Giant:face("Mad")
	end
	D.hero(s, u, k, dt, { Gait = Gait.gallop, Rate = 10, Speed = 220, High = 0, Dust = "4f8f56", Trail = { "ffb03a", "ffffff", "ffb03a" }, Spark = "Leaves", Bob = 5, Back = 26 })
end

function shots.Roar(s: any, u: number, k: number, dt: number)
	if D.cue(s, "roar") then
		D.calm()
		D.panel(s, "Claws", nil, 1, 1)
		s.Giant:face("Mad")
		Audio.play("TigerRoar", 1, 1.4)
	end
	local open = D.ease((u - 0.08) / 0.2)
	local near = D.ease(k) ^ 1.5
	local shape = Gait.stand(s.Clock, 0.4)
	shape.Neck = V(-0.15, 0, 0)
	Gait.roar(shape, open, s.Clock)
	D.pose(s, 0, 0, -150 + near * 60, PI, shape)
	if u > 0.12 and D.every(s, 0.08, dt) then
		Fx.shake(0.8)
		Fx.burst("Blast", s.Giant:spot("Jaw", V(0, 0, -2)), 5, "f2ffd0", s.At:VectorToWorldSpace(V(0, -0.1, 1)))
		Fx.burst("Leaves", s.At * V(math.random(-30, 30), 30, -40), 4, "6fcf4a")
	end
	if D.cue(s, "ring", u > 0.16) then
		Fx.burst("Shock", s.Giant:spot("Jaw", V(0, 0, -2)), 1, "ffffff")
	end
	local head = D.head(s)
	D.look(s, V(0, 40, 10), head + V(0, 2, 0), 62 + near * 14, dt, sin(u * 22) * 0.02)
	D.wash("eaffd0", (k - 0.78) / 0.2)
end

return {
	Name = "Tiger", Theme = "Grove", Size = 10.5, Tone = "ffc65a", Mist = "eaffd0", Colors = { "ffb03a", "ffffff", "8fe04a", "ffe27a" }, Grab = "Growl",
	Scatter = {
		{ Names = { "JungleTree", "Palm", "FernTree" }, Count = 26, Near = 270, Far = 580, Size = { 1.6, 2.8 }, Seed = 22 },
		{ Names = { "Bush", "Fern", "MossRock", "Mushroom" }, Count = 24, Near = 36, Far = 200, Size = { 1.2, 2.4 }, Seed = 13, Lane = 50 },
	},
	Shots = shots,
	Road = { { "Grab", 0.7 }, { "Dark", 1.3 }, { "Stalk", 1.1 }, { "Pounce", 1.2 }, { "Claw", 0.75 }, { "Ride", 1.4 }, { "Roar", 1 }, { "Back", 0.9 } },
	Long = { { "Dark", 1.25 }, { "Stalk", 1.05 }, { "Pounce", 1.2 }, { "Claw", 0.7 }, { "Ride", 1.4 }, { "Roar", 1 } },
	Short = { { "Pounce", 1.1 }, { "Claw", 0.65 }, { "Roar", 0.8 } },
	Quick = { { "Grab", 0.45 }, { "Ride", 1.3 }, { "Back", 0.7 } },
} :: D.Film
