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

local ICE = { "bfe6ff", "eaf8ff", "8fd0ff", "ffffff" }

local function block(s: any, on: boolean, jolt: number?)
	for index, part in s.Extra do
		local row = s.Slabs[index]
		part.CFrame = if on then s.At * CFrame.new(row.At + V(sin(s.Clock * 60 + index) * (jolt or 0), 0, 0)) * row.Turn else CFrame.new(0, -4000, 0)
	end
end

function shots.Block(s: any, u: number, k: number, dt: number)
	if D.cue(s, "ink") then
		s.Giant:ink(Color3.fromRGB(38, 74, 112), Color3.fromRGB(255, 90, 60))
		s.Giant:face("Shut")
		Audio.play("Gale", 1, 0.9)
	end
	block(s, true, if u > 0.55 then 0.5 else 0)
	D.pose(s, 0, 4, -236, PI + 0.3, Gait.stand(0, 0.2))
	for index, at in { 0.55, 0.85, 1.1 } do
		if D.cue(s, "crack" .. index, u > at) then
			Audio.play("IceCrack", 1.25 - index * 0.12, 0.8 + index * 0.15)
			Fx.shake(0.4 + index * 0.15)
			D.bolt(s, V(-46 + index * 26, 150, -126), V(30 - index * 20, 10, -124), index * 7, 3 + index)
			D.chunks(s, V(-20 + index * 14, 90, -124), 7, 4, 30, 40, 20, ICE)
			if index == 2 then
				s.Giant:face("Mad")
			end
		end
	end
	D.stand(s, 0, 0, 0, 0, 0, Pose.brace(s.Clock), false)
	D.look(s, V(6 - k * 2, 2.6, 16 - k * 2), V(0, 60, -150), 74 - k * 8, dt, 0.03)
end

function shots.Break(s: any, u: number, k: number, dt: number)
	if D.cue(s, "break") then
		D.dark()
		block(s, false)
		s.Giant:ink(nil)
		s.Giant:face("Mad")
		s.Giant:rim(Color3.fromRGB(190, 236, 255))
		Audio.play("IceBreak", 0.8, 1.3)
		Audio.play("Boomer", 1, 1)
		Fx.shake(1)
		D.quake(s, 0, -120, 420, 22, "eaf8ff")
		for _, x in { -46, 0, 46 } do
			D.chunks(s, V(x, 60, -110), 30, 11, 90, 100, 30, ICE, V(0, 0, 70))
		end
		Fx.burst("Shock", s.At * V(0, 60, -90), 1, "ffffff")
	end
	local up = D.out((u - 0.2) / 0.35)
	local shape = Gait.stand(s.Clock)
	Gait.trumpet(shape, up, s.Clock)
	shape.Body = V(0.18 * up, 0, 0)
	shape.LegFR, shape.ShinFR = V(0.7 * up, 0, 0), V(-0.9 * up, 0, 0)
	D.pose(s, 0, 0, -130, PI + 0.42, shape)
	if D.cue(s, "call", u > 0.32) then
		Audio.play("Trumpet", 0.75, 1.3)
		Fx.shake(0.8)
	end
	if u > 0.32 and D.every(s, 0.12, dt) then
		local tip = s.Giant:spot("Trunk3", V(0, -5, 0))
		Fx.burst("Blast", tip, 6, "f2fbff", s.At:VectorToWorldSpace(V(0, 0.8, 0.6)))
		Fx.burst("Shock", tip, 1, "dff4ff")
	end
	local push = D.out(u / 0.7)
	D.stand(s, 0, D.hump(u / 0.8) * 3, push * 8, 0, 0.5 * push, Pose.flail(s.Clock * 0.8), false)
	D.look(s, V(-7, 2.6, 25), V(2, 54, -90), 78, dt, -0.05)
end

function shots.Toss(s: any, u: number, k: number, dt: number)
	local hit = 0.36
	local near = D.ease(u / hit)
	local up = D.out((u - hit) / 0.8)
	local shape = Gait.gallop(s.Clock * 8, if u < hit then 0.9 else 0.3)
	shape.Head = V(-0.35 * near + D.ease((u - hit) / 0.14) * 0.95, 0, 0)
	D.pose(s, 0, 0, -260 + near * 186, PI, shape)
	if D.cue(s, "toss", u > hit) then
		Audio.play("Boomer", 1.3, 1)
		Audio.play("Sweep", 1.2, 1)
		Fx.shake(1)
		Fx.burst("Shock", s.At * V(0, 8, 0), 1, "ffffff")
		Fx.burst("Smoke", s.At * V(0, 4, 0), 14, "ffffff")
	end
	local high = up * 150
	local at = V(0, high + 3, up * 22)
	D.rider(s, s.At * CFrame.new(at) * CFrame.Angles(-u * 9 * math.clamp((u - hit) * 4, 0, 1), 0.3, 0), if u > hit then Pose.flail(s.Clock) else Pose.brace(s.Clock), false)
	if u > hit then
		D.look(s, at + V(10, 9 + up * 6, 15), at + V(-1, -6 - up * 4, -6), 78, dt, up * 0.4)
	else
		D.look(s, V(8, 3, 16), V(0, 30, -60), 76, dt, 0.05)
	end
end

function shots.Ride(s: any, u: number, k: number, dt: number)
	if D.cue(s, "ride") then
		s.Giant:ink(nil)
		s.Giant:face("Mad")
	end
	D.hero(s, u, k, dt, { Gait = Gait.gallop, Rate = 7.6, Speed = 180, High = 0, Dust = "ffffff", Trail = { "bfe6ff", "ffffff", "8fd0ff" }, Spark = "Twinkle", Bob = 3 })
end

function shots.Charge(s: any, u: number, k: number, dt: number)
	if D.cue(s, "charge") then
		D.calm()
		Audio.play("Trumpet", 0.95, 1)
		Audio.play("Avalanche", 1, 0.8)
	end
	local near = D.ease(k / 0.92) ^ 1.2
	local shape = Gait.gallop(s.Clock * 8.6, 1)
	shape.Head = V(-0.2 + 0.4 * near, 0, sin(s.Clock * 8) * 0.06)
	D.pose(s, 0, 0, -310 + near * 226, PI, shape)
	D.steps(s, u, 0.3, "ffffff", "Stomp", 1.1, 16)
	if D.every(s, 0.07, dt) then
		Fx.burst("Blast", s.At * V(math.random(-60, 60), 6, -330 + near * 280), 6, "ffffff", s.At:VectorToWorldSpace(V(0, 0.5, 1)))
	end
	D.look(s, V(0, 8, 14), V(0, 52, -90), 70 + near * 16, dt, sin(u * 14) * 0.03)
	D.wash("f4fbff", (k - 0.72) / 0.22)
end

return {
	Name = "Mammoth", Theme = "Ice", Size = 5.4, Tone = "bfe6ff", Mist = "f4fbff", Colors = { "bfe6ff", "ffffff", "8fd0ff", "ffe27a" }, Grab = "IceCrack",
	Scatter = {
		{ Names = { "IceSpike", "SnowPine", "SnowRock" }, Count = 30, Near = 260, Far = 620, Size = { 2, 4.6 }, Seed = 15 },
		{ Names = { "SnowRock", "IceSpike" }, Count = 12, Near = 60, Far = 200, Size = { 1, 2 }, Seed = 6, Lane = 60 },
	},
	Shots = shots,
	Road = { { "Grab", 0.7 }, { "Block", 1.3 }, { "Break", 1.4 }, { "Toss", 1.15 }, { "Ride", 1.4 }, { "Charge", 0.95 }, { "Back", 0.9 } },
	Long = { { "Block", 1.3 }, { "Break", 1.35 }, { "Toss", 1.15 }, { "Ride", 1.4 }, { "Charge", 0.95 } },
	Short = { { "Break", 1.25 }, { "Charge", 0.9 } },
	Quick = { { "Grab", 0.45 }, { "Ride", 1.3 }, { "Back", 0.7 } },
	Setup = function(s: any)
		s.Slabs = {
			{ Size = V(176, 160, 190), At = V(0, 76, -216), Turn = CFrame.Angles(0, 0.12, 0.03) },
			{ Size = V(92, 70, 92), At = V(-84, 24, -170), Turn = CFrame.Angles(0.1, 0.5, 0.1) },
			{ Size = V(80, 58, 84), At = V(86, 18, -160), Turn = CFrame.Angles(-0.08, -0.4, -0.12) },
			{ Size = V(60, 40, 60), At = V(20, 150, -196), Turn = CFrame.Angles(0.2, 0.7, 0.2) },
		}
		for index, row in s.Slabs do
			local part = D.part(Enum.PartType.Block, Enum.Material.SmoothPlastic, ICE[index % 3 + 1])
			part.Size = row.Size
			part.Transparency = 0.42
			part.Reflectance = 0.12
			s.Extra[index] = part
		end
	end,
} :: D.Film
