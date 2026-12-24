--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Util = require(Shared.Util)
local client = script.Parent.Parent
local Assets = require(client.Assets)
local Beast = require(client.Beast)
local Flair = require(client.Flair)
local Fx = require(client.Fx)
local Mover = require(client.Mover)
local Signs = require(client.Signs)
local Audio = require(client.Sound)
local Spray = require(client.Spray)
local Stage = require(client.Stage)

local StarCrate = { Time = 1.7 }
local SINK, LEAP, DOWN = 0.42, 0.42, 1.52
local HIGH = 17
local away = CFrame.new(0, -4000, 0)
local moon: BillboardGui = nil :: any
local pond: Part = nil :: any
local clock, beat = -1, 0
local wide, goal = 0, 0
local colors: { string } = {}
local whale: Beast.Beast? = nil

local function build()
	if moon then
		return
	end
	moon = Signs.bill(away.Position, 50, 50, 4000, Stage.Folder, 0)
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.Size = UDim2.fromScale(1, 1)
	image.Image = Assets.Images.Moon or ""
	image.Parent = moon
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
	moon.Enabled = false
end

function StarCrate.ready(variant: number)
	build()
	local tone = if variant > 1 then Animals.Variants[variant].Color else "ffe27a"
	colors = { "4a36d6", "7d6bff", "a9dcff", "ffffff", tone }
	wide, goal, clock, beat = 0, 0, -1, 0
end

function StarCrate.leak(step: number)
	goal = 9 + step * 4
	Audio.play("Water", 1.1 + step * 0.1, 0.5)
	Spray.burst({ At = Stage.At.Position + Vector3.new(0, 6, 0), Count = 6 + step * 4, Size = 0.8, Up = 16 + step * 4, Out = 11, Wide = 2.5, Colors = colors, Floor = Stage.At.Position.Y, Life = 1.2 })
end

local function free()
	if whale then
		whale:free()
		whale = nil
	end
end

function StarCrate.leap(variant: number, size: number)
	free()
	local big = Beast.new("StarWhale", variant, Stage.Folder, size)
	big:face("Run")
	big:pose(Stage.At * CFrame.new(0, -60, 0), 0, 0, 0, 0.01)
	whale = big
	clock, beat = 0, 0
	goal = 46
	moon.Enabled = true
	Audio.play("Deep", 1.15)
end

function StarCrate.on(): boolean
	return clock >= 0 and clock < StarCrate.Time
end

local function splash(count: number, up: number)
	local at = Stage.At.Position
	Audio.play("Breach", if up > 50 then 1 else 0.88)
	Fx.shake(0.8)
	Spray.burst({ At = at, Count = count, Size = 1.2, Up = up, Out = 24, Wide = 6, Colors = colors, Floor = at.Y, Life = 1.7 })
	Fx.burst("Mist", at + Vector3.new(0, 1, 0), 16)
	Fx.burst("Swirl", at + Vector3.new(0, 0.7, 0), 3, "9ff2ff")
	Flair.wave(Stage.At * CFrame.new(0, 0.5, 0), "ffffff", 66, 0.9)
end

function StarCrate.pose(small: Beast.Beast, dt: number): boolean
	local beast = whale
	if not beast or not StarCrate.on() then
		return false
	end
	local t = clock
	local base = Stage.At * CFrame.Angles(0, -math.pi / 2, 0)
	if t < SINK then
		local k = t / SINK
		small:pose(base * CFrame.new(0, -k * k * (small.High + 6), 0), 6, 0, 0, dt)
		return true
	end
	small:pose(away, 0, 0, 0, dt)
	if beat == 0 then
		beat = 1
		splash(46, 58)
		Fx.burst("Shock", Stage.At.Position + Vector3.new(0, 8, 0), 1, "9ff2ff")
	end
	local k = math.clamp((t - LEAP) / (DOWN - LEAP), 0, 1)
	k += math.sin(k * math.pi * 2) * 0.075
	local tall = beast.High
	local y = -tall + (HIGH + tall) * math.sin(math.pi * k)
	local tilt = math.cos(math.pi * k) * 0.95
	beast:pose(base * CFrame.new(0, y, 9 - 18 * k) * CFrame.new(0, tall / 2, 0) * CFrame.Angles(tilt, 0, 0) * CFrame.new(0, -tall / 2, 0), 34, 0, 90, dt)
	if beat == 1 and k > 0.45 then
		beat = 2
		Audio.voice("StarWhale", 0.9, 0.85)
		Fx.burst("Sky", beast.Core.Position, 22)
		Fx.burst("Twinkle", beast.Core.Position, 10, "9ff2ff")
	end
	return true
end

function StarCrate.land()
	free()
	clock = StarCrate.Time
	goal = 34
	moon.Enabled = false
	splash(34, 42)
end

function StarCrate.step(dt: number, eye: Vector3)
	if clock >= 0 then
		clock += dt
		if clock > StarCrate.Time + 0.7 then
			goal = 0
		end
	end
	wide = Util.approach(wide, goal, 6, dt)
	Mover.put(pond, if wide > 0.5 then Stage.At * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.pi / 2) else away)
	pond.Size = Vector3.new(0.3, math.max(wide, 0.5), math.max(wide, 0.5))
	local mid = Stage.At.Position + Vector3.new(0, 15, 0)
	local gap = mid - eye
	if gap.Magnitude > 0.1 then
		Mover.put(moon.Parent :: BasePart, if StarCrate.on() then CFrame.new(mid + gap.Unit * 17) else away)
	end
	if not StarCrate.on() and moon.Enabled then
		moon.Enabled = false
	end
	Spray.step(dt)
end

function StarCrate.clear()
	free()
	if not moon then
		return
	end
	clock, wide, goal = -1, 0, 0
	moon.Enabled = false
	Mover.put(moon.Parent :: BasePart, away)
	Mover.put(pond, away)
	Spray.clear()
end

return StarCrate
