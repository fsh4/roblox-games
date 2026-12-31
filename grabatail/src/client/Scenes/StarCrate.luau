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
local Films = require(script.Parent.Films)

local StarCrate = { Time = 1 }
local FADE, HOLD = 0.45, 0.45
local held: number? = nil
local mist = Util.hex("e9dfff")
local away = CFrame.new(0, -4000, 0)
local pond: Part = nil :: any
local scene: any = nil
local mode: Films.Mode = "Long"
local wet, tone = true, "9ff2ff"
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

function StarCrate.ready(name: string, variant: number, long: boolean)
	build()
	local film = Films.of(name)
	local skin = if variant > 1 then Animals.Variants[variant].Color else nil
	wet = film == nil
	if film then
		tone, mist = skin or film.Tone, Util.hex(film.Mist)
		colors = table.clone(film.Colors)
		table.insert(colors, tone)
	else
		tone, mist = skin or "9ff2ff", Util.hex("e9dfff")
		colors = { "4a36d6", "7d6bff", "a9dcff", "ffffff", skin or "ffe27a" }
	end
	mode = if long then "Long" else "Short"
	StarCrate.Time = Films.length(name, mode)
	wide, goal, clock, white = 0, 0, -1, 0
end

function StarCrate.leak(step: number)
	goal = if wet then 9 + step * 4 else 0
	Audio.play(if wet then "Water" else "Shine", 1.1 + step * 0.1, 0.5)
	Spray.burst({ At = Stage.At.Position + Vector3.new(0, 6, 0), Count = 6 + step * 4, Size = 0.8, Up = 16 + step * 4, Out = 11, Wide = 2.5, Colors = colors, Floor = Stage.At.Position.Y, Life = 1.2 })
end

local function free()
	if scene then
		Films.stop(scene)
		scene, held = nil, nil
		Reveal.film(nil)
		Stage.veil(false)
		Reveal.clear()
		Camera.cut()
	end
end

function StarCrate.leap(name: string, variant: number)
	free()
	local spot = Stage.At.Position
	local low = CFrame.new(spot.X, spot.Y - 1, spot.Z)
	scene = Films.start({ Name = name, Variant = variant, Low = low, Character = Players.LocalPlayer.Character, From = CFrame.identity, Fov = 60, Mode = mode })
	clock, goal, held = 0, 0, nil
	Reveal.film(Reveal.Skip)
	Stage.veil(true)
	Audio.play(if wet then "Deep" else "Riser", 1.1)
	Spray.burst({ At = Stage.At.Position + Vector3.new(0, 5, 0), Count = 34, Size = 1.2, Up = 66, Out = 24, Wide = 4, Colors = colors, Floor = Stage.At.Position.Y, Life = 1.4 })
	Fx.burst("Shock", Stage.At.Position + Vector3.new(0, 8, 0), 1, tone)
end

function StarCrate.on(): boolean
	return scene ~= nil and clock >= 0 and clock < StarCrate.Time
end

function StarCrate.press(on: boolean)
	if held and not on then
		Reveal.fill(0)
		Reveal.wait("Hold to skip")
	end
	held = if on and StarCrate.on() then clock else nil
end

function StarCrate.land()
	local seen = scene ~= nil and clock > StarCrate.Time * 0.8
	free()
	Reveal.open()
	clock = StarCrate.Time
	goal, wide = if wet then 34 else 0, if wet then 34 else 0
	white = if seen then FADE else 0
	Audio.play(if wet then "Plunge" else "Boomer", 0.95)
	Fx.shake(0.8)
	local at = Stage.At.Position
	Spray.burst({ At = at, Count = 40, Size = 1.2, Up = 48, Out = 24, Wide = 6, Colors = colors, Floor = at.Y, Life = 1.7 })
	Fx.burst("Swirl", at + Vector3.new(0, 0.7, 0), 3, tone)
	Flair.wave(Stage.At * CFrame.new(0, 0.5, 0), "ffffff", 66, 0.9)
end

function StarCrate.step(dt: number)
	if clock >= 0 then
		clock += dt
		local from = held
		if from and scene then
			Reveal.fill((clock - from) / HOLD)
			if clock - from >= HOLD then
				held = nil
				local fn = Reveal.Skip
				if fn then
					fn()
				end
			end
		end
		if scene and clock < StarCrate.Time then
			Films.step(scene, clock, dt)
		end
		if clock > StarCrate.Time + 0.7 then
			goal = 0
		end
	end
	if white > 0 then
		white = math.max(0, white - dt)
		Reveal.wash(mist, 0.92 * white / FADE)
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
