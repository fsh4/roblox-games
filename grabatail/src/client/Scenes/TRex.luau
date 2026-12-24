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

local function flash(s: any, seed: number, x: number, sound: number?)
	D.bolt(s, V(x, 460, -620), V(x + 40, 20, -640), seed, 9)
	D.tint(D.White, -0.2, 0.7, 0.16)
	Fx.shake(0.4)
	if sound then
		Audio.play("Thunder", 1, sound)
	end
end

function shots.Steps(s: any, u: number, k: number, dt: number)
	if D.cue(s, "ink") then
		s.Giant:ink(Color3.fromRGB(8, 20, 20), Color3.fromRGB(255, 120, 60))
		s.Giant:face("Mad")
	end
	D.panel(s, "Moonface", V(-60, 300, -900), 620, 0.12, "c9ffe0")
	local p = u * 5.2 + 1.2
	D.pose(s, -24, 0, -330 + u * 74, PI - 0.1, Gait.biped(p, 0.9))
	D.steps(s, u, 0.6, "4d6b5d", "Stomp", 1.2, 16)
	local lit = u > 0.55 and u < 0.68 or u > 0.8 and u < 0.86
	if D.cue(s, "bolt", u > 0.55) then
		flash(s, 4, 150, 1)
	elseif not lit then
		D.dark()
		D.tint(nil, -0.35, 0.22, -0.02)
	end
	D.stand(s, 0, 0, 0, 0, 0, Pose.brace(s.Clock), false)
	D.look(s, V(5 - k, 2.6, 15 - k * 3), V(-4, 38 + k * 6, -150), 72 - k * 5, dt, 0.03)
end

function shots.Eye(s: any, u: number, k: number, dt: number)
	if D.cue(s, "eye") then
		D.panel(s, "Moonface", nil, 1, 1)
		s.Giant:ink(nil)
		s.Giant:rim(Color3.fromRGB(150, 255, 200))
		s.Giant:face("Shut")
		D.dark()
		D.tint(nil, -0.05, 0.2, 0)
		Audio.play("Growl", 0.8, 1)
	end
	local shape = Gait.stand(s.Clock)
	shape.Head = V(-0.1 + sin(s.Clock * 5) * 0.02, 0.18, 0)
	shape.Jaw = V(-0.1 - 0.1 * D.hump(k), 0, 0)
	D.pose(s, 0, 0, 0, 0, shape)
	if D.cue(s, "open", u > 0.38) then
		s.Giant:face("Mad")
		Audio.play("Heart", 0.8)
		Fx.shake(0.5)
		Fx.burst("Flare", s.Giant:eye(1.4), 1, "ff5a3a")
	end
	local eye = D.near(s, s.Giant:eye(1))
	D.look(s, eye + V(30 - k * 12, 3, -62 + k * 14), eye + V(-10, -7, 0), 48 - k * 6, dt, -0.06)
end

function shots.Roar(s: any, u: number, k: number, dt: number)
	local open = D.ease((u - 0.2) / 0.2)
	local dip = D.out(u / 0.4)
	local shape = Gait.biped(0.6, 0.2)
	shape.Body = V(-0.28 * dip, 0, 0)
	shape.Neck = V(-0.3 * dip, 0, 0)
	shape.Head = V(-0.1 * dip, 0, 0)
	shape.WingR, shape.WingL = V(0.7 * open, 0, 0), V(0.7 * open, 0, 0)
	Gait.roar(shape, open, s.Clock)
	D.pose(s, 14, 0, -182, PI + 0.12, shape)
	if D.cue(s, "stomp") then
		D.quake(s, 0, -130, 300, 14, "8fae98", "Stomp", 1.4)
		D.chunks(s, V(0, 2, -110), 22, 6, 90, 60, 30, { "2c5238", "3c6a4a", "6b4a32" })
	end
	if D.cue(s, "roar", u > 0.24) then
		Audio.play("BigRoar", 1, 1.3)
		Fx.shake(1)
		flash(s, 9, -170)
	end
	if u > 0.42 then
		D.dark()
		D.tint(nil, 0, 0.14, 0)
	end
	if u > 0.24 and D.every(s, 0.09, dt) then
		Fx.shake(0.6)
		local mouth = s.Giant:spot("Jaw", V(0, 1.5, -9))
		Fx.burst("Blast", mouth, 6, "dff5e6", s.At:VectorToWorldSpace(V(-0.1, -0.5, 1)))
		Fx.burst("Leaves", s.At * V(0, 10, -30), 5, "4f9a4a")
		if s.Glint > 0 and math.random() < 0.4 then
			Fx.burst("Shock", mouth, 1, "e8fff2")
		end
	end
	local slide = D.out((u - 0.3) / 0.8) * 9
	D.stand(s, 0, 0.3 * open, slide, 0, 0.45 * open, if u > 0.3 then Pose.flail(s.Clock * 0.8) else Pose.brace(s.Clock), false)
	D.look(s, V(-7 - k * 2, 2.4, 24 + k * 3), V(4, 44 - k * 4, -90), 74 + open * 6, dt, -0.05)
end

function shots.Ride(s: any, u: number, k: number, dt: number)
	if D.cue(s, "ride") then
		D.dark()
		D.tint(nil, 0.05, 0.1, 0)
		s.Giant:face("Mad")
	end
	D.hero(s, u, k, dt, { Gait = Gait.biped, Rate = 8.4, Speed = 200, High = 0, Dust = "6f8f7a", Trail = { "8dff9a", "ffffff", "ffe27a" }, Spark = "Leaves", Bob = 2 })
end

function shots.Bite(s: any, u: number, k: number, dt: number)
	if D.cue(s, "bite") then
		D.calm()
		s.Giant:rim(Color3.fromRGB(255, 120, 90))
		Audio.play("BigRoar", 1.25, 0.9)
	end
	local reach = D.ease(u / (s.Long * 0.78))
	local shape = Gait.biped(s.Clock * 9, 1 - reach * 0.6)
	shape.Body = V(-0.3 * reach, 0, 0)
	shape.Neck = V(-0.45 * reach, 0, 0)
	shape.Head = V(0.25 * reach, 0, sin(s.Clock * 20) * 0.03)
	shape.Jaw = V(-1.05 * math.min(1, reach * 1.6) + 1.05 * D.ease((k - 0.74) / 0.16), 0, 0)
	D.pose(s, 0, -24 * reach, -330 + reach * 216, PI, shape)
	D.steps(s, u, 0.34, "6f8f7a", "Stomp", 1)
	local mouth = D.head(s)
	D.look(s, V(0, 40 + reach * 18, 0), mouth + V(0, -12, 40), 62 + reach * 26, dt, sin(u * 20) * 0.02)
	if D.cue(s, "snap", k > 0.86) then
		Audio.play("Snap", 0.8, 1.2)
		Fx.shake(1)
	end
	D.wash("06100e", (k - 0.8) / 0.1)
end

return {
	Name = "TRex", Theme = "Rain", Size = 5, Tone = "a8ffb8", Mist = "06100e", Colors = { "7be84a", "ffffff", "ffe27a", "b8ffcf" }, Grab = "Stomp",
	Scatter = {
		{ Names = { "FernTree", "JungleTree" }, Count = 26, Near = 260, Far = 560, Size = { 1.6, 2.6 }, Seed = 5 },
		{ Names = { "Fern", "DarkFern", "MossRock", "Bush" }, Count = 22, Near = 40, Far = 210, Size = { 1.4, 2.8 }, Seed = 9, Lane = 60 },
	},
	Props = { { Name = "Ribs", X = -120, Z = -210, Size = 1.6, Yaw = 0.6 }, { Name = "Ribs", X = 170, Z = -60, Size = 1.5, Yaw = 2 } },
	Shots = shots,
	Road = { { "Grab", 0.7 }, { "Steps", 1.35 }, { "Eye", 0.85 }, { "Roar", 1.45 }, { "Ride", 1.4 }, { "Bite", 0.95 }, { "Back", 0.9 } },
	Long = { { "Steps", 1.3 }, { "Eye", 0.8 }, { "Roar", 1.4 }, { "Ride", 1.4 }, { "Bite", 0.95 } },
	Short = { { "Roar", 1.2 }, { "Bite", 0.9 } },
	Quick = { { "Grab", 0.45 }, { "Ride", 1.3 }, { "Back", 0.7 } },
} :: D.Film
