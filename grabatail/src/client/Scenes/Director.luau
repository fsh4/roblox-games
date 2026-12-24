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
local Reveal = require(client.UI.Reveal)

export type Shot = (any, number, number, number) -> ()
export type Prop = { Name: string, X: number, Z: number, Size: number, Yaw: number?, Y: number? }
export type Scatter = { Names: { string }, Count: number, Near: number, Far: number, Size: { number }, Seed: number, Lane: number? }
export type Film = {
	Name: string, Theme: string, Size: number, Tone: string, Mist: string, Colors: { string },
	Shots: { [string]: Shot }, Road: { { any } }, Long: { { any } }, Short: { { any } }, Quick: { { any } },
	Props: { Prop }?, Scatter: { Scatter }?, Deck: { string }?, Grab: string?, Setup: ((any) -> ())?,
}
export type Setup = { Film: Film, Variant: number, Low: CFrame, Character: Model?, From: CFrame, Fov: number, Shots: { { any } } }

local Director = { High = 420 }
local GRIP = Pose.grip(Pose.hang(0, 0))
local STAND = -Pose.sole(Pose.brace(0))
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local away = CFrame.new(0, -4000, 0)
local BOLT = 9

local folder = Instance.new("Folder")
folder.Name = "Film"
folder.Parent = Workspace

local panels: { [string]: Cosmos.Panel } = {}
local trails: { { Part: Part, Trail: Trail } } = {}
local bolts: { Part } = {}
local deck: Part, brim: Part = nil :: any, nil :: any
local cloud: Part, drops: ParticleEmitter = nil :: any, nil :: any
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
	if deck then
		return
	end
	deck = Director.part(Enum.PartType.Cylinder, Enum.Material.SmoothPlastic, "ffffff")
	brim = Director.part(Enum.PartType.Cylinder, Enum.Material.Neon, "ffffff")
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

function Director.cue(s: any, name: string, ready: boolean?): boolean
	if ready == false or s.Told[name] then
		return false
	end
	s.Told[name] = true
	return true
end

function Director.every(s: any, gap: number, dt: number): boolean
	s.Glint -= dt
	if s.Glint <= 0 then
		s.Glint = gap
		return true
	end
	return false
end

function Director.look(s: any, eye: Vector3, aim: Vector3, fov: number, dt: number, roll: number?, rate: number?)
	Camera.step({ Eye = s.At * eye, Aim = s.At * aim, Fov = fov, Rate = rate or 30, Roll = roll }, dt, Vector3.zero)
end

function Director.tint(color: Color3?, sat: number, contrast: number, bright: number)
	local item = Lighting:FindFirstChild("Drama") :: ColorCorrectionEffect?
	if item then
		item.TintColor, item.Saturation, item.Contrast, item.Brightness = color or WHITE, sat, contrast, bright
	end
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

function Director.hang(s: any, along: Vector3, t: number): Vector3
	local hand = s.Giant:tip()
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

function Director.steps(s: any, u: number, gap: number, color: string, sound: string?, loud: number?, count: number?)
	local beat = math.floor(u / gap)
	if s.Beat ~= beat then
		s.Beat = beat
		for index, side in { "R", "L" } do
			local key = if s.Giant.At["ShinF" .. side] then "ShinF" .. side else "FootB" .. side
			if index == beat % 2 + 1 then
				local at = Director.near(s, s.Giant.At[key].Position)
				local spot = s.At * Vector3.new(at.X, 2, at.Z)
				Fx.burst("Smoke", spot, count or 9, color)
				Fx.shake(0.4)
			end
		end
		if sound then
			Audio.play(sound, 0.94 + math.random() * 0.12, loud)
		end
	end
end

export type Hero = { Gait: (number, number?) -> any, Rate: number, Speed: number, High: number, Dust: string?, Trail: { string }, Spark: string, Bob: number?, Pull: number?, Back: number?, Pitch: number?, Song: string? }

function Director.hero(s: any, u: number, k: number, dt: number, set: Hero)
	if Director.cue(s, "hero") then
		Director.title(s)
		Audio.play(set.Song or "Glory")
		Fx.shake(0.4)
	end
	local size = s.Giant.High
	local shape = set.Gait(s.Clock * set.Rate, 1)
	Director.pose(s, 60 - k * 20, set.High + math.sin(s.Clock * set.Rate) * (set.Bob or 0), 150 - u * set.Speed, 0.42, shape, set.Pitch or 0, 0)
	local flow = Vector3.new(-0.4, 0.3, -0.9)
	local hand = Director.hang(s, flow, s.Clock)
	local here = Director.near(s, hand)
	local pull = Director.ease(k) ^ 1.2 * (set.Pull or 1)
	local head = Director.head(s)
	Director.look(s, here + Vector3.new(-5 - pull * size * 0.66, 3 + pull * size * 0.08, 15 + pull * size * 0.6) + Vector3.new(-0.7, 0.5, 0.7) * (set.Back or 0), here:Lerp(head, 0.06 + pull * 0.46), 70, dt, 0.08 - k * 0.06)
	local side = s.At:VectorToWorldSpace(Vector3.new(1.6, 0, 0))
	local lines = {}
	for index = 1, #set.Trail do
		lines[index] = hand + side * (index - (#set.Trail + 1) / 2) - Vector3.new(0, 0.6, 0)
	end
	Director.wake(s, lines, set.Trail)
	if set.Dust then
		Director.steps(s, u, math.pi / set.Rate, set.Dust, "Stomp", 0.6)
	end
	if Director.every(s, 0.08, dt) then
		Fx.burst(set.Spark, hand, 3, s.Colors[math.floor(u * 20) % #s.Colors + 1])
	end
end

function Director.calm()
	Director.wake(nil)
	Reveal.clear()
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

function Director.lift(at: CFrame?)
	local turn = CFrame.Angles(0, 0, math.pi / 2)
	Mover.put(deck, if at then at * CFrame.new(0, -0.7, 0) * turn else away)
	Mover.put(brim, if at then at * CFrame.new(0, -0.9, 0) * turn else away)
end

local common: { [string]: Shot } = {}

function common.Grab(s: any, u: number, k: number, dt: number)
	local root = s.Root.Position
	local side = if s.From.Position.X >= root.X then 1 else -1
	local flash = u < 0.05
	Director.tint(if flash then WHITE else WHITE:Lerp(Util.hex(s.Tone), k * 0.55), if u < 0.2 then -1 else -0.6, if flash then 1.6 elseif u < 0.2 then 0.75 else 0.3, if flash then 0.35 else -0.03)
	Camera.step({ Eye = root + Vector3.new(side * (11 - k * 6), 2.2 - k * 1.4, 5 - k * 4), Aim = root + Vector3.new(0, 1.2, -5 + k * 2), Fov = 64 - k * 18, Rate = 16, Roll = side * (0.05 + 0.1 * k) }, dt, Vector3.zero)
	Director.rider(s, s.Root, s.Held, true)
	if Director.cue(s, "grab") then
		Audio.play("Whip")
		Fx.shake(0.55)
		Fx.burst("Flare", root + Vector3.new(0, 1.5, -3), 1, s.Tone)
	end
	if Director.cue(s, "pulse", u > s.Long * 0.45) then
		Audio.play(s.Film.Grab or "Heart")
		Fx.shake(0.35)
		Fx.burst("Swirl", root, 3, s.Tone)
		Fx.burst("Twinkle", root, 12, s.Tone)
	end
	Director.wash(s.Film.Mist, (k - 0.8) / 0.2)
end

function common.Back(s: any, u: number, k: number, dt: number)
	if Director.cue(s, "back") then
		Camera.cut()
		s.Giant:hide()
		s.Giant:rim(nil)
		Director.strike()
		Cosmos.close()
		s.Return()
		Audio.play("Sweep", 1.15)
		Fx.shake(0.4)
	end
	local root = s.Root.Position
	Director.wash(s.Film.Mist, 1 - u / 0.34)
	Director.tint(nil, 0.1 * (1 - k), 0.12 * (1 - k), 0)
	Director.rider(s, s.Root, s.Held, true)
	if Director.cue(s, "pop", u > 0.12) then
		Fx.burst("Star", root + Vector3.new(0, 4, -8), 26, "ffe27a")
		Fx.burst("Twinkle", root + Vector3.new(0, 4, -8), 10, s.Tone)
		Fx.burst("Shock", root + Vector3.new(0, 4, -10), 1, s.Tone)
	end
	local view = s.From
	local far = 1 - Director.ease(u / (s.Long * 0.85))
	Camera.step({ Eye = view.Position + Vector3.new(0, far * 3, far * 5), Aim = view.Position + view.LookVector * 30, Fov = s.Fov + far * 10, Rate = 30 }, dt, Vector3.zero)
end

function Director.strike()
	Director.lift(nil)
	Director.dark()
	Director.wake(nil)
	Spray.clear()
	Flair.hide()
	for _, panel in panels do
		Cosmos.show(panel, nil, 1, 1)
	end
	for _, row in used do
		Models.give(row.Name, row.Part)
	end
	table.clear(used)
	weather(nil)
end

function Director.start(set: Setup): any
	build()
	local film = set.Film
	local skin = Animals.Variants[set.Variant]
	local colors = table.clone(film.Colors)
	if set.Variant > 1 then
		colors[1], colors[#colors] = skin.Color, skin.Color
	end
	local tone = if set.Variant > 1 then skin.Color else film.Tone
	local list, t = {}, 0
	for _, row in set.Shots do
		table.insert(list, { Name = row[1], From = t, Long = row[2] })
		t += row[2]
	end
	local drama = Lighting:FindFirstChild("Drama") :: ColorCorrectionEffect?
	if drama then
		drama.Enabled = true
	end
	local at = set.Low * CFrame.new(0, Director.High, 0)
	local s = {
		Name = film.Name, Film = film, Variant = set.Variant, Low = set.Low, At = at, Character = set.Character, From = set.From, Fov = set.Fov, Shots = list, Length = t, Index = 0, Long = 1,
		Giant = Colossus.new(film.Name, set.Variant, folder, film.Size), Tone = tone, Colors = colors, Told = {}, Clock = 0, Glint = 0, Open = false, Extra = {} :: { Instance },
		Root = at, Held = Pose.brace(0), Vanish = none, Return = none, First = 0,
	}
	return s
end

local function raise(s: any)
	s.Open = true
	s.Vanish()
	Camera.cut()
	local film = s.Film
	Cosmos.open(film.Theme)
	Cosmos.dusk(1)
	Cosmos.floor(s.At)
	dress(film, s.At)
	weather(Themes[film.Theme].Weather)
	if film.Deck then
		deck.Color, brim.Color = Util.hex(film.Deck[1]), Util.hex(film.Deck[2])
		deck.Size, brim.Size = Vector3.new(1.4, 22, 22), Vector3.new(1.2, 23.4, 23.4)
	end
	local setup: (any) -> () = film.Setup or none
	setup(s)
end

function Director.step(s: any, t: number, dt: number)
	s.Clock += dt
	for index, shot in s.Shots do
		if t < shot.From + shot.Long or index == #s.Shots then
			local u = t - shot.From
			local name = shot.Name
			if s.Index ~= index then
				s.Index, s.Long, s.Glint = index, shot.Long, 0
				if name ~= "Grab" and name ~= "Back" then
					if not s.Open then
						s.First = index
						raise(s)
					end
					Camera.cut()
					Reveal.clear()
				end
			end
			if s.Open and name ~= "Back" then
				local view = (Workspace.CurrentCamera :: Camera).CFrame
				Mover.put(cloud, CFrame.new(view.Position + view.LookVector * Vector3.new(52, 0, 52) + Vector3.new(0, 14, 0)))
			end
			if s.Open and name ~= "Back" then
				Director.wash(s.Film.Mist, if s.First == index then 1 - u / 0.28 else 0)
			end
			local play: any = s.Film.Shots[name] or common[name]
			play(s, u, math.clamp(u / shot.Long, 0, 1), dt)
			return
		end
	end
end

function Director.stop(s: any)
	s.Giant:free()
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

Director.Black = BLACK
Director.White = WHITE

return Director
