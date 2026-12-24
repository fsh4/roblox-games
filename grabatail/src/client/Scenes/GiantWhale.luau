--!strict
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Rarity = require(Shared.Rarity) :: any
local Util = require(Shared.Util)
local client = script.Parent.Parent
local Avatar = require(client.Avatar)
local Camera = require(client.Camera)
local Constellation = require(client.Constellation)
local Cosmos = require(client.Cosmos)
local Fx = require(client.Fx)
local Giant = require(client.Giant)
local Mover = require(client.Mover)
local Pose = require(client.Pose)
local Audio = require(client.Sound)
local Spray = require(client.Spray)
local Reveal = require(client.UI.Reveal)

export type Setup = { Name: string, Variant: number, Low: CFrame, At: CFrame, Character: Model?, From: CFrame, Fov: number, Shots: { { any } } }

local GiantWhale = { High = 130 }
local SIZE = 2.3
local GRIP = Pose.grip(Pose.hang(0, 0))
local STAND = -Pose.sole(Pose.brace(0))
local WHITE = Color3.new(1, 1, 1)
local MIST = Util.hex("e9dfff")
local SEA = { "4a36d6", "7d6bff", "a9dcff", "ffffff", "ffe27a", "d65fe0" }
local away = CFrame.new(0, -4000, 0)
local FULL = 1900
local HIGH = GiantWhale.High
local DECK = 20

type Shot = (any, number, number, number) -> ()
local shots: { [string]: Shot } = {}

local folder = Instance.new("Folder")
folder.Name = "Scene"
folder.Parent = Workspace

local galaxy: Cosmos.Panel, nova: Cosmos.Panel, halo: Cosmos.Panel = nil :: any, nil :: any, nil :: any
local seed: Part, deck: Part, brim: Part = nil :: any, nil :: any, nil :: any
local trails: { { Part: Part, Trail: Trail } } = {}

local function streak(): { Part: Part, Trail: Trail }
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = away
	part.Parent = folder
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.CFrame, b.CFrame = CFrame.new(0, -2, 0), CFrame.new(0, 2, 0)
	a.Parent, b.Parent = part, part
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a, b
	trail.Lifetime = 0.9
	trail.FaceCamera = true
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	trail.Enabled = false
	trail.Parent = part
	return { Part = part, Trail = trail }
end

local function solid(shape: Enum.PartType, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Shape = shape
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Material = material
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.CFrame = away
	part.Parent = folder
	return part
end

local function build()
	if seed then
		return
	end
	galaxy, nova, halo = Cosmos.panel("Galaxy", Enum.NormalId.Front), Cosmos.panel("Burst", Enum.NormalId.Front), Cosmos.panel("Glow", Enum.NormalId.Front)
	for index = 1, 3 do
		trails[index] = streak()
	end
	seed = solid(Enum.PartType.Ball, Enum.Material.Neon)
	deck = solid(Enum.PartType.Cylinder, Enum.Material.SmoothPlastic)
	brim = solid(Enum.PartType.Cylinder, Enum.Material.Neon)
	brim.Color = Util.hex("9ff2ff")
	deck.Color, deck.Reflectance = Util.hex("1c1266"), 0.12
	deck.Size = Vector3.new(1.4, DECK, DECK)
	brim.Size = Vector3.new(0.8, DECK + 1, DECK + 1)
end

local function ease(k: number): number
	local x = math.clamp(k, 0, 1)
	return x * x * (3 - 2 * x)
end

local function out(k: number): number
	return 1 - (1 - math.clamp(k, 0, 1)) ^ 3
end

local function cue(s: any, name: string, ready: boolean?): boolean
	if ready == false or s.Told[name] then
		return false
	end
	s.Told[name] = true
	return true
end

local function look(s: any, eye: Vector3, aim: Vector3, fov: number, dt: number, roll: number?, rate: number?)
	Camera.step({ Eye = s.At * eye, Aim = s.At * aim, Fov = fov, Rate = rate or 30, Roll = roll }, dt, Vector3.zero)
end

local function drama(tint: Color3, sat: number, contrast: number, bright: number)
	local item = Lighting:FindFirstChild("Drama") :: ColorCorrectionEffect?
	if item then
		item.TintColor, item.Saturation, item.Contrast, item.Brightness = tint, sat, contrast, bright
	end
end

local function facing(s: any, spot: Vector3, spin: number, tilt: number): CFrame
	local eye = (Workspace.CurrentCamera :: Camera).CFrame.Position
	local at = s.At * spot
	return CFrame.lookAt(at, eye) * CFrame.Angles(tilt, 0, 0) * CFrame.Angles(0, 0, spin)
end

local function sky(s: any, spot: Vector3, size: number, clear: number, tilt: number)
	Cosmos.show(galaxy, facing(s, spot, s.Clock * 0.5, tilt), size, clear)
end

local function rider(s: any, root: CFrame, pose: Pose.Pose, hold: boolean)
	local character = s.Character
	if character and character.Parent then
		Avatar.set(character, root, pose, hold)
	end
end

local function lift(at: CFrame?)
	local turn = CFrame.Angles(0, 0, math.pi / 2)
	Mover.put(deck, if at then at * CFrame.new(0, -0.35, 0) * turn else away)
	Mover.put(brim, if at then at * CFrame.new(0, -0.4, 0) * turn else away)
end

local function stand(s: any, lean: number, pose: Pose.Pose, hold: boolean)
	lift(s.At)
	rider(s, s.At * CFrame.new(0, STAND + 0.35, 0) * CFrame.Angles(lean, 0, 0), pose, hold)
end

local function hanging(s: any, along: Vector3, t: number): Vector3
	local hand = s.Giant:spot("Fluke", Vector3.new(0, 5, 114))
	local flow = along.Unit
	local face = if math.abs(flow.Y) > 0.96 then CFrame.lookAlong(hand, flow, Vector3.zAxis) else CFrame.lookAlong(hand, flow)
	rider(s, face * CFrame.Angles(-math.pi / 2 + 0.2 + math.sin(t * 5) * 0.12, 0, 0) * CFrame.Angles(0, math.sin(t * 8) * 0.3, 0) * CFrame.new(-GRIP), Pose.hang(t, 1), true)
	return hand
end

local function wake(s: any)
	for index, item in trails do
		local spot = s.Giant:spot("Fluke", if index == 1 then Vector3.new(33, 5, 122) elseif index == 2 then Vector3.new(-33, 5, 122) else Vector3.new(0, 4, 113))
		item.Trail.Color = ColorSequence.new(if index == 3 then Util.hex(s.Tone) else Util.hex("ffe27a"))
		item.Part.CFrame = CFrame.new(spot)
		if not item.Trail.Enabled then
			item.Trail:Clear()
			item.Trail.Enabled = true
		end
	end
end

local function calm()
	for _, item in trails do
		item.Trail.Enabled = false
	end
end

local function splash(s: any, x: number, z: number, count: number, up: number, size: number)
	local at = s.At * Vector3.new(x, 2 - HIGH, z)
	Spray.burst({ At = at, Count = count, Size = size, Up = up, Out = up * 0.34, Wide = 46, Colors = s.Colors, Floor = s.Low.Y, Life = 3.4 })
	Fx.burst("Geyser", at, 18, "cfe6ff")
	Fx.burst("Cloud", at + Vector3.new(0, 40, 0), 6, "8a5bff")
	Fx.burst("Cloud", at + Vector3.new(0, 24, 0), 5, "ff7fd6")
	Fx.burst("Comet", at + Vector3.new(0, 14, 0), 40, s.Tone)
end

local function body(s: any, dt: number, web: number, glow: number)
	s.Stars:step(s.Giant, s.Drawn, web, glow)
end

function shots.Grab(s: any, u: number, k: number, dt: number)
	local root = s.Root.Position
	local side = if s.From.Position.X >= root.X then 1 else -1
	local flash = u < 0.05
	drama(if flash then WHITE else WHITE:Lerp(Util.hex("b8a8ff"), k), if u < 0.22 then -1 else -0.75, if flash then 1.6 elseif u < 0.22 then 0.75 else 0.35, if flash then 0.35 else -0.02)
	Camera.step({ Eye = root + Vector3.new(side * (11 - k * 5.5), 2.2 - k * 1.4, 5 - k * 4), Aim = root + Vector3.new(0, 1.2, -5 + k * 2), Fov = 64 - k * 16, Rate = 16, Roll = side * (0.05 + 0.1 * k) }, dt, Vector3.zero)
	rider(s, s.Root, s.Held, true)
	if cue(s, "grab") then
		Audio.play("Heart", 0.8)
		Fx.shake(0.55)
		Fx.burst("Flare", root + Vector3.new(0, 1.5, -3), 1, s.Tone)
	end
	if cue(s, "pulse", u > 0.34) then
		Audio.play("Heart", 0.68)
		Audio.play("Deep")
		Fx.shake(0.3)
		Fx.burst("Swirl", root, 3, s.Tone)
		Fx.burst("Twinkle", root, 12, s.Tone)
	end
end

function shots.Turn(s: any, u: number, k: number, dt: number)
	if cue(s, "turn") then
		s.Vanish()
		Camera.cut()
		Audio.play("Riser")
		Audio.play("Sweep", 1, 0.9)
		Fx.shake(0.5)
		Fx.burst("Star", s.Low * Vector3.new(0, 4, -4), 14, s.Tone)
	end
	local tone = Util.hex(s.Tone)
	Cosmos.dusk(ease(u / (s.Long * 0.9)))
	Cosmos.spread(s.Low, 6 + 520 * ease(k) ^ 1.8, tone)
	drama(WHITE:Lerp(Util.hex("dcd2ff"), k), -0.5 * (1 - k), 0.12, 0)
	local rise = math.clamp((u - 0.12) / (s.Long - 0.12), 0, 1)
	local at = Vector3.new(math.sin(rise * 9) * 4 * (1 - rise), 5 + rise ^ 2.4 * 46, -6 - rise ^ 2.4 * 24)
	seed.Color = tone:Lerp(WHITE, 0.55)
	seed.Size = Vector3.one * (1.6 + rise * 3 + math.sin(u * 40) * 0.3)
	Mover.put(seed, CFrame.new(s.Low * at))
	Cosmos.show(halo, facing(s, s.At:PointToObjectSpace(s.Low * at), 0, 0), 12 + rise * 22, 0.12, tone:Lerp(WHITE, 0.4))
	s.Glint -= dt
	if s.Glint <= 0 then
		s.Glint = 0.05
		Fx.burst("Sky", s.Low * at, 4, s.Tone)
	end
	local up = ease(k) * 0.35
	lift(s.Low * CFrame.new(0, up, 0))
	rider(s, s.Low * CFrame.new(0, STAND + 0.35 + up, 0) * CFrame.Angles(0.1 + 0.16 * k, 0, 0), Pose.brace(u), true)
	local pull = ease(k)
	Camera.step({ Eye = s.Low * Vector3.new(4.5 - pull, 1.6 + pull * 1.4, 10 + pull * 8), Aim = s.Low * Vector3.new(0, 4 + (at.Y - 5) * 0.4, -20), Fov = 64 + pull * 12, Rate = 30, Roll = -0.05 + pull * 0.05 }, dt, Vector3.zero)
	Reveal.wash(WHITE, math.clamp((k - 0.86) / 0.14, 0, 1) * 0.85)
end

function shots.Rise(s: any, u: number, k: number, dt: number)
	if cue(s, "rise") then
		Camera.cut()
		Mover.put(seed, away)
		Cosmos.show(halo, nil, 1, 1)
		Audio.play("Sweep", 0.75)
		Audio.play("Deep", 1.2, 0.8)
		Fx.shake(0.4)
	end
	Reveal.wash(WHITE, 0.85 * math.clamp(1 - u / 0.2, 0, 1))
	Cosmos.dusk(1)
	Cosmos.spread(s.Low, 526 + (FULL - 526) * ease(k) ^ 1.6, Util.hex(s.Tone))
	drama(Util.hex("e8e0ff"), 0.05, 0.12, 0)
	local climb = out(k)
	local y = -44 * (1 - climb)
	local base = s.At * CFrame.new(0, y, 0)
	lift(base)
	rider(s, base * CFrame.new(0, STAND + 0.35, 0) * CFrame.Angles(0.12, 0, 0), Pose.brace(s.Clock), true)
	s.Glint -= dt
	if s.Glint <= 0 then
		s.Glint = 0.04
		if k < 0.6 then
			Fx.burst("Sky", base * Vector3.new(0, -5, 0), 4, s.Tone)
		end
	end
	local tip = ease((k - 0.45) / 0.55)
	look(s, Vector3.new(9 - tip * 6, y + 30 - tip * 24, 17 + tip * 3), Vector3.new(-2 + tip * 2, y - 6 + tip * 20, -8 - tip * 60), 72 + tip * 4, dt, 0.14 * (1 - tip))
end

local function float(s: any, turn: number, lift: number, jaw: number, amount: number)
	local shape = Giant.swim(s.Clock * 2.1, amount)
	shape.Jaw = jaw
	shape.Head = (shape.Head or 0) + jaw * 0.35
	s.Giant:pose(s.At * CFrame.new(-20, 128 + lift, -300) * CFrame.Angles(0, -math.pi / 2 - turn, 0) * CFrame.Angles(0.13, 0, 0.1), shape, s.Unseen)
end

function shots.Draw(s: any, u: number, k: number, dt: number)
	if cue(s, "draw") then
		Audio.play("Shine", 0.6, 0.8)
	end
	Cosmos.dusk(1)
	Cosmos.spread(s.Low, FULL, Util.hex(s.Tone))
	s.Unseen = true
	s.Drawn = k * 1.12
	float(s, 0, 0, 0, 0.16)
	local lit = s.Stars:step(s.Giant, s.Drawn, 1, 1)
	if lit > 0 then
		Audio.play("Shine", 0.72 + lit * 0.045, 0.6)
		if lit == 22 then
			Audio.play("Heart", 0.9)
		end
	end
	drama(Util.hex("e8e0ff"), 0.05, 0.12, 0)
	stand(s, 0.24, Pose.brace(s.Clock), true)
	sky(s, Vector3.new(420, 640, -1500), 760, 1 - 0.75 * k, 0.75)
	look(s, Vector3.new(3 + k * 2, 2.4, 18 - k * 3), Vector3.new(0, 62 + k * 12, -160), 78 - k * 4, dt, k * 0.02, 9)
end

function shots.Wake(s: any, u: number, k: number, dt: number)
	if cue(s, "wake") then
		s.Unseen = false
		s.Giant:ink(true)
		s.Giant:rim(Util.hex(s.Tone):Lerp(WHITE, 0.4))
		Audio.play("Glory")
		Audio.play("Boomer", 0.7, 0.8)
		Fx.shake(0.8)
		Reveal.wash(WHITE, 0.55)
	end
	if cue(s, "skin", u > 0.16) then
		s.Giant:ink(false)
		for _, spot in { 2, 7, 12, 17, 22 } do
			Fx.burst("Comet", Constellation.spot(s.Giant, spot), 12, s.Colors[spot % #s.Colors + 1])
		end
		Fx.burst("Cloud", s.Giant.At.Body.Position, 8, "7d5bff")
		Fx.burst("Cloud", s.Giant.At.Waist.Position, 6, "ff7fd6")
	end
	Reveal.wash(WHITE, 0.55 * math.clamp(1 - u / 0.28, 0, 1))
	local turn = ease((u - 0.1) / (s.Long - 0.1))
	float(s, turn * 0.42, math.sin(turn * math.pi) * 16, 0.12 + 0.2 * turn, 0.3)
	body(s, dt, math.clamp(1 - u / 0.4, 0, 1), 1 - 0.55 * ease(u / 0.5))
	drama(Util.hex("ece6ff"), 0.12, 0.14, 0)
	stand(s, 0.24, Pose.brace(s.Clock), true)
	sky(s, Vector3.new(420, 640, -1500), 760, 0.2, 0.75)
	look(s, Vector3.new(5 + k * 2, 2.4, 15 - k * 2), Vector3.new(0, 74 + k * 4, -160), 74 - k * 6, dt, 0.02 + k * 0.04)
end

function shots.Face(s: any, u: number, k: number, dt: number)
	if cue(s, "face") then
		Camera.cut()
		s.Giant:rim(Util.hex(s.Tone):Lerp(WHITE, 0.2))
	end
	local open = ease((u - 0.34) / 0.22)
	local near = out(u / 0.5)
	local shape = Giant.swim(s.Clock * 2.1, 0.12)
	shape.Jaw = 0.06 + open * (0.66 + math.sin(u * 34) * 0.03)
	shape.Head = 0.1 * (1 - near) + open * 0.24
	shape.Lift, shape.Tip, shape.Sweep = 0.24 + open * 0.2, 0.3, 0.25
	s.Giant:pose(s.At * CFrame.new(70 - near * 8, 66 + (1 - near) * 46, -262 + near * 34) * CFrame.Angles(0, math.pi + 0.42, 0) * CFrame.Angles(-0.1 - 0.06 * near, 0, -0.07), shape)
	body(s, dt, 0, 0.42)
	local back = out((u - 0.42) / 0.5) * 5
	lift(s.At)
	rider(s, s.At * CFrame.new(0, STAND + 0.35 + (if u > 0.42 then math.sin(math.min(1, (u - 0.42) / 0.5) * math.pi) * 1.6 else 0), back) * CFrame.Angles(0.24 + open * 0.3, 0, 0), if u > 0.42 then Pose.flail(s.Clock * 0.6) else Pose.brace(s.Clock), false)
	sky(s, Vector3.new(-700, 620, -1500), 900, 0.2, 0.6)
	look(s, Vector3.new(6.5 + k, 2, 22 + k * 2), Vector3.new(4, 17 + k * 3, -40), 74 - near * 6 + open * 6, dt, -0.05)
	if cue(s, "open", u > 0.36) then
		Audio.play("Whalesong")
		Audio.play("Deep", 0.8)
		Fx.shake(1)
		Fx.burst("Shock", s.At * Vector3.new(-6, 26, -46), 1, s.Tone)
		Fx.burst("Flare", Constellation.spot(s.Giant, 22), 1, s.Tone)
		Fx.burst("Gust", s.At * Vector3.new(0, 14, -40), 22, "cfe6ff")
	end
	if cue(s, "sing", u > 0.62) then
		Fx.shake(0.8)
		Fx.burst("Shock", s.At * Vector3.new(-6, 30, -52), 1, "ffffff")
		Fx.burst("Swirl", s.At * Vector3.new(0, 1.4, 2), 3, s.Tone)
	end
end

function shots.Pass(s: any, u: number, k: number, dt: number)
	if cue(s, "pass") then
		Camera.cut()
		Audio.play("Whalesong", 0.9)
		Audio.play("Gale", 0.8, 0.9)
		s.Giant:rim(Util.hex(s.Tone):Lerp(WHITE, 0.2))
	end
	local glide = 0.04 + 0.96 * (k - 0.05 * math.sin(k * math.pi * 2))
	local dip = ease((k - 0.45) / 0.5)
	local shape = Giant.swim(s.Clock * 1.9, 0.13)
	shape.Jaw, shape.Head = 0.05, 0.05
	shape.Lift, shape.Tip, shape.Sweep = 0.3 - dip * 0.35, 0.25, 0.1
	s.Giant:pose(s.At * CFrame.new(0, 78 + dip * 30, -330 + 590 * glide) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0.04 + dip * 0.24, 0, 0.05), shape)
	body(s, dt, 0, 0.55)
	local hand = s.Giant:spot("Fluke", Vector3.new(0, 5, 114))
	local catch = ease((k - 0.8) / 0.12)
	lift(s.At)
	if catch < 1 then
		local foot = s.At * Vector3.new(0, STAND + 0.35, 0)
		local spot: Vector3 = foot:Lerp(hand - Vector3.new(0, 4, 0), catch)
		rider(s, CFrame.new(spot) * s.At.Rotation * CFrame.Angles(0.3 * (1 - catch), 0, 0), if catch > 0 then Pose.flail(s.Clock) else Pose.brace(s.Clock), false)
	else
		hanging(s, s.At:VectorToWorldSpace(Vector3.new(0, 0.5, 1)), s.Clock)
	end
	drama(Util.hex("ece6ff"), 0.12, 0.14, 0)
	sky(s, Vector3.new(-300, 700, -1500), 1000, 0.15, 0.6)
	local aim = Vector3.new(0, 44 + ease(k / 0.5) * 40 - dip * 18, -70 + k * 20):Lerp(s.At:PointToObjectSpace(hand), ease((k - 0.74) / 0.14) * 0.85)
	look(s, Vector3.new(6 + k * 3, 2, 19 + dip * 8), aim, 84 - k * 6, dt, 0.05 - k * 0.1)
	s.Glint -= dt
	if s.Glint <= 0 then
		s.Glint = 0.06
		Fx.burst("Gust", s.At * Vector3.new(math.random(-20, 20), 4 + math.random() * 10, -30), if k < 0.6 then 3 else 0, "cfe6ff", s.At:VectorToWorldSpace(Vector3.zAxis))
		if k < 0.6 then
			Fx.burst("Sky", Constellation.spot(s.Giant, math.random(1, 22)), 3, s.Tone)
		end
		Fx.shake(0.12)
	end
	if cue(s, "catch", k > 0.8) then
		Audio.play("Leap", 0.8, 1)
		Audio.play("Riser", 2, 0.7)
		Fx.shake(0.5)
	end
end

local function arc(k: number): (Vector3, Vector3)
	return Vector3.new(-318 + 636 * k, -306 + 400 * math.sin(math.pi * k), -310), Vector3.new(636, 400 * math.pi * math.cos(math.pi * k), 0).Unit
end

function shots.Leap(s: any, u: number, k: number, dt: number)
	if cue(s, "leap") then
		if cue(s, "turn") then
			s.Vanish()
			local info = Rarity.List[Animals.ByName[s.Name].Rarity]
			Reveal.title(string.upper(info.Name), Util.hex(info.Top), Animals.title(s.Name, s.Variant), WHITE)
		end
		Camera.cut()
		Cosmos.dusk(1)
		Cosmos.spread(s.Low, FULL, Util.hex(s.Tone))
		s.Unseen = false
		s.Drawn = 2
		s.Giant:ink(false)
		s.Giant:rim(Util.hex(s.Tone):Lerp(WHITE, 0.4))
		s.Giant:lids(false)
		Audio.play("Plunge", 0.8, 1.1)
		Fx.shake(0.9)
	end
	if cue(s, "burst", u > 0.06) then
		splash(s, -236, -310, 64, 210, 13)
	end
	local slow = 0.03 + 0.94 * (k + 0.07 * math.sin(k * math.pi * 2))
	lift(nil)
	local at, along = arc(slow)
	local shape = Giant.swim(s.Clock * 2.6, 0.2)
	local curl = 0.2
	for index = 1, 4 do
		(shape.Bend :: any)[index] += curl * (if index == 4 then 0.5 + math.cos(slow * math.pi) * 0.9 else 1)
	end
	shape.Head = -0.16 + 0.12 * math.cos(slow * math.pi)
	shape.Jaw = 0.34 * math.clamp(1 - math.abs(slow - 0.3) * 4, 0, 1)
	shape.Lift, shape.Tip = 0.75 - slow * 1.1, 0.5 - slow
	s.Giant:pose(CFrame.lookAlong(s.At * at, s.At:VectorToWorldSpace(along)) * CFrame.Angles(0, 0, 0.18 + slow * 0.5), shape)
	body(s, dt, 0, 0.5)
	hanging(s, s.At:VectorToWorldSpace(along), s.Clock)
	wake(s)
	drama(Util.hex("efe8ff"), 0.12, 0.14, 0)
	sky(s, Vector3.new(60, 300, -1500), 1400, 0.08, 0.35)
	look(s, Vector3.new(-10 + k * 20, 26 + k * 8, 44), Vector3.new(at.X * 0.14, -8 + at.Y * 0.1, -310), 72 - k * 4, dt, -0.03 + k * 0.06)
	s.Glint -= dt
	if s.Glint <= 0 then
		s.Glint = 0.08
		Fx.burst("Comet", s.Giant.At.TailB.Position, 5, s.Colors[math.floor(u * 20) % #s.Colors + 1])
	end
	if cue(s, "apex", k > 0.42) then
		Audio.play("Whalesong", 1.25, 0.7)
		Fx.burst("Comet", s.At * at, 30, "ffe27a")
	end
	if cue(s, "land", slow > 0.72) then
		splash(s, 250, -310, 44, 170, 12)
		Fx.shake(0.9)
		Audio.play("Plunge", 0.7, 0.9)
	end
end

function shots.Tail(s: any, u: number, k: number, dt: number)
	if cue(s, "tail") then
		Camera.cut()
		local info = Rarity.List[Animals.ByName[s.Name].Rarity]
		Reveal.title(string.upper(info.Name), Util.hex(info.Top), Animals.title(s.Name, s.Variant), WHITE)
		Audio.play("Glory", 1.1)
		Fx.shake(0.4)
	end
	local shape = Giant.swim(s.Clock * 3, 0.36)
	local at = Vector3.new(-40 + k * 40, 96 + math.sin(k * 3) * 8, -40 - k * 110)
	lift(nil)
	s.Giant:pose(s.At * CFrame.new(at) * CFrame.Angles(0, -0.55, 0) * CFrame.Angles(0.1, 0, 0.16 - k * 0.3), shape)
	body(s, dt, 0, 0.42)
	local hand: Vector3
	if s.Character then
		hand = hanging(s, s.Giant.At.TailB.LookVector + Vector3.new(0, 0.35, 0), s.Clock)
	else
		hand = s.Giant:spot("Fluke", Vector3.new(0, 5, 114))
	end
	wake(s)
	sky(s, Vector3.new(500, 520, -1700), 1300, 0.08, 0.5)
	local here = s.At:PointToObjectSpace(hand)
	local pull = ease(k) ^ 1.3
	look(s, here + Vector3.new(-10 - pull * 62, 12 + pull * 62, 20 + pull * 62), here + Vector3.new(4 + pull * 26, 2 - pull * 14, -14 - pull * 120), 70, dt, 0.1 - k * 0.06)
	s.Glint -= dt
	if s.Glint <= 0 then
		s.Glint = 0.07
		Fx.burst("Sky", hand, 4, s.Colors[math.floor(u * 20) % #s.Colors + 1])
	end
end

function shots.Plunge(s: any, u: number, k: number, dt: number)
	if cue(s, "plunge") then
		Camera.cut()
		calm()
		Reveal.clear()
		Audio.play("Sweep", 0.6)
		s.Giant:rim(Util.hex(s.Tone):Lerp(WHITE, 0.4))
	end
	local hit = s.Long * 0.66
	local fall = math.clamp(u / hit, 0, 1) ^ 1.7
	local along = Vector3.new(-0.16, -0.72, 0.68).Unit
	local to = Vector3.new(0, 10, -8) - along * 72 * SIZE
	local from = to - along * 380
	local shape = Giant.swim(s.Clock * 4, 0.16)
	shape.Jaw = 0.1 + 0.72 * ease((u / hit - 0.25) / 0.5)
	shape.Head = 0.05 + (shape.Jaw or 0) * 0.3
	shape.Lift, shape.Sweep, shape.Tip = 0.35 - fall * 0.7, 0.1 + fall * 0.55, 0.3
	s.Giant:pose(CFrame.lookAlong(s.At * from:Lerp(to, fall), s.At:VectorToWorldSpace(along)) * CFrame.Angles(0, 0, (1 - fall) * 0.7), shape)
	body(s, dt, 0, 0.42)
	stand(s, 0.35, Pose.flail(s.Clock * 0.5), false)
	sky(s, Vector3.new(-160, 1150, -1300), 1500, 0.1, 0.2)
	look(s, Vector3.new(5, 2, 17), Vector3.new(6 - fall * 6, 128 - fall * 84, -140 + fall * 40), 80 - fall * 10, dt, 0.1 - fall * 0.1, 40)
	if cue(s, "hit", u >= hit) then
		Audio.play("Plunge", 0.72, 1.2)
		Audio.play("Boomer", 0.6, 0.9)
		Fx.shake(1.3)
		Spray.burst({ At = s.At * Vector3.new(0, 0, -16), Count = 50, Size = 4, Up = 60, Out = 50, Wide = 10, Colors = s.Colors, Floor = s.Low.Y, Life = 1.2 })
		Fx.burst("Shock", s.At * Vector3.new(0, 20, -20), 1, "ffffff")
	end
	if u >= hit then
		local boom = (u - hit) / (s.Long - hit)
		Cosmos.show(nova, facing(s, Vector3.new(0, 34, -34), boom * 0.5, 0), 40 + out(boom) * 300, 0, Util.hex("fff3d8"))
		Reveal.wash(MIST, math.clamp(boom * 1.25, 0, 0.92))
	end
end

function shots.Back(s: any, u: number, k: number, dt: number)
	if cue(s, "back") then
		Camera.cut()
		s.Giant:pose(away, {}, true)
		s.Giant:rim(nil)
		lift(nil)
		Spray.clear()
		body(s, dt, 0, 0)
		Cosmos.show(galaxy, nil, 1, 1)
		s.Return()
		Audio.play("Sweep", 1.35, 0.6)
		Audio.play("Lucky", 1, 0.6)
		Fx.shake(0.4)
	end
	local root = s.Root.Position
	Reveal.wash(MIST, 0.92 * math.clamp(1 - u / 0.3, 0, 1))
	local home = ease(u / (s.Long * 0.9))
	Cosmos.dusk(1 - home)
	Cosmos.spread(s.Low, FULL * (1 - home) ^ 2.4, Util.hex(s.Tone))
	drama(WHITE, 0.1 * (1 - k), 0.12 * (1 - k), 0)
	Cosmos.show(nova, facing(s, s.At:PointToObjectSpace(root) + Vector3.new(0, 3, -9), u, 0), 60 * (1 - out(u / 0.5)) + 1, math.clamp(u / 0.5, 0, 1), Util.hex(s.Tone):Lerp(WHITE, 0.6))
	rider(s, s.Root, s.Held, true)
	if cue(s, "pop", u > 0.12) then
		Fx.burst("Star", root + Vector3.new(0, 4, -8), 26, "ffe27a")
		Fx.burst("Twinkle", root + Vector3.new(0, 4, -8), 10, s.Tone)
	end
	local view = s.From
	local far = 1 - ease(u / (s.Long * 0.85))
	Camera.step({ Eye = view.Position + Vector3.new(0, far * 3, far * 5), Aim = view.Position + view.LookVector * 30, Fov = s.Fov + far * 8, Rate = 30 }, dt, Vector3.zero)
end

local function none() end

function GiantWhale.start(set: Setup): any
	build()
	local skin = Animals.Variants[set.Variant]
	local colors = table.clone(SEA)
	if set.Variant > 1 then
		colors[2], colors[5] = skin.Color, skin.Color
	end
	local tone = if set.Variant > 1 then skin.Color else "9ff2ff"
	local list, t = {}, 0
	for _, row in set.Shots do
		table.insert(list, { Name = row[1], From = t, Long = row[2] })
		t += row[2]
	end
	local film = Lighting:FindFirstChild("Drama") :: ColorCorrectionEffect?
	if film then
		film.Enabled = true
	end
	Cosmos.open()
	return {
		Name = set.Name, Variant = set.Variant, Low = set.Low, At = set.At, Character = set.Character, From = set.From, Fov = set.Fov, Shots = list, Length = t, Index = 0, Long = 1,
		Giant = Giant.new(set.Name, set.Variant, folder, SIZE), Stars = Constellation.new(tone), Tone = tone, Colors = colors, Told = {}, Clock = 0, Glint = 0, Drawn = 0, Unseen = true,
		Root = set.At, Held = Pose.brace(0), Vanish = none, Return = none,
	}
end

function GiantWhale.step(s: any, t: number, dt: number)
	s.Clock += dt
	for index, shot in s.Shots do
		if t < shot.From + shot.Long or index == #s.Shots then
			local u = t - shot.From
			s.Index, s.Long = index, shot.Long
			shots[shot.Name](s, u, math.clamp(u / shot.Long, 0, 1), dt)
			return
		end
	end
end

function GiantWhale.stop(s: any)
	s.Giant:free()
	s.Stars:free()
	calm()
	for _, item in trails do
		item.Part.CFrame = away
	end
	for _, panel in { galaxy, nova, halo } do
		Cosmos.show(panel, nil, 1, 1)
	end
	Mover.put(seed, away)
	lift(nil)
	local film = Lighting:FindFirstChild("Drama") :: ColorCorrectionEffect?
	if film then
		film.Enabled = false
	end
	Cosmos.close()
end

return GiantWhale
