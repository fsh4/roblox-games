--!strict
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Rarity = require(Shared.Rarity) :: any
local Util = require(Shared.Util)
local client = script.Parent.Parent
local Assets = require(client.Assets)
local Avatar = require(client.Avatar)
local Camera = require(client.Camera)
local Colossus = require(client.Colossus)
local Cosmos = require(client.Cosmos)
local Flair = require(client.Flair)
local Fx = require(client.Fx)
local Models = require(client.Models)
local Mover = require(client.Mover)
local Pose = require(client.Pose)
local Audio = require(client.Sound)
local Spray = require(client.Spray)
local Themes = require(client.Scenes.Themes)
local Track = require(client.Scenes.Track)
local Reveal = require(client.UI.Reveal)

export type View = (number, any?) -> (Vector3, Vector3, number, number)
export type Prop = { Name: string, X: number, Z: number, Size: number, Yaw: number?, Y: number? }
export type Scatter = { Names: { string }, Count: number, Near: number, Far: number, Size: { number }, Seed: number, Lane: number? }
export type Film = {
	Name: string, Theme: string, Size: number, Tone: string, Mist: string, Colors: { string },
	Long: number, From: number, Title: number, Cam: View, Play: (any, number, number) -> (), Lead: ((any, number, number) -> ())?,
	Props: { Prop }?, Scatter: { Scatter }?, Grab: string, Setup: ((any) -> ())?,
	Slow: { { number } }?, Cuts: { number }?, Cues: { { any } }?,
}
export type Mode = "Road" | "Quick" | "Long" | "Short"
export type Setup = { Film: Film, Variant: number, Low: CFrame, Character: Model?, From: CFrame, Fov: number, Mode: Mode }

local Director = { High = 420, Void = 3400 }
local MODES: { [string]: { number } } = { Road = { 1.05, 1 }, Quick = { 0.75, 0.8 }, Long = { 0, 0 }, Short = { 0, 0 } }
local VEIL, LIFT, CALM = 0.3, 0.45, 0.42
local OVER, CRANE, REACH = Vector3.new(0, 11, 4), Vector3.new(0, 20, 22), 40
local GRIP = Pose.grip(Pose.hang(0, 0))
local STAND = -Pose.sole(Pose.brace(0))
local WHITE = Color3.new(1, 1, 1)
local away = CFrame.new(0, -4000, 0)
local BOLT = 9
local TICK, EDGE, HIT = 1 / 60, 0.14, 0.12

local folder = Instance.new("Folder")
folder.Name = "Film"
folder.Parent = Workspace

local panels: { [string]: Cosmos.Panel } = {}
local trails: { { Part: Part, Trail: Trail } } = {}
local bolts: { Part } = {}
local cloud: Part, drops: ParticleEmitter = nil :: any, nil :: any
local paces: { [string]: { number } } = {}
local used: { { Name: string, Part: MeshPart } } = {}

function Director.part(shape: Enum.PartType, material: Enum.Material, color: string): Part
	local part = Instance.new("Part")
	part.Shape = shape
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Material = material
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Color = Util.hex(color)
	part.CFrame = away
	part.Parent = folder
	return part
end

local function streak(): { Part: Part, Trail: Trail }
	local part = Director.part(Enum.PartType.Block, Enum.Material.SmoothPlastic, "ffffff")
	part.Transparency = 1
	part.Size = Vector3.one
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.CFrame, b.CFrame = CFrame.new(0, -0.6, 0), CFrame.new(0, 0.6, 0)
	a.Parent, b.Parent = part, part
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a, b
	trail.Lifetime = 0.7
	trail.FaceCamera = true
	trail.LightEmission = 0.8
	trail.LightInfluence = 0
	trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	trail.Enabled = false
	trail.Parent = part
	return { Part = part, Trail = trail }
end

local function none(_: any?) end

local function build()
	if cloud then
		return
	end
	for index = 1, 6 do
		trails[index] = streak()
	end
	for index = 1, BOLT do
		bolts[index] = Director.part(Enum.PartType.Block, Enum.Material.Neon, "f4fbff")
	end
	cloud = Director.part(Enum.PartType.Block, Enum.Material.SmoothPlastic, "ffffff")
	cloud.Name = "Weather"
	cloud.Transparency = 1
	cloud.Size = Vector3.new(150, 60, 150)
	drops = Instance.new("ParticleEmitter")
	drops.Enabled = false
	drops.Parent = cloud
end

local function weather(row: Themes.Air?)
	drops.Enabled = row ~= nil
	if not row then
		Mover.put(cloud, away)
		return
	end
	drops.Texture = Assets.Images[row.Image] or ""
	drops.Rate = row.Rate
	drops.Lifetime = NumberRange.new(row.Life * 0.8, row.Life * 1.2)
	drops.Speed = NumberRange.new(row.Speed * 0.7, row.Speed * 1.2)
	drops.Size = NumberSequence.new(row.Size[1], row.Size[2])
	drops.Acceleration = row.Fall
	drops.Color = ColorSequence.new(Util.hex(row.Color))
	drops.LightEmission = row.Glow or 0
	drops.LightInfluence = 0
	drops.RotSpeed = NumberRange.new(-(row.Spin or 0), row.Spin or 0)
	drops.Rotation = NumberRange.new(0)
	drops.SpreadAngle = Vector2.new(row.Spread or 0, row.Spread or 0)
	drops.EmissionDirection = if row.Rise then Enum.NormalId.Top else Enum.NormalId.Bottom
	drops.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.15), NumberSequenceKeypoint.new(0.8, 0.3), NumberSequenceKeypoint.new(1, 1) })
end

function Director.ease(k: number): number
	local x = math.clamp(k, 0, 1)
	return x * x * (3 - 2 * x)
end

function Director.out(k: number): number
	return 1 - (1 - math.clamp(k, 0, 1)) ^ 3
end

function Director.hump(k: number): number
	return math.sin(math.clamp(k, 0, 1) * math.pi)
end

function Director.at(s: any, time: number): boolean
	return s.Last < time and s.Now >= time
end

function Director.span(t: number, from: number, to: number): number
	return Director.ease((t - from) / (to - from))
end

function Director.every(s: any, gap: number, dt: number): boolean
	s.Glint -= dt
	if s.Glint <= 0 then
		s.Glint = gap
		return true
	end
	return false
end

function Director.tint(color: Color3?, sat: number, contrast: number, bright: number)
	local item = Lighting:FindFirstChild("Drama") :: ColorCorrectionEffect?
	if item then
		item.TintColor, item.Saturation, item.Contrast, item.Brightness = color or WHITE, sat, contrast, bright
	end
end

function Director.impact(s: any)
	s.Hit = s.Clock
	Fx.shake(0.42)
end

function Director.lines(k: number)
	Reveal.lines(k)
end

function Director.wash(color: string, amount: number)
	Reveal.wash(Util.hex(color), math.clamp(amount, 0, 1))
end

function Director.place(s: any, x: number, y: number, z: number, yaw: number?, pitch: number?, roll: number?): CFrame
	return s.At * CFrame.new(x, y, z) * CFrame.Angles(0, yaw or 0, 0) * CFrame.Angles(pitch or 0, 0, roll or 0)
end

function Director.panel(s: any, name: string, spot: Vector3?, size: number, clear: number, color: string?, spin: number?)
	local panel = panels[name]
	if not panel then
		if not spot then
			return
		end
		panel = Cosmos.panel(name, Enum.NormalId.Front)
		panels[name] = panel
	end
	if not spot then
		Cosmos.show(panel, nil, 1, 1)
		return
	end
	local at = s.At * spot
	local eye = (Workspace.CurrentCamera :: Camera).CFrame.Position
	Cosmos.show(panel, CFrame.lookAt(at, eye) * CFrame.Angles(0, 0, spin or 0), size, clear, if color then Util.hex(color) else nil)
end

function Director.rider(s: any, root: CFrame, pose: Pose.Pose, hold: boolean)
	local character = s.Character
	if character and character.Parent then
		Avatar.set(character, root, pose, hold)
	end
end

function Director.stand(s: any, x: number, y: number, z: number, yaw: number, lean: number, pose: Pose.Pose, hold: boolean?)
	Director.rider(s, s.At * CFrame.new(x, y + STAND, z) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(lean, 0, 0), pose, hold == true)
end

function Director.hang(s: any, along: Vector3, t: number, shift: Vector3?): Vector3
	local hand = s.Giant:tip() + (if shift then s.At:VectorToWorldSpace(shift) else Vector3.zero)
	local flow = s.At:VectorToWorldSpace(along).Unit
	local face = if math.abs(flow.Y) > 0.96 then CFrame.lookAlong(hand, flow, Vector3.zAxis) else CFrame.lookAlong(hand, flow)
	Director.rider(s, face * CFrame.Angles(-math.pi / 2 + 0.2 + math.sin(t * 5) * 0.14, 0, 0) * CFrame.Angles(0, math.sin(t * 8) * 0.35, 0) * CFrame.new(-GRIP), Pose.hang(t, 1), true)
	return hand
end

function Director.wake(s: any, spots: { Vector3 }?, colors: { string }?)
	for index, item in trails do
		local spot = spots and spots[index]
		if spot then
			item.Trail.Color = ColorSequence.new(Util.hex((colors :: { string })[(index - 1) % #(colors :: { string }) + 1]))
			item.Part.CFrame = CFrame.new(spot)
			if not item.Trail.Enabled then
				item.Trail:Clear()
				item.Trail.Enabled = true
			end
		else
			item.Trail.Enabled = false
		end
	end
end

function Director.bolt(s: any, from: Vector3, to: Vector3, seed: number, thick: number?)
	local rng = Random.new(seed)
	local last = s.At * from
	local goal = s.At * to
	for index, part in bolts do
		local k = index / BOLT
		local spot = last:Lerp(goal, 1 / (BOLT - index + 1))
		if k < 1 then
			spot += Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.3, 0.3), rng:NextNumber(-0.3, 0.3)) * (goal - last).Magnitude * 0.16
		end
		local long = (spot - last).Magnitude
		local wide = (thick or 5) * (1.3 - k)
		part.Size = Vector3.new(wide, wide, long + wide * 0.6)
		Mover.put(part, CFrame.lookAt((spot + last) / 2, spot))
		last = spot
	end
end

function Director.dark()
	for _, part in bolts do
		Mover.put(part, away)
	end
end

function Director.quake(s: any, x: number, z: number, size: number, count: number, color: string, sound: string?, loud: number?)
	local at = s.At * Vector3.new(x, 0.6, z)
	Flair.wave(s.At * CFrame.new(x, 0.9, z), "ffffff", size, 0.6)
	Fx.burst("Smoke", at, count, color)
	Fx.shake(0.75)
	if sound then
		Audio.play(sound, 0.94 + math.random() * 0.12, loud)
	end
end

function Director.chunks(s: any, spot: Vector3, count: number, size: number, up: number, out: number, wide: number, colors: { string }?, push: Vector3?)
	Spray.burst({ At = s.At * spot, Count = count, Size = size, Up = up, Out = out, Wide = wide, Colors = colors or s.Colors, Floor = s.At.Y, Life = 2.6, Push = push and s.At:VectorToWorldSpace(push) or nil })
end

function Director.near(s: any, at: Vector3): Vector3
	return s.At:PointToObjectSpace(at)
end

function Director.head(s: any): Vector3
	return s.At:PointToObjectSpace(s.Giant.At.Head.Position)
end

function Director.pose(s: any, x: number, y: number, z: number, yaw: number, shape: any, pitch: number?, roll: number?)
	s.Giant:pose(Director.place(s, x, y, z, yaw, pitch, roll), shape)
end

function Director.act(s: any, x: number, y: number, z: number, yaw: number, shape: any, dt: number, floor: number?, pitch: number?, roll: number?)
	s.Giant:act(Director.place(s, x, y, z, yaw, pitch, roll), shape, dt, if floor then s.At.Y + floor else nil)
end

function Director.glide(s: any, spot: Vector3, face: Vector3, shape: any, dt: number, high: number, roll: number?, quick: number?)
	local unit = face.Unit
	local frame = CFrame.lookAlong(Vector3.zero, s.At:VectorToWorldSpace(unit), if math.abs(unit.Y) > 0.97 then Vector3.zAxis else Vector3.yAxis)
	s.Frame = if s.Frame then s.Frame:Lerp(frame, 1 - math.exp(-(quick or 9) * dt)) else frame
	s.Giant:act(CFrame.new(s.At * spot) * s.Frame * CFrame.new(0, high, 0) * CFrame.Angles(0, 0, roll or 0) * CFrame.new(0, -high, 0), shape, dt)
end

function Director.step(s: any, phase: number, gap: number, color: string, sound: string?, loud: number?, shake: number?)
	local beat = math.floor(phase / gap)
	if s.Beat == beat then
		return
	end
	local first = s.Beat == nil
	s.Beat = beat
	if first then
		return
	end
	local side = if beat % 2 == 0 then "R" else "L"
	local key = if s.Giant.At["FootB" .. side] then "FootB" .. side elseif s.Giant.At["ShinF" .. side] then "ShinF" .. side elseif s.Giant.At["ShinB" .. side] then "ShinB" .. side else "LegB" .. side
	local at = Director.near(s, s.Giant.At[key].Position)
	Fx.burst("Smoke", s.At * Vector3.new(at.X, 2, at.Z), 5, color)
	Fx.shake(shake or 0.3)
	if sound then
		Audio.play(sound, 0.94 + math.random() * 0.12, loud)
	end
end

function Director.title(s: any)
	local info = Rarity.List[Animals.ByName[s.Name].Rarity]
	Reveal.title(string.upper(info.Name), Util.hex(info.Top), Animals.title(s.Name, s.Variant), WHITE)
end

function Director.prop(name: string, at: CFrame, size: number)
	for _, key in Models.Parts[name] do
		local part = Models.take(key, folder, size)
		part.CastShadow = false
		Mover.put(part, at * Models.offset(key, size))
		table.insert(used, { Name = key, Part = part })
	end
end

function Director.solid(s: any, size: Vector3, color: string, material: Enum.Material?, clear: number?): Part
	local part = Director.part(Enum.PartType.Block, material or Enum.Material.SmoothPlastic, color)
	part.Size = size
	part.Transparency = clear or 0
	table.insert(s.Extra, part)
	return part
end

function Director.ball(s: any, size: number, color: string, material: Enum.Material?, clear: number?): Part
	local part = Director.part(Enum.PartType.Ball, material or Enum.Material.SmoothPlastic, color)
	part.Size = Vector3.one * size
	part.Transparency = clear or 0
	table.insert(s.Extra, part)
	return part
end

function Director.extra(s: any, name: string, x: number, y: number, z: number, size: number, yaw: number?): { { Part: BasePart, Gap: CFrame } }
	local rows = {}
	local at = s.At * CFrame.new(x, y, z) * CFrame.Angles(0, yaw or 0, 0)
	for _, key in Models.Parts[name] do
		local part = Models.take(key, folder, size)
		part.CastShadow = false
		local gap = Models.offset(key, size)
		Mover.put(part, at * gap)
		table.insert(rows, { Part = part, Gap = gap })
		table.insert(used, { Name = key, Part = part })
	end
	return rows
end

function Director.move(rows: { { Part: BasePart, Gap: CFrame } }, at: CFrame)
	for _, row in rows do
		Mover.put(row.Part, at * row.Gap)
	end
end

function Director.giant(s: any, name: string, size: number, stem: string?): any
	local giant = Colossus.new(name, s.Variant, folder, size, stem)
	table.insert(s.Cast, giant)
	return giant
end

function Director.look(s: any, from: Vector3, to: Vector3): CFrame
	return s.At * CFrame.lookAt(from, to)
end

function Director.pieces(s: any, name: string, key: string, size: number, count: number): { MeshPart }
	local list = {}
	for index = 1, count do
		list[index] = Colossus.piece(name, key, s.Variant, size, folder)
		table.insert(s.Extra, list[index])
	end
	return list
end

local function dress(film: Film, at: CFrame)
	for _, row in film.Props or {} :: { Prop } do
		Director.prop(row.Name, at * CFrame.new(row.X, row.Y or 0, row.Z) * CFrame.Angles(0, row.Yaw or 0, 0), row.Size)
	end
	for _, row in film.Scatter or {} :: { Scatter } do
		local rng = Random.new(row.Seed)
		for index = 1, row.Count do
			local angle = (index + rng:NextNumber(-0.35, 0.35)) / row.Count * math.pi * 2
			local far = rng:NextNumber(row.Near, row.Far)
			local x, z = math.cos(angle) * far, math.sin(angle) * far
			if not (row.Lane and math.abs(x) < row.Lane and z < 60) then
				local name = row.Names[rng:NextInteger(1, #row.Names)]
				Director.prop(name, at * CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), rng:NextNumber(row.Size[1], row.Size[2]))
			end
		end
	end
end

function Director.strike()
	Director.dark()
	Director.wake(nil)
	Spray.clear()
	Flair.hide()
	Reveal.lines(0)
	for _, panel in panels do
		Cosmos.show(panel, nil, 1, 1)
	end
	for _, row in used do
		Models.give(row.Name, row.Part)
	end
	table.clear(used)
	weather(nil)
end

local function pace(film: Film, from: number): { number }
	local key = film.Name .. from
	local list = paces[key]
	if not list then
		list = { from }
		local t = from
		while t < film.Long do
			local rate = 1
			for _, row in film.Slow or {} :: { { number } } do
				rate += (row[3] - rate) * Director.span(t, row[1] - EDGE, row[1]) * (1 - Director.span(t, row[2], row[2] + EDGE))
			end
			t = math.min(t + TICK * rate, film.Long)
			table.insert(list, t)
		end
		paces[key] = list
	end
	return list
end

local function setting(film: Film, mode: Mode): (number, number, number, { number })
	local row = MODES[mode]
	local list = pace(film, if mode == "Quick" or mode == "Short" then film.From else 0)
	return row[1], (#list - 1) * TICK, row[2], list
end

function Director.length(film: Film, mode: Mode): number
	local lead, body, back = setting(film, mode)
	return lead + body + back
end

function Director.start(set: Setup): any
	build()
	local film = set.Film
	local skin = Animals.Variants[set.Variant]
	local colors = table.clone(film.Colors)
	if set.Variant > 1 then
		colors[1], colors[#colors] = skin.Color, skin.Color
	end
	local drama = Lighting:FindFirstChild("Drama") :: ColorCorrectionEffect?
	if drama then
		drama.Enabled = true
	end
	local lead, body, back, list = setting(film, set.Mode)
	local first = list[1]
	local at = set.Low * CFrame.new(0, if Themes[film.Theme].Void then Director.Void else Director.High, 0)
	return {
		Name = film.Name, Film = film, Variant = set.Variant, Low = set.Low, At = at, Character = set.Character, From = set.From, Fov = set.Fov, Mode = set.Mode,
		Lead = lead, Body = body, Back = back, First = first, Pace = list, Hit = -9, Length = lead + body + back, Now = first - 0.001, Last = first - 0.001,
		Giant = Colossus.new(film.Name, set.Variant, folder, film.Size), Tone = if set.Variant > 1 then skin.Color else film.Tone, Colors = colors, Clock = 0, Glint = 0, Phase = "", Extra = {} :: { Instance }, Cast = {} :: { any },
		Root = at, Held = Pose.brace(0), Vanish = none, Return = none, Coast = none,
	}
end

local function raise(s: any)
	s.Vanish()
	local film = s.Film
	Cosmos.open(film.Theme)
	Cosmos.dusk(1)
	Cosmos.floor(if Themes[film.Theme].Void then nil else s.At)
	dress(film, s.At)
	weather(Themes[film.Theme].Weather)
	local setup: (any) -> () = film.Setup or none
	setup(s)
	Reveal.clear()
	if s.Lead > 0 then
		Camera.shift(s.At.Position - s.Base)
	else
		Camera.cut()
	end
end

local function lead(s: any, t: number, dt: number)
	local film = s.Film
	local k = t / s.Lead
	local root = s.Coast(k, dt)
	if s.Phase == "" then
		s.Phase = "Lead"
		Cosmos.open(film.Theme)
		Audio.play(film.Grab)
		Audio.play("Sweep", 0.8, 0.7)
		Fx.burst("Swirl", root, 3, s.Tone)
	end
	local eye, aim, fov, roll = film.Cam(s.First)
	local later, further = film.Cam(s.First + 0.05)
	if eye.Magnitude > REACH then
		s.Crane = true
		eye, aim, roll = CRANE, Vector3.new(0, 5, -16), 0
		later, further = eye + Vector3.new(0, 1.2, 0.4), aim
	end
	local base = root - Vector3.new(0, STAND, 0)
	s.Base = base
	Director.rider(s, s.Root + (root - s.Root.Position), s.Held, true)
	local from = s.From
	if not s.Path then
		local start, goal = from.Position, base + eye + OVER
		s.Path = Track.new({ { 0, start - base }, { 1, goal - base, (later - eye) / 0.05 * s.Lead } })
		s.Sight = Track.new({ { 0, start + from.LookVector * 30 - base }, { 1, aim, (further - aim) / 0.05 * s.Lead } })
	end
	Cosmos.dusk(CALM * 0.98 * Director.ease(k))
	Director.tint(WHITE:Lerp(Util.hex(s.Tone), 0.35 * Director.ease(k)), -0.25 * Director.hump(k), 0.12 * k, 0)
	Camera.step({ Eye = base + Track.at(s.Path, k), Aim = base + Track.at(s.Sight, k), Fov = s.Fov + (fov - s.Fov) * Director.ease(k), Rate = 24, Roll = roll * k }, dt, Vector3.zero)
	local extra: ((any, number, number) -> ())? = film.Lead
	if extra then
		extra(s, k, dt)
	elseif Director.every(s, 0.05, dt) then
		Fx.burst("Twinkle", root + Vector3.new(math.random(-9, 9), math.random(-1, 8), math.random(-9, 9)), 2, s.Colors[math.random(#s.Colors)])
	end
	Director.wash(film.Mist, (t - (s.Lead - VEIL)) / (VEIL * 0.8))
end

local function back(s: any, u: number, dt: number)
	local film = s.Film
	if s.Phase ~= "Back" then
		s.Phase = "Back"
		Camera.cut()
		s.Giant:hide()
		s.Giant:rim(nil)
		for _, giant in s.Cast do
			giant:hide()
		end
		for _, item in s.Extra do
			if item:IsA("BasePart") then
				Mover.put(item, away)
			end
		end
		Director.strike()
		Cosmos.floor(nil)
		s.Return()
		Reveal.clear()
		Audio.play("Sweep", 1.2, 0.8)
	end
	local k = u / s.Back
	local root = s.Root.Position
	Cosmos.dusk(CALM * 0.98 * (1 - Director.ease(k * 1.15)))
	Director.wash(film.Mist, 1.15 - u / 0.42)
	Director.tint(nil, 0.1 * (1 - k), 0.1 * (1 - k), 0)
	Director.rider(s, s.Root, s.Held, true)
	if not s.Popped and u > 0.14 then
		s.Popped = true
		Fx.burst("Star", root + Vector3.new(0, 4, -8), 22, "ffe27a")
		Fx.burst("Twinkle", root + Vector3.new(0, 4, -8), 10, s.Tone)
	end
	local home = s.From
	local far = (1 - math.clamp(k * 1.06, 0, 1)) ^ 3
	Camera.step({ Eye = home.Position + Vector3.new(far * 7, far * 9, far * 16), Aim = home.Position + home.LookVector * 30, Fov = s.Fov + far * 12, Rate = 40, Roll = far * 0.12 }, dt, Vector3.zero)
end

local function play(s: any, u: number, dt: number)
	local film = s.Film
	local step = math.clamp(u / TICK, 0, #s.Pace - 1.001)
	local index = math.floor(step)
	local t = s.Pace[index + 1] + (s.Pace[index + 2] - s.Pace[index + 1]) * (step - index)
	if s.Phase ~= "Film" then
		s.Phase = "Film"
		raise(s)
		if s.Crane then
			Camera.cut()
		end
	end
	s.Last, s.Now = s.Now, t
	film.Play(s, t, math.clamp(t - s.Last, 0, dt))
	for _, cue in film.Cues or {} :: { { any } } do
		if Director.at(s, cue[1]) then
			Audio.play(cue[2], cue[3], cue[4])
			if cue[5] then
				Fx.shake(cue[5])
			end
		end
	end
	local since = s.Clock - s.Hit
	if since < HIT then
		Director.tint(WHITE, -1, 1.4, if since < HIT / 2 then 0.22 else -0.12)
	end
	for _, cut in film.Cuts or {} :: { number } do
		if Director.at(s, cut) then
			Camera.cut()
		end
	end
	if Director.at(s, math.max(film.Title, s.First + 0.35)) then
		Director.title(s)
	end
	local eye, aim, fov, roll = film.Cam(t, s)
	Fx.Shake = math.min(Fx.Shake, CALM)
	Camera.step({ Eye = s.At * eye, Aim = s.At * aim, Fov = fov, Rate = 40, Roll = roll }, dt, Vector3.zero)
	local at = (Workspace.CurrentCamera :: Camera).CFrame
	Mover.put(cloud, CFrame.new(at.Position + at.LookVector * Vector3.new(52, 0, 52) + Vector3.new(0, 14, 0)))
	Director.wash(film.Mist, math.max(1.12 - u / LIFT, (t - (film.Long - VEIL)) / (VEIL * 0.85)))
end

function Director.run(s: any, t: number, dt: number)
	s.Clock += dt
	if t < s.Lead then
		lead(s, t, dt)
	elseif t < s.Lead + s.Body then
		play(s, t - s.Lead, dt)
	else
		if s.Back > 0 then
			back(s, t - s.Lead - s.Body, dt)
		end
	end
end

function Director.stop(s: any)
	s.Giant:free()
	for _, giant in s.Cast do
		giant:free()
	end
	for _, item in s.Extra do
		item:Destroy()
	end
	Director.strike()
	Director.tint(nil, 0, 0, 0)
	local drama = Lighting:FindFirstChild("Drama") :: ColorCorrectionEffect?
	if drama then
		drama.Enabled = false
	end
	Cosmos.close()
end

return Director
