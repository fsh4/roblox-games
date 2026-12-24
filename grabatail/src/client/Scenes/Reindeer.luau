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

local function moon(s: any, x: number, y: number, size: number)
	D.panel(s, "Moonface", V(x, y, -900), size, 0.02, "fff3cf")
end

local function snow(s: any, spot: Vector3, count: number)
	Fx.burst("Smoke", s.At * spot, count, "f2f9ff")
	D.chunks(s, spot, count, 3.4, 70, 60, 20, { "ffffff", "dcefff", "bcdcf6" })
end

function shots.Bells(s: any, u: number, k: number, dt: number)
	if D.cue(s, "bells") then
		Audio.play("Sleigh", 1, 1.2)
		s.Giant:ink(Color3.fromRGB(28, 26, 48))
	end
	moon(s, 60, 330, 620)
	D.pose(s, -260 + k * 400, 190 + sin(k * 3.4) * 46, -480, -PI / 2, Gait.gallop(s.Clock * 9, 1), 0.3 - k * 0.5)
	if D.every(s, 0.05, dt) then
		Fx.burst("Twinkle", s.Giant:spot("Body", V(0, -4, 5)), 5, "ffe9a0")
	end
	D.stand(s, 0, 0, 0, 0, -0.08, Pose.brace(s.Clock), false)
	D.look(s, V(-5 + k * 2, 2.4, 14), V(14, 66, -170), 66 - k * 6, dt, 0.02)
end

function shots.Land(s: any, u: number, k: number, dt: number)
	if D.cue(s, "ink") then
		s.Giant:ink(nil)
		s.Giant:rim(Color3.fromRGB(200, 240, 255))
		Audio.play("Sweep", 0.9, 0.8)
	end
	moon(s, -300, 380, 420)
	local down = math.clamp(u / 0.5, 0, 1)
	local settle = D.out((u - 0.5) / 0.5)
	local shape = if down < 1 then Gait.leap({}, 0.3 + down * 0.6) else Gait.stand(s.Clock)
	if down >= 1 then
		shape.Body = V(-0.16 * (1 - settle), 0, 0)
		shape.Head = V(0.2 * D.hump((u - 0.6) / 0.5), sin(s.Clock * 14) * 0.12 * (1 - settle), 0)
	end
	D.pose(s, 20, (1 - down) ^ 1.6 * 190 - 6 * D.hump((u - 0.5) / 0.3), -200 + down * 92, PI + 0.32, shape)
	if D.cue(s, "land", u > 0.48) then
		snow(s, V(10, 2, -104), 30)
		D.quake(s, 10, -104, 330, 10, "ffffff", "Stomp", 1.3)
		Audio.play("Sleigh", 1.2, 0.8)
		Fx.shake(1)
	end
	local push = D.out((u - 0.5) / 0.6)
	D.stand(s, 0, D.hump((u - 0.5) / 0.6) * 1.6, push * 4, 0, 0.3 * push, if u > 0.5 then Pose.flail(s.Clock * 0.7) else Pose.brace(s.Clock), false)
	D.look(s, V(-7, 2.6, 21), V(6, 44, -80), 76, dt, -0.04)
end

function shots.Nose(s: any, u: number, k: number, dt: number)
	moon(s, 260, 330, 500)
	local shape = Gait.stand(s.Clock)
	shape.Neck = V(-0.12, 0, 0)
	D.pose(s, 0, 0, 0, PI - 0.55, shape)
	local nose = s.Giant:spot("Head", V(0, 1.2, -5.2))
	if D.cue(s, "nose", u > 0.28) then
		Audio.play("Shine", 0.8, 1.1)
		Fx.shake(0.6)
		Fx.burst("Shock", nose, 1, "ff4a4a")
		Fx.burst("Comet", nose, 18, "ff8a7a")
	end
	if u > 0.28 then
		D.tint(Color3.fromRGB(255, 214, 214), 0.1, 0.1, 0)
		if D.every(s, 0.08, dt) then
			Fx.burst("Flare", nose, 1, "ff3a3a")
			Fx.burst("Spark", nose, 6, "ff9a8a")
		end
	end
	local at = D.near(s, nose)
	D.look(s, at + V(-24 + k * 6, 0, 50 - k * 12), at + V(8, 8, -12), 56 - k * 6, dt, 0.05)
end

function shots.Ride(s: any, u: number, k: number, dt: number)
	if D.cue(s, "ride") then
		s.Giant:ink(nil)
		D.tint(nil, 0.12, 0.1, 0)
		Audio.play("Sleigh", 1.1, 1)
	end
	moon(s, -240, 330, 640)
	D.hero(s, u, k, dt, { Gait = Gait.gallop, Rate = 9, Speed = 200, High = 110, Trail = { "ffe9a0", "ffffff", "ff6a5a", "6fe08a" }, Spark = "Twinkle", Bob = 6, Pitch = 0.16 })
end

function shots.Gifts(s: any, u: number, k: number, dt: number)
	if D.cue(s, "gifts") then
		D.calm()
		Audio.play("Riser", 1.5, 0.7)
	end
	moon(s, 0, 360, 560)
	local up = D.out(u / 0.4) * (1 - D.ease((u - 0.42) / 0.14))
	D.pose(s, 0, 0, -86, PI, Gait.rear(Gait.stand(s.Clock, 0.5), up, s.Clock))
	if D.cue(s, "stomp", u > 0.54) then
		D.quake(s, 0, -60, 340, 16, "ffffff", "Stomp", 1.4)
		Audio.play("Shine", 1.1, 1)
		for _, x in { -40, 0, 40 } do
			D.chunks(s, V(x, 4, -46), 22, 5, 130, 60, 14, { "ff4a4a", "3fbf5a", "ffd84a", "ffffff", "4ab8ff" })
		end
		Fx.burst("Confetti", s.At * V(0, 20, -20), 40)
		Fx.burst("Comet", s.At * V(0, 40, -40), 20, "ffe9a0")
	end
	D.look(s, V(0, 4, 26 - k * 4), V(0, 52, -80), 78, dt, 0)
	D.wash("fff4f0", (k - 0.78) / 0.2)
end

return {
	Name = "Reindeer", Theme = "Aurora", Size = 6, Tone = "9ff0ff", Mist = "fff4f0", Colors = { "ff5a4a", "ffe27a", "ffffff", "6fe08a" }, Grab = "Sleigh",
	Scatter = {
		{ Names = { "SnowPine" }, Count = 34, Near = 230, Far = 620, Size = { 1.6, 3 }, Seed = 12 },
		{ Names = { "SnowRock", "SnowPine", "Snowman" }, Count = 14, Near = 50, Far = 190, Size = { 0.9, 1.5 }, Seed = 4, Lane = 60 },
	},
	Shots = shots,
	Road = { { "Grab", 0.7 }, { "Bells", 1.4 }, { "Land", 1.25 }, { "Nose", 0.95 }, { "Ride", 1.45 }, { "Gifts", 1.05 }, { "Back", 0.9 } },
	Long = { { "Bells", 1.35 }, { "Land", 1.2 }, { "Nose", 0.95 }, { "Ride", 1.45 }, { "Gifts", 1.05 } },
	Short = { { "Land", 1.15 }, { "Gifts", 1 } },
	Quick = { { "Grab", 0.45 }, { "Ride", 1.3 }, { "Back", 0.7 } },
} :: D.Film
