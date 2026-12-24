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

local function plume(s: any, x: number, z: number, count: number)
	local at = s.At * V(x, 4, z)
	Fx.burst("Flame", at, count, "ff7a1f", Vector3.yAxis)
	Fx.burst("Ember", at, count, "ffcf5a")
	D.chunks(s, V(x, 4, z), count, 7, 190, 60, 24, { "ff7a1f", "ffb83a", "3a0d10", "fff0a0" })
end

function shots.Boil(s: any, u: number, k: number, dt: number)
	if D.cue(s, "ink") then
		s.Giant:rim(Color3.fromRGB(255, 170, 70))
		s.Giant:face("Mad")
		Audio.play("Quake", 1, 1)
		Audio.play("Riser", 1, 0.8)
	end
	local rise = D.out((u - 0.62) / 0.75)
	local shape = Gait.fly(s.Clock * 6, 0.4 + rise * 0.6)
	if rise < 0.7 then
		shape.WingR, shape.WingL = V(0, 0, -1.1 + rise * 2.4), V(0, 0, 1.1 - rise * 2.4)
	end
	shape.Jaw = V(-0.7 * rise, 0, 0)
	D.pose(s, 0, -230 + rise * 280, -210 + rise * 14, PI + 0.3 - rise * 0.3, shape, 0.55 - rise * 0.3)
	if u < 0.62 and D.every(s, 0.1, dt) then
		Fx.shake(0.35 + u * 0.4)
		plume(s, math.random(-40, 40), -210 + math.random(-20, 20), 4)
	end
	if D.cue(s, "erupt", u > 0.62) then
		plume(s, 0, -196, 26)
		D.quake(s, 0, -200, 460, 12, "ff9a4a", "Burst", 1)
		Audio.play("DragonRoar", 1, 1.2)
		Fx.shake(1)
	end
	D.stand(s, 0, 0, 0, 0, 0.08 * rise, Pose.brace(s.Clock), false)
	D.look(s, V(-5 + k, 2.4, 15 - k), V(0, 14 + rise * 70, -150), 70 + rise * 6, dt, 0.03 + k * 0.03)
end

function shots.Fire(s: any, u: number, k: number, dt: number)
	local open = D.ease((u - 0.3) / 0.16)
	local shape = Gait.fly(s.Clock * 7, 0.8)
	shape.Neck = V(-0.55 + 0.5 * D.hump(u / 0.5) - open * 0.1, 0, 0)
	shape.Head = V(0.15 - open * 0.2, 0, 0)
	shape.Jaw = V(-0.2 - open * 0.7, 0, 0)
	D.pose(s, -26, 54 + sin(s.Clock * 7) * 5, -170, PI - 0.24, shape, 0.18)
	if D.cue(s, "breath", u > 0.12) then
		Audio.play("Riser", 1.6, 0.7)
	end
	if D.cue(s, "fire", u > 0.36) then
		Audio.play("Flames", 1, 1.3)
		Fx.shake(1)
		Fx.burst("Flare", s.Giant:spot("Jaw", V(0, 0, -6)), 1, "ffb040")
	end
	if u > 0.36 then
		Fx.shake(0.55)
		if D.every(s, 0.045, dt) then
			local mouth = s.Giant:spot("Jaw", V(0, 0.6, -5))
			local to = s.At * V(26 - k * 60, 0, -14)
			Fx.burst("Flame", mouth, 5, if math.random() < 0.4 then "ffd84a" else "ff6a1f", (to - mouth).Unit)
			Fx.burst("Ember", to, 3, "ffcf5a")
			Fx.burst("Smoke", to + V(0, 0, -20), 1, "ff8a3a")
		end
	end
	D.tint(Color3.fromRGB(255, 226, 196), 0.15, 0.12 + open * 0.1, open * 0.03)
	D.stand(s, 0, D.hump((u - 0.36) / 0.9) * 2.4, D.out((u - 0.36) / 0.9) * 7, 0, 0.4 * open, if u > 0.36 then Pose.flail(s.Clock * 0.8) else Pose.brace(s.Clock), false)
	D.look(s, V(9 + k * 2, 2.6, 23 + k * 2), V(-6, 44, -80), 74 + open * 5, dt, 0.06)
end

function shots.Loop(s: any, u: number, k: number, dt: number)
	if D.cue(s, "loop") then
		Audio.play("Sweep", 0.8, 1)
		D.tint(nil, 0.12, 0.12, 0)
	end
	local angle = -0.7 + k * 3.6
	local at = V(-150 + math.cos(angle - PI / 2) * 40 + k * 260, 120 + sin(angle) * 90, -220)
	local along = V(150, math.cos(angle) * 300, 0).Unit
	local frame = CFrame.lookAlong(s.At * at, s.At:VectorToWorldSpace(along), s.At:VectorToWorldSpace(V(0, 0.25, 1))) * CFrame.Angles(0, 0, 0.3)
	s.Giant:pose(frame, Gait.fly(s.Clock * 8, 1))
	local hand = D.hang(s, along, s.Clock)
	D.wake(s, { hand, s.Giant:spot("TipR", V(10, 0, 0)), s.Giant:spot("TipL", V(-10, 0, 0)) }, { "ffffff", "ff7a1f", "ff7a1f" })
	D.look(s, V(-10 + k * 26, 30, 40), at * V(0.5, 0.72, 0.6), 66, dt, -0.05 + k * 0.1)
	if D.every(s, 0.07, dt) then
		Fx.burst("Ember", hand, 5, "ffb84a")
	end
	if D.cue(s, "cry", k > 0.4) then
		Audio.play("DragonRoar", 1.3, 0.7)
		plume(s, -120, -340, 14)
		plume(s, 130, -330, 14)
		Audio.play("Burst", 0.8, 0.7)
	end
end

function shots.Ride(s: any, u: number, k: number, dt: number)
	D.hero(s, u, k, dt, { Gait = Gait.fly, Rate = 7.4, Speed = 190, High = 90, Trail = { "ff7a1f", "ffd84a", "ff7a1f" }, Spark = "Ember", Bob = 5, Pitch = 0.12 })
end

function shots.Dive(s: any, u: number, k: number, dt: number)
	if D.cue(s, "dive") then
		D.calm()
		Audio.play("Sweep", 0.7, 1.1)
		Audio.play("DragonRoar", 1.1, 1)
	end
	local fall = math.clamp(k / 0.84, 0, 1) ^ 1.8
	local along = V(0.1, -0.5, 0.86).Unit
	local to = V(0, 0, -96)
	local shape = Gait.fly(s.Clock * 9, 0.5)
	shape.WingR, shape.WingL = V(0, 0, 0.5 - fall * 1), V(0, 0, -0.5 + fall * 1)
	shape.Neck, shape.Head = V(-0.7, 0, 0), V(0.5, 0, 0)
	shape.Jaw = V(-0.95 * D.ease(k * 1.7), 0, 0)
	s.Giant:pose(CFrame.lookAlong(s.At * (to - along * 420 * (1 - fall)), s.At:VectorToWorldSpace(along)) * CFrame.Angles(0, 0, (1 - fall) * 0.8), shape)
	D.look(s, V(0, 3, 14), D.head(s) + V(0, -6, 0), 66 + fall * 18, dt, (1 - fall) * 0.1)
	if k > 0.45 and D.every(s, 0.05, dt) then
		Fx.burst("Flame", s.Giant:spot("Jaw", V(0, 0.4, -4)), 6, "ff8a2a", s.At:VectorToWorldSpace(along))
	end
	if D.cue(s, "hit", k > 0.74) then
		Audio.play("Flames", 1.1, 1.2)
		Fx.shake(1)
	end
	D.wash("ff8a2e", (k - 0.74) / 0.2)
end

return {
	Name = "Dragon", Theme = "Storm", Size = 4.6, Tone = "ffb24a", Mist = "ff8a2e", Colors = { "ff7a1f", "ffd84a", "ffffff", "ff4a2a" },
	Scatter = {
		{ Names = { "DarkRock", "RedRock" }, Count = 22, Near = 300, Far = 620, Size = { 3, 6 }, Seed = 7 },
		{ Names = { "DarkRock", "RedRock" }, Count = 10, Near = 70, Far = 190, Size = { 1.4, 2.6 }, Seed = 3, Lane = 60 },
	},
	Shots = shots,
	Road = { { "Grab", 0.7 }, { "Boil", 1.5 }, { "Fire", 1.4 }, { "Loop", 1.4 }, { "Ride", 1.4 }, { "Dive", 1 }, { "Back", 0.9 } },
	Long = { { "Boil", 1.45 }, { "Fire", 1.35 }, { "Loop", 1.4 }, { "Ride", 1.4 }, { "Dive", 0.95 } },
	Short = { { "Fire", 1.2 }, { "Dive", 0.95 } },
	Quick = { { "Grab", 0.45 }, { "Ride", 1.3 }, { "Back", 0.7 } },
} :: D.Film
