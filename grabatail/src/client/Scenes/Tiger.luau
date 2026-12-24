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

local TURN = Track.new({ { 0, -0.95, 0.4 }, { 1.5, -0.1 }, { 2.9, 0.92 }, { 3.6, 1.05 }, { 6.6, 1.05 } })
local FAR = Track.new({ { 0, 158 }, { 2.9, 138 }, { 3.7, 118 }, { 4.75, 126 }, { 4.95, 122, -110 }, { 5.55, 66 }, { 6.15, 20 }, { 6.6, -40, -120 } })
local SPIN = Track.new({ { 2.85, 0 }, { 3.6, 1 } })
local HOP = Track.new({ { 4.85, 0, 0 }, { 4.9, 0, 120 }, { 5.55, 52 }, { 6.6, 26 } })
local SQUAT = Track.new({ { 3.7, 0 }, { 4.2, 1 }, { 4.8, 1 }, { 4.95, 0 } })
local PAN = Track.new({ { 0, -0.8, 0.3 }, { 1.7, -0.12 }, { 3.2, 0.92 }, { 4, 1.05 }, { 6.6, 1.05 } })
local BACK = Track.new({ { 0, 15 }, { 2, 19 }, { 4, 21 }, { 4.85, 24 }, { 6, 15 }, { 6.6, 13 } })
local HIGH = Track.new({ { 0, 42 }, { 2, 46 }, { 3.8, 54 }, { 4.9, 50 }, { 5.6, 92 }, { 6.6, 78 } })
local FOV = Track.new({ { 0, 58 }, { 2.4, 62 }, { 4.4, 54 }, { 5.2, 80 }, { 6.6, 84 } })
local ROLL = Track.new({ { 0, -0.05 }, { 2, 0.05 }, { 4, 0 }, { 5.4, 0.08 }, { 6.6, 0 } })
local LIT = 3.25
local TAME, SNIFF, SNEEZE = 6.45, 8.1, 9.35
local BOW = Track.new({ { 7.5, 0 }, { 8.3, 1 }, { 9.05, 1 }, { 9.25, 0.62 }, { SNEEZE, 1.1 }, { 9.7, 0.9 }, { 10.6, 0.8 } })
local soft = Track.cam({ { TAME, V(30, 9, 44) }, { 7.4, V(26, 10, 40) }, { SNIFF, V(17, 5, 17) }, { SNEEZE - 0.1, V(14, 4, 11) }, { 9.8, V(22, 8, 40) }, { 10.6, V(10, 14, 58) } }, { { TAME, V(0, 80, -110) }, { 7.4, V(0, 70, -110) }, { SNIFF, V(0, 14, -18) }, { SNEEZE - 0.1, V(0, 8, -12) }, { 9.8, V(0, 20, -30) }, { 10.6, V(0, 36, -60) } }, { { TAME, 88 }, { 7.4, 82 }, { SNIFF, 74 }, { SNEEZE, 70 }, { 9.8, 84 }, { 10.6, 74 } })

local function round(a: number, r: number, y: number): Vector3
	return V(math.sin(a) * r, y, -math.cos(a) * r)
end

local function tame(s: any, t: number, dt: number)
	local land = D.span(t, TAME, 7)
	local bow = at(BOW, t)
	if not s.Loose then
		s.Loose = true
		s.Giant.Root = nil
		D.panel(s, "Claws", nil, 1, 1)
	end
	local far = -118 - (1 - land) * 60 + bow * 0
	local shape = Gait.mix(Gait.leap({}, 0.75), Gait.stand(s.Clock, 1), D.span(t, 6.75, 7.05))
	local squash = D.hump((t - 6.9) / 0.5)
	local low = squash * 0.7 + bow
	for _, side in { "R", "L" } do
		Gait.add(shape, "LegF" .. side, V(0.95 * low, 0, 0))
		Gait.add(shape, "ShinF" .. side, V(-1.35 * low, 0, 0))
		Gait.add(shape, "LegB" .. side, V(0.3 * squash, 0, 0))
		Gait.add(shape, "ShinB" .. side, V(-0.6 * squash, 0, 0))
	end
	local call = D.span(t, 7.1, 7.25) * (1 - D.span(t, 7.6, 7.8))
	local sniff = D.span(t, SNIFF, SNIFF + 0.2) * (1 - D.span(t, 8.9, 9.05))
	Gait.add(shape, "Body", V(-0.24 * bow, 0, 0))
	Gait.add(shape, "Neck", V(-0.3 * bow, 0, 0))
	Gait.add(shape, "Head", V(0.12 * bow + math.max(0, math.sin(t * 19)) * 0.08 * sniff, 0, 0.2 * D.span(t, 9.8, 10.1)))
	Gait.add(shape, "Tail", V(0, math.sin(t * 4) * 0.3, 0))
	Gait.roar(shape, call, t)
	local gasp, blast = D.span(t, 9.02, 9.25) * (1 - D.span(t, SNEEZE - 0.06, SNEEZE)), D.hump((t - SNEEZE) / 0.3)
	Gait.add(shape, "Head", V(0.45 * gasp - 0.4 * blast, 0, 0))
	if gasp + blast > 0.05 then
		shape.Jaw = V(-0.5 * gasp - 0.8 * blast, 0, 0)
	end
	s.Giant:face(if (t > SNEEZE - 0.2 and t < SNEEZE + 0.3) or t > 10 then "Shut" elseif t < 7.8 then "Mad" else "Open")
	D.act(s, 0, (1 - land) * 60, far, PI, shape, dt, if land < 1 then nil else 0)
	if D.at(s, 6.95) then
		Audio.play("Land", 0.6, 1.2)
		D.quake(s, 0, far, 240, 16, "6b8a5a", "Stomp", 1.1)
		Fx.burst("Leaves", s.At * V(0, 30, -60), 20, "6fd05a")
	end
	if D.at(s, 7.18) then
		D.impact(s)
		Audio.play("TigerRoar", 0.8, 1.3)
		Fx.burst("Shock", s.Giant:spot("Head", V(0, 0, -5)), 3, "fff0c8")
	end
	for index = 1, 3 do
		if D.at(s, SNIFF + 0.1 + index * 0.24) then
			Audio.play("Snap", 0.6 + index * 0.06, 0.4)
			Fx.burst("Dust", s.At * V(0, 4, -8), 3, "ffffff")
		end
	end
	if D.at(s, 9.02) then
		Audio.play("Riser", 2.6, 0.7)
	end
	if D.at(s, SNEEZE) then
		D.impact(s)
		Audio.play("Geyser", 1.3, 1)
		Audio.play("Growl", 1.7, 1)
		Fx.shake(0.6)
		local nose = s.Giant:spot("Head", V(0, -1, -5))
		Fx.burst("Blast", nose, 16, "dff6ff", s.At:VectorToWorldSpace(V(0, 0.2, 1)))
		Fx.burst("Leaves", nose, 24, "6fd05a", s.At:VectorToWorldSpace(V(0, 0.3, 1)))
		D.chunks(s, V(0, 8, -20), 24, 3, 40, 40, 14, { "6fd05a", "3f7a4a", "ffffff" }, V(0, 0, 70))
	end
	if D.at(s, 9.95) then
		Audio.play("Shine", 1.2, 0.8)
		Fx.burst("Hearts", s.Giant:spot("Head", V(0, 5, -4)), 8, "ff8a9a")
	end
	local fly = math.clamp((t - SNEEZE) / 0.8, 0, 1)
	local z = fly * 30
	local pose = if fly > 0 and fly < 1 then Pose.flail(s.Clock * 1.4) elseif fly >= 1 then Pose.cheer(s.Clock) else Pose.brace(s.Clock)
	D.stand(s, 0, D.hump(fly) * 16, z, 0, if fly > 0 and fly < 1 then fly * PI * 2 else 0.24 * bow * (1 - D.span(t, SNEEZE, SNEEZE + 0.1)), pose, false)
	D.wash("fffbe8", 1 - (t - TAME) / 0.22)
	D.lines(call * 0.6 + D.hump((t - SNEEZE) / 0.8) * 0.7)
	D.tint(nil, 0.06, 0.12, 0.01)
end

local function cam(t: number): (Vector3, Vector3, number, number)
	if t >= TAME then
		return soft(t)
	end
	local a = at(PAN, t)
	return round(a, -at(BACK, t), 3) + V(math.cos(a), 0, math.sin(a)) * -4, round(a, 150, at(HIGH, t)), at(FOV, t), at(ROLL, t)
end

local function play(s: any, t: number, dt: number)
	if t >= TAME then
		tame(s, t, dt)
		return
	end
	local a, far = at(TURN, t), at(FAR, t)
	local spot = round(a, far, at(HOP, t))
	local spin, squat = at(SPIN, t), at(SQUAT, t)
	local yaw = -PI / 2 - a - PI / 2 * spin
	local air = D.span(t, 4.85, 5)
	local p = s.Giant:walk(s.At * CFrame.new(spot), 0.8)
	local pace = math.clamp(math.abs(Track.flow(TURN, t)) * 2.4 + math.abs(Track.flow(FAR, t)) / 60, 0, 1)
	local shape = Gait.mix(Gait.stand(s.Clock), Gait.walk(p, 1.15), pace)
	Gait.add(shape, "Neck", V(-0.22 * (1 - air), 0.62 * (1 - spin), 0))
	Gait.add(shape, "Head", V(0.2 * (1 - air), 0.45 * (1 - spin), 0))
	local wag = D.span(t, 4.1, 4.3) * (1 - D.span(t, 4.7, 4.85))
	Gait.add(shape, "Body", V(-0.12 * squat, math.sin(s.Clock * 17) * 0.07 * wag, 0))
	for _, side in { "R", "L" } do
		Gait.add(shape, "LegF" .. side, V(0.75 * squat, 0, 0))
		Gait.add(shape, "ShinF" .. side, V(-1.15 * squat, 0, 0))
		Gait.add(shape, "LegB" .. side, V(0.4 * squat, 0, 0))
		Gait.add(shape, "ShinB" .. side, V(-0.7 * squat, 0, 0))
	end
	shape = Gait.mix(shape, Gait.leap({}, 0.12 + D.span(t, 4.85, 6.6) * 0.55), air)
	shape.Jaw = V(-0.2 * squat - 0.95 * D.span(t, 4.9, 5.2), 0, 0)
	D.act(s, spot.X, spot.Y, spot.Z, yaw, shape, dt, if air > 0 then nil else 0)
	if D.at(s, 0) then
		s.Giant:ink(Color3.fromRGB(40, 120, 92), Color3.fromRGB(240, 255, 110))
		s.Giant:rim(Color3.fromRGB(150, 255, 170))
		s.Giant:face("Mad")
		Audio.play("Growl", 0.65, 1)
	end
	if t < LIT then
		D.step(s, p, PI, "3f7a4a", "Stomp", 0.55, 0.1)
		if D.every(s, 0.5, dt) then
			for _, side in { -1, 1 } do
				Fx.burst("Twinkle", s.Giant:eye(side), 1, "e4ff5a")
			end
		end
	end
	if D.at(s, 1.7) then
		Audio.play("Growl", 0.8, 1)
	end
	if D.at(s, LIT) then
		s.Giant:ink(nil)
		s.Giant:rim(nil)
		Audio.play("TigerRoar", 1, 1)
		Fx.shake(0.3)
		Fx.burst("Leaves", s.At * round(a, far - 60, 20), 20, "6fd05a")
		for _, side in { -1, 1 } do
			Fx.burst("Flare", s.Giant:eye(side), 1, "e4ff5a")
		end
	end
	if D.at(s, 4.05) then
		Audio.play("Riser", 1.6, 0.8)
	end
	if D.at(s, 4.88) then
		Audio.play("Leap", 0.6, 1.1)
		Audio.play("TigerRoar", 1.15, 1.2)
		Fx.shake(0.36)
		D.chunks(s, round(a, far, 3), 20, 6, 60, 50, 30, { "3f7a4a", "6b4a32", "6fd05a" })
	end
	if t > 5 and t < 6 and D.every(s, 0.07, dt) then
		Fx.burst("Leaves", s.At * round(a + math.random(-10, 10) / 20, 50, math.random(5, 60)), 3, "6fd05a")
	end
	local cut = D.span(t, 5.95, 6.12)
	local gone = D.span(t, 6.25, 6.45)
	D.wash("fffbe8", D.span(t, 6.3, 6.44))
	if D.at(s, 5.95) then
		D.impact(s)
		Audio.play("Slash", 0.9, 1.2)
		Fx.shake(0.42)
	end
	local ahead = at(PAN, t)
	D.panel(s, "Claws", if cut > 0 and gone < 1 then round(ahead, 9, 7) else nil, 10 + cut * 22 + gone * 12, 0.02 + gone * 0.9, if t < 6.1 then "ffffff" else "ffe07a", -0.5)
	local fear = D.span(t, 4.9, 5.2)
	D.stand(s, 0, 0, 0, -ahead, 0.35 * fear, if fear > 0.4 then Pose.flail(s.Clock) else Pose.brace(s.Clock), false)
	D.tint(nil, -0.04, 0.14, 0)
end

return {
	Name = "Tiger", Theme = "Grove", Size = 8.4, Tone = "ffc65a", Mist = "eaffd0", Colors = { "ffc65a", "ffffff", "6fd05a", "ff8a2e" }, Grab = "Growl",
	Long = 10.6, From = 7, Title = 3.7, Cam = cam, Play = play, Slow = { { 5, 5.45, 0.45 } }, Cuts = { TAME },
	Scatter = {
		{ Names = { "JungleTree", "Palm", "FernTree" }, Count = 34, Near = 230, Far = 580, Size = { 1.6, 2.8 }, Seed = 22 },
		{ Names = { "Bush", "Fern", "MossRock", "Mushroom" }, Count = 16, Near = 170, Far = 220, Size = { 1.2, 2.2 }, Seed = 13 },
	},
} :: D.Film
