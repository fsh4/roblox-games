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

local function sun(s: any, x: number, y: number, size: number)
	D.panel(s, "Moonface", V(x, y, -900), size, 0, "ffd27a")
end

function shots.March(s: any, u: number, k: number, dt: number)
	if D.cue(s, "ink") then
		s.Giant:ink(Color3.fromRGB(74, 28, 30))
	end
	sun(s, 30, 190, 620)
	D.pose(s, -70 + u * 46, 0, -240, -PI / 2, Gait.walk(u * 5 + 0.6, 1))
	D.steps(s, u, 0.6, "ffb870", "Stomp", 1.2, 16)
	D.stand(s, 0, 0, 0, 0, 0, Pose.brace(s.Clock), false)
	D.look(s, V(5 - k * 2, 2.4, 15 - k), V(2, 50, -170), 64 - k * 5, dt, 0.02)
end

function shots.Call(s: any, u: number, k: number, dt: number)
	if D.cue(s, "ink2") then
		s.Giant:ink(nil)
		s.Giant:rim(Color3.fromRGB(255, 220, 150))
	end
	sun(s, 260, 220, 480)
	local up = D.out(u / 0.34) * (1 - D.ease((u - 0.44) / 0.14))
	local call = D.out((u - 0.62) / 0.2)
	local shape = Gait.stand(s.Clock)
	if u < 0.62 then
		Gait.rear(shape, up, s.Clock)
		shape.Trunk = V(0.9 * up, 0, 0)
		shape.Trunk2 = V(0.8 * up, 0, 0)
	else
		Gait.trumpet(shape, call, s.Clock)
	end
	D.pose(s, 6, 0, -118, PI + 0.3, shape)
	if D.cue(s, "stomp", u > 0.56) then
		D.quake(s, 0, -84, 420, 26, "ffc98a", "Stomp", 1.5)
		D.chunks(s, V(0, 2, -76), 26, 7, 100, 70, 40, { "b8642e", "d98a3e", "8a4522" })
		Fx.shake(1)
	end
	if D.cue(s, "call", u > 0.68) then
		Audio.play("Trumpet", 1, 1.4)
		Fx.burst("Shock", s.Giant:spot("Trunk3", V(0, -4, 0)), 1, "fff2d8")
	end
	if u > 0.68 and D.every(s, 0.1, dt) then
		Fx.shake(0.5)
		Fx.burst("Blast", s.Giant:spot("Trunk3", V(0, -4, 0)), 6, "fff2d8", s.At:VectorToWorldSpace(V(0, 0.2, 1)))
	end
	local push = D.out((u - 0.56) / 0.7)
	D.stand(s, 0, D.hump((u - 0.56) / 0.6) * 3, push * 7, 0, 0.4 * push, if u > 0.56 then Pose.flail(s.Clock * 0.8) else Pose.brace(s.Clock), false)
	D.look(s, V(-7, 2.6, 23), V(3, 54, -84), 78, dt, -0.05)
end

function shots.Fountain(s: any, u: number, k: number, dt: number)
	if D.cue(s, "water") then
		Audio.play("Geyser", 1, 1.2)
		Audio.play("Harp", 1.1, 0.7)
	end
	sun(s, -300, 210, 420)
	D.panel(s, "Bow", V(70, 170, -520), 520, 1 - 0.8 * D.ease((u - 0.25) / 0.4))
	local shape = Gait.stand(s.Clock)
	Gait.trumpet(shape, 1, s.Clock)
	shape.Head = V(0.35, sin(s.Clock * 3) * 0.12, 0)
	D.pose(s, 30, 0, -220, PI - 0.7, shape)
	if D.every(s, 0.045, dt) then
		local tip = s.Giant:spot("Trunk3", V(0, -4, 0))
		local way = s.At:VectorToWorldSpace(V(-0.3, 1, 0.25)).Unit
		Fx.burst("Blast", tip, 9, "a9e4ff", way)
		D.chunks(s, D.near(s, tip), 6, 5, 130, 60, 6, { "5ac8ff", "a9e8ff", "ffffff", "3aa0f0" })
		Fx.burst("Twinkle", tip + V(0, 40, 0), 2, "e8fbff")
	end
	D.stand(s, 0, 0, 0, -0.3, -0.12, Pose.cheer(s.Clock), false)
	D.look(s, V(9 - k * 3, 2.6, 20 - k * 2), V(8, 64, -130), 72, dt, 0.04)
end

function shots.Ride(s: any, u: number, k: number, dt: number)
	if D.cue(s, "ride") then
		s.Giant:ink(nil)
		D.panel(s, "Bow", nil, 1, 1)
	end
	sun(s, -180, 200, 560)
	D.hero(s, u, k, dt, { Gait = Gait.gallop, Rate = 7.8, Speed = 180, High = 0, Dust = "ffb870", Trail = { "ffd27a", "ffffff", "ff9a5a" }, Spark = "Star", Bob = 3 })
end

function shots.Charge(s: any, u: number, k: number, dt: number)
	if D.cue(s, "charge") then
		D.calm()
		Audio.play("Trumpet", 1.2, 1.1)
	end
	sun(s, 0, 220, 640)
	local near = D.ease(k / 0.92) ^ 1.2
	local shape = Gait.gallop(s.Clock * 8.6, 1)
	shape.EarR, shape.EarL = V(0, -1 - sin(s.Clock * 9) * 0.3, 0), V(0, 1 + sin(s.Clock * 9) * 0.3, 0)
	shape.Trunk, shape.Trunk2 = V(0.5 + near * 0.5, 0, 0), V(0.7 * near, 0, 0)
	D.pose(s, 0, 0, -320 + near * 232, PI, shape)
	D.steps(s, u, 0.3, "ffb870", "Stomp", 1.1, 16)
	if D.every(s, 0.08, dt) then
		Fx.burst("Smoke", s.At * V(math.random(-70, 70), 6, -330 + near * 270), 5, "ffc98a")
	end
	D.look(s, V(0, 8, 14), V(0, 54, -90), 70 + near * 16, dt, sin(u * 14) * 0.03)
	D.wash("ffdca0", (k - 0.74) / 0.22)
end

return {
	Name = "Elephant", Theme = "Sunset", Size = 6.4, Tone = "ffd27a", Mist = "ffdca0", Colors = { "ffd27a", "ffffff", "ff9a5a", "ffe9b0" }, Grab = "Stomp",
	Scatter = {
		{ Names = { "Acacia", "Acacia", "Baobab" }, Count = 22, Near = 300, Far = 640, Size = { 1.8, 3 }, Seed = 25 },
		{ Names = { "DryGrass", "Termite", "Rock", "Bush" }, Count = 22, Near = 40, Far = 220, Size = { 1.4, 2.6 }, Seed = 14, Lane = 60 },
	},
	Shots = shots,
	Road = { { "Grab", 0.7 }, { "March", 1.3 }, { "Call", 1.45 }, { "Fountain", 1.25 }, { "Ride", 1.4 }, { "Charge", 0.95 }, { "Back", 0.9 } },
	Long = { { "March", 1.25 }, { "Call", 1.4 }, { "Fountain", 1.2 }, { "Ride", 1.4 }, { "Charge", 0.95 } },
	Short = { { "Call", 1.35 }, { "Charge", 0.9 } },
	Quick = { { "Grab", 0.45 }, { "Ride", 1.3 }, { "Back", 0.7 } },
} :: D.Film
