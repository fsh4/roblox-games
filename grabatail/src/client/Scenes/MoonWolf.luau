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

local function moon(s: any, x: number, y: number, size: number, clear: number?)
	D.panel(s, "Moonface", V(x, y, -900), size, clear or 0, "fff6da")
end

local function cliff(s: any, on: boolean)
	for index, part in s.Extra do
		part.CFrame = if on then s.At * s.Slabs[index] else CFrame.new(0, -4000, 0)
	end
end

function shots.Howl(s: any, u: number, k: number, dt: number)
	if D.cue(s, "ink") then
		s.Giant:ink(Color3.fromRGB(14, 18, 48), Color3.fromRGB(255, 226, 120))
		Audio.play("Hunt", 1, 1.2)
	end
	cliff(s, true)
	moon(s, 40, 330, 720)
	local up = D.ease((u - 0.1) / 0.45)
	local shape = Gait.stand(s.Clock)
	shape.Neck = V(0.5 * up, 0, 0)
	shape.Head = V(0.55 * up + sin(s.Clock * 26) * 0.015 * up, 0, 0)
	shape.Jaw = V(-0.4 * up, 0, 0)
	D.pose(s, 24, 91, -262, -PI / 2, shape)
	if D.cue(s, "ring", u > 0.5) then
		Fx.burst("Shock", s.Giant:spot("Head", V(0, 6, -6)), 1, "fff0c0")
	end
	if u > 0.5 and D.every(s, 0.28, dt) then
		Fx.burst("Shock", s.Giant:spot("Head", V(0, 6, -6)), 1, "fff0c0")
	end
	D.stand(s, 0, 0, 0, 0, -0.1, Pose.brace(s.Clock), false)
	D.look(s, V(-4 + k, 2.2, 15 - k * 2), V(4, 84 + k * 8, -200), 66 - k * 8, dt, 0.02)
end

function shots.Eyes(s: any, u: number, k: number, dt: number)
	if D.cue(s, "ink2") then
		cliff(s, false)
		s.Giant:face("Shut")
		s.Giant:rim(Color3.fromRGB(255, 226, 150))
		Audio.play("Growl", 1.15, 1)
	end
	moon(s, 0, 300, 560)
	local shape = Gait.walk(s.Clock * 3.2, 0.7)
	shape.Neck = V(-0.35, 0, 0)
	shape.Head = V(0.25, 0, 0)
	shape.Jaw = V(-0.25 * D.ease((u - 0.4) / 0.2), 0, 0)
	D.pose(s, 0, 0, -30 + u * 16, PI, shape)
	if D.cue(s, "open", u > 0.32) then
		s.Giant:ink(nil)
		s.Giant:face("Mad")
		Audio.play("Shine", 0.7, 0.8)
		Fx.shake(0.5)
		for _, side in { 0.9, -0.9 } do
			Fx.burst("Flare", s.Giant:eye(side), 1, "ffd84a")
			Fx.burst("Twinkle", s.Giant:eye(side), 5, "ffe9a0")
		end
	end
	local head = D.head(s)
	D.look(s, head + V(8 - k * 4, -10, 96 - k * 14), head + V(0, 8, 0), 48 - k * 6, dt, 0.03)
end

function shots.Leap(s: any, u: number, k: number, dt: number)
	if D.cue(s, "leap") then
		s.Giant:ink(nil)
		s.Giant:face("Mad")
		Audio.play("Sweep", 0.8, 1.1)
		Audio.play("Hunt", 1.25, 0.6)
		Fx.shake(0.6)
	end
	moon(s, 0, 370, 900)
	local slow = k + 0.05 * sin(k * PI * 2)
	local at = V(-215 + slow * 430, 20 + sin(slow * PI) * 130, -215)
	D.pose(s, at.X, at.Y, at.Z, -PI / 2, Gait.leap({ Tail = V(0.2, 0, 0), Tail2 = V(0.2, 0, 0) }, slow))
	local hand = D.hang(s, V(1, 0.6 - slow * 1.2, 0), s.Clock)
	D.wake(s, { hand, hand - V(0, 5, 0), hand - V(0, 10, 0) }, { "fff0c0", "9fb6ff", "ffffff" })
	if D.every(s, 0.06, dt) then
		Fx.burst("Comet", hand, 4, s.Colors[math.floor(u * 18) % #s.Colors + 1])
	end
	if D.cue(s, "land", k > 0.92) then
		D.quake(s, 190, -215, 260, 8, "8fa4ff", "Stomp", 1)
	end
	D.look(s, V(-8 + k * 16, 22, 40), V(at.X * 0.26, 56 + at.Y * 0.3, -215), 70 - k * 4, dt, -0.03 + k * 0.06)
end

function shots.Ride(s: any, u: number, k: number, dt: number)
	if D.cue(s, "ride") then
		s.Giant:ink(nil)
		s.Giant:face("Mad")
	end
	moon(s, -160, 300, 620)
	D.hero(s, u, k, dt, { Gait = Gait.gallop, Rate = 9.6, Speed = 220, High = 0, Dust = "8fa4ff", Trail = { "fff0c0", "ffffff", "9fb6ff" }, Spark = "Twinkle", Bob = 5 })
end

function shots.Lunge(s: any, u: number, k: number, dt: number)
	if D.cue(s, "lunge") then
		D.calm()
		Audio.play("Growl", 1.4, 1.1)
	end
	moon(s, 0, 360, 760)
	local near = D.ease(k / 0.9) ^ 1.4
	local shape = Gait.gallop(s.Clock * 10.4, 1 - near * 0.3)
	shape.Neck = V(-0.25 * near, 0, 0)
	shape.Jaw = V(-0.85 * D.ease((k - 0.3) / 0.35), 0, 0)
	shape.Head = V(0.2 * near, 0, 0)
	D.pose(s, 0, D.hump((k - 0.4) / 0.6) * 26, -330 + near * 266, PI, shape)
	D.steps(s, u, 0.3, "8fa4ff", "Stomp", 0.8)
	D.look(s, V(0, 14, 10), V(0, 46 + near * 6, -90), 68 + near * 18, dt, sin(u * 12) * 0.02)
	if D.cue(s, "bite", k > 0.74) then
		Audio.play("Snap", 1, 1)
		Fx.shake(1)
	end
	D.wash("fff3d0", (k - 0.74) / 0.2)
end

return {
	Name = "MoonWolf", Theme = "Night", Size = 7.2, Tone = "ffe9a0", Mist = "fff3d0", Colors = { "ffe9a0", "9fb6ff", "ffffff", "c7a8ff" }, Grab = "Howl",
	Scatter = {
		{ Names = { "Pine" }, Count = 30, Near = 300, Far = 640, Size = { 2, 3.4 }, Seed = 18 },
		{ Names = { "MoonRock", "MoonCrystal", "DarkRock" }, Count = 16, Near = 60, Far = 220, Size = { 1.4, 2.8 }, Seed = 8, Lane = 70 },
	},
	Shots = shots,
	Road = { { "Grab", 0.7 }, { "Howl", 1.5 }, { "Eyes", 0.95 }, { "Leap", 1.45 }, { "Ride", 1.4 }, { "Lunge", 0.95 }, { "Back", 0.9 } },
	Long = { { "Howl", 1.45 }, { "Eyes", 0.95 }, { "Leap", 1.4 }, { "Ride", 1.4 }, { "Lunge", 0.95 } },
	Short = { { "Leap", 1.3 }, { "Lunge", 0.9 } },
	Quick = { { "Grab", 0.45 }, { "Ride", 1.3 }, { "Back", 0.7 } },
	Setup = function(s: any)
		s.Slabs = {
			CFrame.new(-20, 44, -266), CFrame.new(-120, 26, -270) * CFrame.Angles(0, 0.2, 0.05), CFrame.new(-210, 8, -276) * CFrame.Angles(0, 0.4, 0),
			CFrame.new(72, 78, -264) * CFrame.Angles(0, 0, 0.06), CFrame.new(-40, 8, -230) * CFrame.Angles(0, 0.3, 0),
		}
		for index, size in { V(190, 96, 96), V(130, 92, 90), V(130, 70, 90), V(80, 26, 70), V(200, 40, 70) } do
			local part = D.part(Enum.PartType.Block, Enum.Material.SmoothPlastic, "141a44")
			part.Size = size
			s.Extra[index] = part
		end
	end,
} :: D.Film
