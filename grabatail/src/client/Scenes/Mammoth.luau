--!strict
local client = script.Parent.Parent
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Pose = require(client.Pose)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Track = require(script.Parent.Track)

local V = Vector3.new
local PI = math.pi
local at = Track.at

local ICE = { "bfe6ff", "eaf8ff", "8fd0ff", "ffffff" }
local CORE = V(0, 0, -168)
local CELLS = { { -78, -30, 26, 78 }, { 0, 52, 98, 146 }, { -88, -24, 34, 92 } }
local BREAK = 2.9

local EYE = Track.new({ { 0, V(17, 2.4, 12), V(-3, 0, 5) }, { 1.6, V(9, 2.2, 21) }, { 3, V(-7, 2.4, 22) }, { 4.6, V(-15, 3, 20) }, { 5.8, V(-9, 3.4, 23) }, { 7.3, V(-3, 5, 16) } })
local AIM = Track.new({ { 0, V(-8, 44, -150) }, { 1.6, V(0, 60, -150) }, { 3, V(0, 66, -150) }, { 4.5, V(4, 82, -140) }, { 5.7, V(2, 66, -130) }, { 7.3, V(0, 58, -50) } })
local FOV = Track.new({ { 0, 66 }, { 2.6, 74 }, { 3.2, 84 }, { 4.6, 78 }, { 5.8, 72 }, { 7.3, 86 } })
local ROLL = Track.new({ { 0, -0.05 }, { 2.8, 0.02 }, { 4.4, 0.06 }, { 7.3, 0 } })
local FLY = Track.new({ { BREAK, 0, 5 }, { 3.15, 0.42 }, { 4.2, 0.86 }, { 5, 1.7 }, { 6.6, 3.6 } })
local REAR = Track.new({ { 3.75, 0 }, { 3.98, -0.22 }, { 4.5, 1 }, { 5.15, 1 }, { 5.5, 0 } })
local RUSH = Track.new({ { 5.6, 0 }, { 7.3, 112, 110 } })

local function cam(t: number): (Vector3, Vector3, number, number)
	return at(EYE, t), at(AIM, t), at(FOV, t), at(ROLL, t)
end

local function shards(s: any, t: number)
	local gap = 0
	for index, time in { 1, 1.7, 2.3 } do
		gap += D.out((t - time) / 0.1) * index * 0.9
	end
	local jolt = if t > 2.3 and t < BREAK then 0.7 else 0
	local fly = at(FLY, t)
	for index, part in s.Extra do
		local row = s.Slabs[index]
		local out = row.At - CORE - V(0, 60, 0)
		if t < BREAK then
			part.CFrame = s.At * CFrame.new(row.At + out.Unit * gap + V(math.sin(s.Clock * 70 + index) * jolt, 0, 0))
		else
			local spot = row.At + out.Unit * gap + row.Push * fly - V(0, 78 * fly * fly, 0)
			local rest = math.max(spot.Y, 6)
			part.CFrame = s.At * CFrame.new(spot.X, rest, spot.Z) * CFrame.Angles(row.Turn.X * fly, row.Turn.Y * fly, row.Turn.Z * fly)
		end
	end
end

local function play(s: any, t: number, dt: number)
	shards(s, t)
	local free = t >= BREAK
	local rear, rush = at(REAR, t), at(RUSH, t)
	local pace = math.clamp(Track.flow(RUSH, t) / 60, 0, 1)
	local z = CORE.Z + rush
	local p = s.Giant:walk(D.place(s, 0, 0, z, PI), 0.7)
	local shape = Gait.mix(Gait.stand(s.Clock, if free then 1 else 0), Gait.walk(p, 1.2), pace)
	if free then
		local shiver = D.hump((t - 3.05) / 0.7)
		Gait.add(shape, "Body", V(0, 0, math.sin(s.Clock * 34) * 0.05 * shiver))
		Gait.add(shape, "Head", V(0, math.sin(s.Clock * 24) * 0.22 * shiver, 0))
	end
	if rear ~= 0 then
		local up = Gait.rear({}, rear * 0.62, s.Clock)
		Gait.trumpet(up, math.max(rear, 0), s.Clock)
		shape = Gait.mix(shape, up, math.min(1, math.abs(rear) * 2))
	end
	if rush > 0 then
		Gait.trumpet(shape, pace * 0.75, s.Clock)
		Gait.add(shape, "Body", V(-0.08 * pace, 0, 0))
	end
	D.act(s, 0, 0, z, PI, shape, dt, 0)
	if D.at(s, 0) then
		s.Giant:ink(Color3.fromRGB(44, 84, 124), Color3.fromRGB(255, 90, 60))
		s.Giant:face("Shut")
		Audio.play("Gale", 1, 0.8)
	end
	for index, time in { 1, 1.7, 2.3 } do
		if D.at(s, time) then
			Audio.play("IceCrack", 1.25 - index * 0.12, 0.7 + index * 0.15)
			Fx.shake(0.12 + index * 0.09)
			D.bolt(s, V(-46 + index * 26, 144, -76), V(30 - index * 20, 8, -74), index * 7, 2 + index)
			D.chunks(s, V(-20 + index * 14, 90, -78), 7, 4, 30, 34, 20, ICE)
			if index == 2 then
				s.Giant:face("Mad")
				Audio.play("Growl", 0.6, 0.9)
			end
		end
	end
	if D.at(s, 2.42) then
		D.dark()
	end
	if D.at(s, BREAK) then
		D.dark()
		s.Giant:ink(nil)
		s.Giant:face("Mad")
		Audio.play("IceBreak", 0.8, 1.2)
		Audio.play("Boomer", 1, 0.8)
		Fx.shake(0.42)
		D.quake(s, 0, -120, 380, 20, "eaf8ff")
		for _, x in { -46, 0, 46 } do
			D.chunks(s, V(x, 70, -80), 18, 5, 80, 90, 30, ICE, V(0, 0, 50))
		end
		Fx.burst("Shock", s.At * V(0, 70, -76), 1, "ffffff")
	end
	if D.at(s, 4.3) then
		Audio.play("Trumpet", 0.75, 1.2)
		Fx.shake(0.3)
	end
	if rear > 0.7 and D.every(s, 0.1, dt) then
		Fx.burst("Blast", s.Giant:spot("Trunk3", V(0, -5, 0)), 5, "f2fbff", s.At:VectorToWorldSpace(V(0, 0.8, 0.6)))
		Fx.shake(0.16)
	end
	if D.at(s, 5.44) then
		Audio.play("Stomp", 0.7, 1.4)
		Audio.play("Avalanche", 1, 1)
		Fx.shake(0.42)
		D.quake(s, 0, -110, 420, 26, "ffffff")
	end
	if rush > 0 then
		D.step(s, p, PI, "ffffff", "Stomp", 1, 0.36)
		if D.every(s, 0.06, dt) then
			for _, x in { -90, -40, 40, 90 } do
				Fx.burst("Smoke", s.At * V(x + math.random(-16, 16), 14 + math.random(0, 50) * pace, z + 40), 2, "ffffff", s.At:VectorToWorldSpace(V(0, 0.35, 1)))
			end
		end
	end
	local blown = D.span(t, BREAK, BREAK + 0.2) * (1 - D.span(t, 3.6, 4.2))
	D.stand(s, 0, 0, blown * 3, 0, 0.4 * blown, if blown > 0.4 or t > 5.8 then Pose.flail(s.Clock) else Pose.brace(s.Clock), false)
	D.tint(nil, 0.04, 0.12, 0)
end

return {
	Name = "Mammoth", Theme = "Ice", Size = 5.4, Tone = "bfe6ff", Mist = "f4fbff", Colors = { "bfe6ff", "ffffff", "8fd0ff", "eaf8ff" }, Grab = "IceCrack",
	Long = 7.3, From = 4, Title = 4.35, Cam = cam, Play = play,
	Scatter = {
		{ Names = { "IceSpike", "SnowPine", "SnowRock" }, Count = 30, Near = 260, Far = 620, Size = { 2, 4.6 }, Seed = 15 },
		{ Names = { "SnowRock", "IceSpike" }, Count = 12, Near = 60, Far = 200, Size = { 1, 2 }, Seed = 6, Lane = 110 },
	},
	Setup = function(s: any)
		s.Slabs = {}
		local dice = Random.new(11)
		for x = 1, 3 do
			for y = 1, 3 do
				for z = 1, 3 do
					if x == 2 and z == 2 and y < 3 then
						continue
					end
					local low = V(CELLS[1][x], CELLS[2][y], CELLS[3][z])
					local high = V(CELLS[1][x + 1], CELLS[2][y + 1], CELLS[3][z + 1])
					local spot = CORE + (low + high) / 2
					local side = if x == 1 then -1 elseif x == 3 then 1 elseif dice:NextNumber() < 0.5 then -1 else 1
					table.insert(s.Slabs, {
						At = spot,
						Push = V(side * dice:NextNumber(46, 96), 30 + spot.Y * 0.55, (z - 2) * 84 + dice:NextNumber(-10, 26)),
						Turn = V(dice:NextNumber(-3, 3), dice:NextNumber(-3, 3), dice:NextNumber(-3, 3)),
					})
					local part = D.solid(s, high - low - V(0.3, 0.3, 0.3), ICE[(x + y * 2 + z) % 3 + 1], nil, 0.46)
					part.Reflectance = 0.1
				end
			end
		end
	end,
} :: D.Film
