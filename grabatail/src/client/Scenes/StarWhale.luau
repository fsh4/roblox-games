--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local client = script.Parent.Parent
local Assets = require(client.Assets)
local Avatar = require(client.Avatar)
local Beast = require(client.Beast)
local Camera = require(client.Camera)
local Flair = require(client.Flair)
local Fx = require(client.Fx)
local Mover = require(client.Mover)
local Pose = require(client.Pose)
local Rope = require(client.Rope)
local Signs = require(client.Signs)
local Sky = require(client.Sky)
local Audio = require(client.Sound)
local Spray = require(client.Spray)
local Water = require(client.Water)
local Reveal = require(client.UI.Reveal)

local Lighting = game:GetService("Lighting")

local HOLD, DIVE, LOOK, LEAP, RIDE, FALL, LENGTH = 0, 0.75, 1.95, 2.95, 4.05, 5.05, 6.1
local BIG = 2.3
local UP = 2600
local GRIP = Pose.grip(Pose.hang(0, 0))
local STAND = -Pose.sole(Pose.brace(0))
local WHITE = Color3.new(1, 1, 1)
local SEA = { "4a36d6", "7d6bff", "a9dcff", "ffffff", "ffe27a" }
local away = CFrame.new(0, -4000, 0)

local folder = Instance.new("Folder")
folder.Name = "Scene"
folder.Parent = Workspace

type State = {
	Cast: any, At: Vector3, Whale: Beast.Beast?, Rope: Rope.Rope, Eyes: { Part }, Sea: Part, Moon: BillboardGui, Halo: BillboardGui, Beat: number, World: number, Tone: string, Glint: number, From: CFrame, Colors: { string },
}

local sea: Part?
local moon: BillboardGui, halo: BillboardGui = nil :: any, nil :: any
local eyes: { Part } = {}

local function plain(shape: Enum.PartType, size: Vector3, color: string, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Shape = shape
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Material = material
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Size = size
	part.Color = Util.hex(color)
	part.CFrame = away
	part.Parent = folder
	return part
end

local function picture(gui: BillboardGui, name: string, color: Color3, clear: number)
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.Image = Assets.Images[name] or ""
	image.ImageColor3 = color
	image.ImageTransparency = clear
	image.Parent = gui
end

local function build()
	if sea then
		return
	end
	local plate = plain(Enum.PartType.Block, Vector3.new(1800, 1, 1800), "2b1c9c", Enum.Material.SmoothPlastic)
	Water.ripple(plate, "8f7dff")
	sea = plate
	halo = Signs.bill(away.Position, 760, 760, 4000, folder, 0)
	picture(halo, "Glow", Util.hex("ffe9a8"), 0.25)
	moon = Signs.bill(away.Position, 430, 430, 4000, folder, 0)
	picture(moon, "Moon", WHITE, 0)
	for index = 1, 2 do
		eyes[index] = plain(Enum.PartType.Ball, Vector3.one * 4.6, "9ff2ff", Enum.Material.Neon)
	end
	halo.Enabled, moon.Enabled = false, false
end

local function place(s: State, on: boolean)
	moon.Enabled, halo.Enabled = on, on
	Mover.put(s.Sea, if on then CFrame.new(s.At) else away)
	Mover.put(moon.Parent :: BasePart, if on then CFrame.new(s.At + Vector3.new(6, 150, -330)) else away)
	Mover.put(halo.Parent :: BasePart, if on then CFrame.new(s.At + Vector3.new(6, 150, -345)) else away)
end

local function ease(k: number): number
	local x = math.clamp(k, 0, 1)
	return x * x * (3 - 2 * x)
end

local function look(s: State, eye: Vector3, aim: Vector3, fov: number, dt: number, roll: number?, rate: number?)
	Camera.step({ Eye = s.At + eye, Aim = s.At + aim, Fov = fov, Rate = rate or 26, Roll = roll }, dt, Vector3.zero)
end

local function rider(s: State, root: CFrame, pose: Pose.Pose, hold: boolean)
	local character = s.Cast.Character
	if character and character.Parent then
		Avatar.set(character, root, pose, hold)
	end
end

local function pulled(s: State, hand: Vector3, along: Vector3, t: number, force: number): CFrame
	local face = if math.abs(along.Unit.Y) > 0.96 then CFrame.lookAlong(hand, along, Vector3.zAxis) else CFrame.lookAlong(hand, along)
	local root = face * CFrame.Angles(-math.pi / 2 + 0.12, 0, 0) * CFrame.Angles(0, math.sin(t * 9) * 0.3, 0) * CFrame.new(-GRIP)
	rider(s, root, Pose.hang(t, force), true)
	return root
end

local function eyesAt(s: State, on: boolean)
	local whale = s.Whale :: Beast.Beast
	for index, part in s.Eyes do
		local side = if index == 1 then 1 else -1
		Mover.put(part, if on then whale.Head * CFrame.new(side * 2.35 * BIG, 1.3 * BIG, -9.7 * BIG) else away)
	end
end

local function path(k: number): (Vector3, Vector3)
	local x = -92 + 184 * k
	local y = -44 + 92 * math.sin(math.pi * k)
	return Vector3.new(x, y, 0), Vector3.new(184, 92 * math.pi * math.cos(math.pi * k), 0).Unit
end

local function fly(s: State, k: number, t: number, dt: number): (Vector3, Vector3, Vector3)
	local whale = s.Whale :: Beast.Beast
	local at, along = path(k)
	local face = CFrame.lookAlong(s.At + at, along) * CFrame.Angles(0, 0, math.sin(k * math.pi) * 0.42)
	whale:pose(face * CFrame.new(0, -8.8 * BIG, 0), 30, 0, 90, dt * 0.7)
	local tail = (whale.Tail * CFrame.new(0, 0.6 * BIG, 15 * BIG)).Position
	local behind = path(math.max(k - 0.17, -0.1))
	local hand = tail:Lerp(s.At + behind + Vector3.new(0, math.sin(t * 7) * 1.4, 0), 0.32)
	pulled(s, hand, tail - hand, t, 1)
	s.Rope:draw(tail, hand, 1, dt)
	return at, hand - s.At, tail - s.At
end

local function cue(s: State, index: number): boolean
	if s.Beat < index then
		s.Beat = index
		return true
	end
	return false
end

local function start(cast: any): State
	build()
	local skin = Animals.Variants[cast.Variant]
	local colors = table.clone(SEA)
	if cast.Variant > 1 then
		colors[2], colors[5] = skin.Color, skin.Color
	end
	local s: State = {
		Cast = cast, At = Vector3.new(cast.Root.Position.X, UP, cast.Root.Position.Z), Whale = nil, Rope = Rope.new(folder), Eyes = eyes, Sea = sea :: Part, Moon = moon, Halo = halo, Beat = 0, World = Sky.World,
		Tone = if cast.Variant > 1 then skin.Color else "9ff2ff", Glint = 0, From = (Workspace.CurrentCamera :: Camera).CFrame, Colors = colors,
	}
	s.Rope:dress(cast.Name, cast.Variant)
	s.Rope.Thick = 1.5
	Audio.play("Heart", 0.8)
	cast.Beast:face("Wake")
	return s
end

local function drama(tint: Color3, sat: number, contrast: number, bright: number)
	local item = Lighting:FindFirstChild("Drama") :: ColorCorrectionEffect?
	if item then
		item.TintColor, item.Saturation, item.Contrast, item.Brightness = tint, sat, contrast, bright
	end
end

local function hold(s: State, t: number, dt: number)
	local k = math.clamp(t / DIVE, 0, 1)
	drama(WHITE, -0.95 * math.min(1, k * 4), 0.2 * k, -0.05 * k)
	local root = s.Cast.Root.Position
	local side = if s.From.Position.X >= root.X then 1 else -1
	local eye = root + Vector3.new(side * (13 - k * 5), 3.4 - k * 1.2, 7 - k * 3)
	Camera.step({ Eye = eye, Aim = root + Vector3.new(0, 1.4, -4 + k * 2), Fov = 62 - k * 12, Rate = 14, Roll = side * 0.06 * k }, dt, Vector3.zero)
	rider(s, s.Cast.Root, s.Cast.Pose, true)
	if cue(s, 1) then
		Fx.shake(0.25)
	end
	if t > 0.36 and cue(s, 2) then
		Audio.play("Deep")
		Audio.play("Heart", 0.7)
		Fx.burst("Swirl", root, 3, s.Tone)
		Fx.burst("Twinkle", root, 14, s.Tone)
	end
	Reveal.wash(Util.hex(s.Tone):Lerp(WHITE, 0.6), math.clamp((t - DIVE + 0.14) / 0.14, 0, 1))
end

local function enter(s: State)
	Sky.set(Worlds.Index.Moon, 0)
	place(s, true)
	s.Whale = Beast.new(s.Cast.Name, s.Cast.Variant, folder, BIG);
	(s.Whale :: Beast.Beast):dark(true)
	Fx.Floor = s.At.Y
	s.Sea.Transparency = 0.45
	s.Sea.Color = Util.hex("4b39f0")
	Camera.cut()
end

local function dive(s: State, t: number, dt: number)
	if cue(s, 3) then
		enter(s)
	end
	local whale = s.Whale :: Beast.Beast
	local u = t - DIVE
	local k = math.clamp(u / (LOOK - DIVE), 0, 1)
	Reveal.wash(WHITE, math.clamp(1 - u / 0.22, 0, 1))
	drama(Util.hex("cfc6ff"), 0.05, 0.12, -0.03)
	local rise = ease(k)
	whale:face("Run")
	whale:pose(CFrame.new(s.At + Vector3.new(-14 * (1 - rise), -84 + rise * 40, 58 - rise * 62)) * CFrame.Angles(0, -0.5 * (1 - rise), 0), 30, 0, 90, dt)
	eyesAt(s, u > 0.3)
	local bob = math.sin(t * 3) * 0.12
	rider(s, CFrame.new(s.At + Vector3.new(0, STAND + 0.5 + bob, 2)), Pose.brace(t), true)
	s.Rope:draw(s.At + Vector3.new(0, -9, -3), s.At + Vector3.new(0, STAND + 1.2 + bob, 0.6), 0.4, dt)
	look(s, Vector3.new(0, 84 - k * 18, 13), Vector3.new(0, 0, -2), 60, dt, math.sin(k * 2) * 0.09)
	if u > 0.32 and cue(s, 4) then
		Audio.voice(s.Cast.Name, 0.7, 0.62)
		Flair.wave(CFrame.new(s.At + Vector3.new(0, 0.7, 2)), s.Tone, 46, 1.1)
	end
	if u > 0.78 and cue(s, 5) then
		Audio.play("Heart", 0.72)
		Fx.shake(0.3)
		Flair.wave(CFrame.new(s.At + Vector3.new(0, 0.7, 2)), "ffffff", 74, 0.9)
	end
end

local function meet(s: State, t: number, dt: number)
	local whale = s.Whale :: Beast.Beast
	local u = t - LOOK
	local k = math.clamp(u / (LEAP - LOOK), 0, 1)
	if cue(s, 6) then
		whale:dark(false)
		s.Sea.Transparency = 0.08
		s.Sea.Color = Util.hex("2b1c9c")
		s.Rope:hide()
		eyesAt(s, false)
		Camera.cut()
		Audio.play("Water", 1.2, 0.5)
		Spray.burst({ At = s.At + Vector3.new(0, 1, 36), Count = 26, Size = 1.1, Up = 26, Out = 15, Wide = 9, Colors = s.Colors, Floor = s.At.Y })
	end
	local open = u > 0.36
	whale:face(if open then "Wake" else "Sleep")
	whale.Fold = 0
	local base = CFrame.new(s.At + Vector3.new(0, -15, 0)) * CFrame.Angles(0, math.pi, 0)
	whale:pose(base, 0, 0, 0, dt)
	local want = 2.6 + math.min(1, u * 2.4) * 2.6
	whale:pose(base + Vector3.new(0, s.At.Y + want - whale.Head.Position.Y, 0), 0, 0, 0, 0)
	local small = s.At + Vector3.new(3.4, STAND + 0.5, 45)
	rider(s, CFrame.lookAt(small, small + Vector3.new(-0.5, 0, -1)) * CFrame.Angles(if open then -0.16 else 0, 0, 0), if open then Pose.flail(t * 0.5) else Pose.brace(t), false)
	look(s, Vector3.new(9 - k * 2.5, 6, 60 - k * 5), Vector3.new(1, 9.6, 30), 60 - k * 7, dt, -0.05)
	if open and cue(s, 7) then
		Audio.play("Ask", 0.7)
		Audio.play("Rise")
		Fx.shake(0.42)
		for _, side in { 1, -1 } do
			Fx.burst("Flare", (whale.Head * CFrame.new(side * 2.35 * BIG, 1.6 * BIG, -10.4 * BIG)).Position, 1, s.Tone)
		end
	end
	if u > 0.62 and cue(s, 8) then
		Audio.voice(s.Cast.Name, 1.1, 0.7)
		Fx.shake(0.6)
	end
end

local function leap(s: State, t: number, dt: number)
	if cue(s, 9) then
		Camera.cut()
		Audio.play("Breach")
		Fx.shake(0.9)
		local at = s.At + Vector3.new(-66, 0, 0)
		Spray.burst({ At = at, Count = 74, Size = 3.4, Up = 84, Out = 34, Wide = 13, Colors = s.Colors, Floor = s.At.Y, Life = 2.4 })
		Fx.burst("Foam", at, 26)
		Fx.burst("Shock", at + Vector3.new(0, 16, 6), 1, s.Tone)
		Flair.wave(CFrame.new(at + Vector3.new(0, 0.8, 0)), "ffffff", 130, 1.2)
	end
	local k = 0.14 + 0.36 * ease((t - LEAP) / (RIDE - LEAP))
	local at = fly(s, k, t, dt)
	look(s, Vector3.new(at.X * 0.12, 6, 122), Vector3.new(at.X * 0.4, 34 + at.Y * 0.16, 0), 60, dt, 0, 9)
	s.Glint -= dt
	if s.Glint <= 0 then
		s.Glint = 0.07
		Fx.burst("Sky", s.At + at, 5, s.Colors[#s.Colors])
	end
end

local function ride(s: State, t: number, dt: number)
	local k = 0.5 + 0.1 * (t - RIDE) / (FALL - RIDE)
	local _, hand, tail = fly(s, k, t, dt)
	if cue(s, 10) then
		Camera.cut()
		local rank = Animals.ByName[s.Cast.Name].Rarity
		local rarity = (require(Shared.Rarity) :: any).List[rank]
		Reveal.title(string.upper(rarity.Name), Util.hex(rarity.Top), Animals.title(s.Cast.Name, s.Cast.Variant), WHITE)
		Audio.play("Stars")
		Fx.shake(0.4)
		local heart = (s.Whale :: Beast.Beast).Core.Position
		Fx.burst("Crescent", heart, 4, s.Tone)
		Fx.burst("Sky", heart, 40)
		Fx.burst("Twinkle", heart, 20, s.Tone)
	end
	local mid = hand:Lerp(tail, 0.42)
	local turn = (t - RIDE) * 0.22
	look(s, hand + Vector3.new(-6 - turn * 8, -3.5, 14.5), mid + Vector3.new(2, 2.6, 0), 72, dt, 0.08)
	s.Glint -= dt
	if s.Glint <= 0 then
		s.Glint = 0.06
		Fx.burst("Sky", s.At + hand, 3, s.Colors[(math.floor(t * 20)) % #s.Colors + 1])
	end
end

local function fall(s: State, t: number, dt: number)
	local u = t - FALL
	if cue(s, 11) then
		Camera.cut()
		Reveal.clear()
		Audio.play("Swoosh", 0.7)
	end
	local k = 0.6 + 0.4 * math.min(1, u / 0.62) ^ 1.4
	local at = fly(s, k, t, dt)
	look(s, Vector3.new(66, 7, 66), Vector3.new(at.X, math.max(at.Y, 4) * 0.8, 0), 74, dt, 0, 16)
	if u > 0.46 and cue(s, 12) then
		Audio.play("Breach", 0.86, 1.1)
		Fx.shake(1.1)
		local spot = s.At + Vector3.new(74, 0, 0)
		Spray.burst({ At = spot, Count = 90, Size = 3.8, Up = 70, Out = 30, Wide = 15, Push = Vector3.new(-6, 6, 50), Colors = s.Colors, Floor = s.At.Y, Life = 2 })
		Fx.burst("Foam", spot, 34)
		Fx.burst("Shock", spot + Vector3.new(0, 14, 8), 1, "ffffff")
		Flair.wave(CFrame.new(spot + Vector3.new(0, 0.8, 0)), "ffffff", 150, 1)
	end
	Reveal.wash(Util.hex("dff6ff"), math.clamp((u - 0.72) / 0.2, 0, 1))
end

local Scene = { Length = LENGTH, Beats = { Hold = HOLD, Dive = DIVE, Look = LOOK, Leap = LEAP, Ride = RIDE, Fall = FALL } }

function Scene.Start(cast: any): State
	return start(cast)
end

function Scene.Step(s: State, t: number, dt: number)
	if t < DIVE then
		hold(s, t, dt)
	elseif t < LOOK then
		dive(s, t, dt)
	elseif t < LEAP then
		meet(s, t, dt)
	elseif t < RIDE then
		leap(s, t, dt)
	elseif t < FALL then
		ride(s, t, dt)
	else
		fall(s, t, dt)
	end
end

function Scene.Stop(s: State)
	place(s, false)
	for _, part in s.Eyes do
		Mover.put(part, away)
	end
	if s.Whale then
		s.Whale:dark(false)
		s.Whale:free()
		s.Whale = nil
	end
	s.Rope:hide()
	for _, part in s.Rope.Parts do
		part:Destroy()
	end
	Fx.Floor = 0
	if Sky.World ~= s.World and s.World > 0 then
		Sky.set(s.World, 0)
	end
end

return Scene
