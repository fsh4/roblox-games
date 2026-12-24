--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Util = require(Shared.Util)
local client = script.Parent.Parent
local Camera = require(client.Camera)
local Flair = require(client.Flair)
local Fx = require(client.Fx)
local Mover = require(client.Mover)
local Audio = require(client.Sound)
local Spray = require(client.Spray)
local Stage = require(client.Stage)
local Reveal = require(client.UI.Reveal)
local GiantWhale = require(script.Parent.GiantWhale)

local StarCrate = { Time = 1 }
local LONG = { { "Turn", 0.85 }, { "Rise", 0.75 }, { "Draw", 1.15 }, { "Wake", 0.7 }, { "Face", 1.1 }, { "Leap", 1.75 }, { "Tail", 1.1 }, { "Plunge", 0.95 } }
local SHORT = { { "Turn", 0.7 }, { "Leap", 1.5 }, { "Plunge", 0.9 } }
local BACK = 200
local FADE = 0.45
local MIST = Util.hex("e9dfff")
local away = CFrame.new(0, -4000, 0)
local pond: Part = nil :: any
local scene: any = nil
local shots: { { any } } = LONG
local clock, white = -1, 0
local wide, goal = 0, 0
local colors: { string } = {}

local function build()
	if pond then
		return
	end
	pond = Instance.new("Part")
	pond.Name = "Pond"
	pond.Shape = Enum.PartType.Cylinder
	pond.Anchored = true
	pond.CanCollide, pond.CanTouch, pond.CanQuery, pond.CastShadow = false, false, false, false
	pond.Material = Enum.Material.SmoothPlastic
	pond.TopSurface, pond.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	pond.Color = Util.hex("4a36d6")
	pond.CFrame = away
	pond.Parent = Stage.Folder
end

function StarCrate.ready(variant: number, long: boolean)
	build()
	local tone = if variant > 1 then Animals.Variants[variant].Color else "ffe27a"
	colors = { "4a36d6", "7d6bff", "a9dcff", "ffffff", tone }
	shots = if long then LONG else SHORT
	StarCrate.Time = 0
	for _, row in shots do
		StarCrate.Time += row[2]
	end
	wide, goal, clock, white = 0, 0, -1, 0
end

function StarCrate.leak(step: number)
	goal = 9 + step * 4
	Audio.play("Water", 1.1 + step * 0.1, 0.5)
	Spray.burst({ At = Stage.At.Position + Vector3.new(0, 6, 0), Count = 6 + step * 4, Size = 0.8, Up = 16 + step * 4, Out = 11, Wide = 2.5, Colors = colors, Floor = Stage.At.Position.Y, Life = 1.2 })
end

local function free()
	if scene then
		GiantWhale.stop(scene)
		scene = nil
		Stage.veil(false)
		Reveal.clear()
		Camera.cut()
	end
end

function StarCrate.leap(name: string, variant: number)
	free()
	local spot = Stage.At.Position
	local low = CFrame.new(spot.X, spot.Y - 1, spot.Z)
	scene = GiantWhale.start({
		Name = name, Variant = variant, Low = low, At = CFrame.new(spot.X, spot.Y - 1 + GiantWhale.High, spot.Z + BACK), Character = Players.LocalPlayer.Character, From = CFrame.identity, Fov = 60, Shots = shots,
	})
	clock, goal = 0, 0
	Stage.veil(true)
	Reveal.bars(true)
	Audio.play("Deep", 1.1)
	Spray.burst({ At = Stage.At.Position + Vector3.new(0, 5, 0), Count = 34, Size = 1.2, Up = 66, Out = 24, Wide = 4, Colors = colors, Floor = Stage.At.Position.Y, Life = 1.4 })
	Fx.burst("Shock", Stage.At.Position + Vector3.new(0, 8, 0), 1, "9ff2ff")
end

function StarCrate.on(): boolean
	return scene ~= nil and clock >= 0 and clock < StarCrate.Time
end

function StarCrate.land()
	local seen = scene ~= nil and clock > StarCrate.Time * 0.8
	free()
	clock = StarCrate.Time
	goal, wide = 34, 34
	white = if seen then FADE else 0
	Audio.play("Breach", 0.95)
	Fx.shake(0.8)
	local at = Stage.At.Position
	Spray.burst({ At = at, Count = 40, Size = 1.2, Up = 48, Out = 24, Wide = 6, Colors = colors, Floor = at.Y, Life = 1.7 })
	Fx.burst("Swirl", at + Vector3.new(0, 0.7, 0), 3, "9ff2ff")
	Flair.wave(Stage.At * CFrame.new(0, 0.5, 0), "ffffff", 66, 0.9)
end

function StarCrate.step(dt: number)
	if clock >= 0 then
		clock += dt
		if scene and clock < StarCrate.Time then
			GiantWhale.step(scene, clock, dt)
		end
		if clock > StarCrate.Time + 0.7 then
			goal = 0
		end
	end
	if white > 0 then
		white = math.max(0, white - dt)
		Reveal.wash(MIST, 0.92 * white / FADE)
	end
	wide = Util.approach(wide, goal, 6, dt)
	Mover.put(pond, if wide > 0.5 and not scene then Stage.At * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.pi / 2) else away)
	pond.Size = Vector3.new(0.3, math.max(wide, 0.5), math.max(wide, 0.5))
	Spray.step(dt)
end

function StarCrate.clear()
	free()
	if not pond then
		return
	end
	clock, wide, goal, white = -1, 0, 0, 0
	Mover.put(pond, away)
	Spray.clear()
end

return StarCrate
