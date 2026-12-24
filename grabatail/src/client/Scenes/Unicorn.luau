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

local RAINBOW = { "ff5f6d", "ffa43a", "ffe14a", "6fe06a", "4ab8ff", "a97bff" }
local WIDE = 11

local function road(s: any, from: number, to: number)
	local long = math.max(1, math.abs(to - from))
	for index, part in s.Extra do
		part.Size = V(WIDE, 1.6, long)
		part.CFrame = s.At * CFrame.new((index - 3.5) * WIDE, 0.2, (from + to) / 2)
	end
end

local function sky(s: any)
	D.panel(s, "Bow", V(0, 210, -880), 1100, 0.15)
end

function shots.Road(s: any, u: number, k: number, dt: number)
	if D.cue(s, "road") then
		Audio.play("Harp", 1, 1)
	end
	sky(s)
	local roll = D.out(u / 0.7)
	road(s, -800, -800 + roll * 806)
	local near = D.ease(u / s.Long)
	D.pose(s, 0, math.abs(sin(s.Clock * 4.6)) * 9, -620 + near * 470, PI, Gait.gallop(s.Clock * 9.2, 1))
	D.steps(s, u, 0.34, "ffd9f2", "Hoof", 0.5 + near * 0.6)
	if u < 0.7 and D.every(s, 0.06, dt) then
		Fx.burst("Twinkle", s.At * V(math.random(-30, 30), 3, -800 + roll * 806), 4, RAINBOW[math.random(1, 6)])
	end
	D.stand(s, 0, 1, 0, 0, 0, Pose.brace(s.Clock), false)
	D.look(s, V(7 - k * 2, 3.4, 18 - k * 3), V(0, 22 + near * 22, -150), 68 - k * 6, dt, 0.03)
end

function shots.Horn(s: any, u: number, k: number, dt: number)
	if D.cue(s, "horn") then
		Audio.play("Riser", 1.4, 0.8)
		s.Giant:rim(Color3.fromRGB(255, 220, 250))
	end
	sky(s)
	local shape = Gait.stand(s.Clock)
	shape.Neck = V(-0.1 - 0.15 * D.ease(u / 0.5) + 0.35 * D.ease((u - 0.62) / 0.12), 0, 0)
	D.pose(s, 0, 0, -20, PI - 0.5, shape)
	local tip = s.Giant:top("Head", -0.9)
	if u < 0.62 then
		if D.every(s, 0.05, dt) then
			Fx.burst("Spark", tip, 5, RAINBOW[math.floor(u * 20) % 6 + 1])
			Fx.burst("Flare", tip, 1, RAINBOW[math.floor(u * 20) % 6 + 1])
		end
		Fx.shake(u * 0.4)
	elseif D.cue(s, "burst") then
		Audio.play("Shine", 1, 1.2)
		Audio.play("Neigh", 1, 1)
		Fx.shake(0.9)
		Fx.burst("Shock", tip, 1, "ffffff")
		for index, color in RAINBOW do
			Fx.burst("Comet", tip, 6, color)
			Fx.burst("Gust", tip + V(index * 2 - 7, 0, 0), 2, color)
		end
	end
	local head = D.near(s, tip)
	D.look(s, head + V(-34 + k * 8, -16, 84 - k * 14), head + V(4, -20, -8), 56 - k * 6, dt, 0.05)
end

function shots.Rear(s: any, u: number, k: number, dt: number)
	sky(s)
	local up = D.out(u / 0.4) * (1 - D.ease((k - 0.72) / 0.28))
	D.pose(s, 8, 0, -120, PI + 0.5, Gait.rear(Gait.stand(s.Clock, 0.5), up, s.Clock))
	if D.cue(s, "up") then
		Audio.play("Sweep", 1.1, 0.7)
	end
	if D.every(s, 0.09, dt) then
		Fx.burst("Hearts", s.At * V(math.random(-60, 60), 60, -70), 3, RAINBOW[math.random(1, 6)])
	end
	if D.cue(s, "down", k > 0.9) then
		D.quake(s, 0, -90, 260, 8, "ffd9f2", "Stomp", 1)
	end
	D.stand(s, 0, 1, 0, 0, -0.1, Pose.ready(s.Clock, 0), false)
	D.look(s, V(-6, 3, 17 - k), V(4, 46, -100), 72, dt, -0.05)
end

function shots.Jump(s: any, u: number, k: number, dt: number)
	if D.cue(s, "jump") then
		Audio.play("Sweep", 0.9, 1)
		Audio.play("Shine", 1.3, 0.7)
	end
	sky(s)
	local z = -270 + k * 256
	D.pose(s, 0, 20 + sin(k * PI) * 105, z, PI, Gait.leap({ Tail = V(0.3, 0, 0), Tail2 = V(0.4, 0, 0) }, k))
	local hand = D.hang(s, V(0, 0.7 - k, 1), s.Clock)
	local lines = {}
	for index = 1, 6 do
		lines[index] = hand + V((index - 3.5) * 3, -3, 0)
	end
	D.wake(s, lines, RAINBOW)
	if D.every(s, 0.06, dt) then
		Fx.burst("Twinkle", hand, 5, RAINBOW[math.floor(u * 18) % 6 + 1])
	end
	D.look(s, V(16, 5, 8), V(0, 40 + sin(k * PI) * 70, z * 0.8 - 8), 76, dt, 0.08 - k * 0.12)
end

function shots.Ride(s: any, u: number, k: number, dt: number)
	if D.cue(s, "path") then
		road(s, -900, 900)
	end
	sky(s)
	for index, part in s.Extra do
		part.CFrame = s.At * CFrame.new(0, 0, 0) * CFrame.Angles(0, 0.42, 0) * CFrame.new((index - 3.5) * WIDE + 0, 0.2, -100)
	end
	D.hero(s, u, k, dt, { Gait = Gait.gallop, Rate = 9.4, Speed = 200, High = 6, Dust = "ffd9f2", Trail = RAINBOW, Spark = "Hearts", Bob = 6, Back = 30 })
end

function shots.Wash(s: any, u: number, k: number, dt: number)
	if D.cue(s, "wash") then
		D.calm()
		road(s, -800, 60)
		Audio.play("Riser", 1.5, 0.8)
	end
	sky(s)
	local near = D.ease(k) ^ 1.3
	local shape = Gait.gallop(s.Clock * 10, 1 - near * 0.4)
	shape.Neck = V(-0.35 * near, 0, 0)
	D.pose(s, 0, math.abs(sin(s.Clock * 5)) * 8, -330 + near * 270, PI, shape)
	D.steps(s, u, 0.3, "ffd9f2", "Hoof", 0.8)
	D.look(s, V(0, 24, 8), V(0, 50, -90), 66 + near * 20, dt, sin(u * 9) * 0.02)
	local tip = s.Giant:top("Head", -0.9)
	if D.every(s, 0.06, dt) then
		Fx.burst("Flare", tip, 1, RAINBOW[math.floor(u * 16) % 6 + 1])
	end
	if D.cue(s, "shine", k > 0.72) then
		Audio.play("Shine", 1, 1.1)
	end
	D.wash("ffe4f6", (k - 0.7) / 0.25)
end

return {
	Name = "Unicorn", Theme = "Dawn", Size = 6.6, Tone = "ff9fe0", Mist = "ffe4f6", Colors = { "ff9fd8", "a9dcff", "ffffff", "ffe27a", "c79bff" }, Grab = "Harp",
	Scatter = {
		{ Names = { "GiantTree" }, Count = 13, Near = 380, Far = 600, Size = { 1.4, 2.4 }, Seed = 31 },
		{ Names = { "Bush", "Mushroom", "Crystal" }, Count = 20, Near = 70, Far = 300, Size = { 1.2, 2.6 }, Seed = 32, Lane = 60 },
	},
	Shots = shots,
	Road = { { "Grab", 0.7 }, { "Road", 1.35 }, { "Horn", 1.05 }, { "Rear", 0.95 }, { "Jump", 1.2 }, { "Ride", 1.4 }, { "Wash", 0.85 }, { "Back", 0.9 } },
	Long = { { "Road", 1.3 }, { "Horn", 1 }, { "Rear", 0.95 }, { "Jump", 1.2 }, { "Ride", 1.4 }, { "Wash", 0.85 } },
	Short = { { "Jump", 1.2 }, { "Wash", 0.85 } },
	Quick = { { "Grab", 0.45 }, { "Ride", 1.3 }, { "Back", 0.7 } },
	Setup = function(s: any)
		for index, color in RAINBOW do
			s.Extra[index] = D.part(Enum.PartType.Block, Enum.Material.SmoothPlastic, color)
		end
	end,
} :: D.Film
