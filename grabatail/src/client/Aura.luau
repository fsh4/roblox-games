--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Assets = require(script.Parent.Assets)
local Audio = require(script.Parent.Sound)
local Flair = require(script.Parent.Flair)
local Fx = require(script.Parent.Fx)
local Input = require(script.Parent.Input)
local Low = require(script.Parent.Low)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Spray = require(script.Parent.Spray)

type Air = { Image: string, Rate: number, Life: { number }, Speed: { number }, Size: { number }, Clear: { number }, Colors: { string }, Fall: number?, Glow: number?, Spin: number?, Drag: number?, Low: boolean?, Soft: boolean?, Suck: boolean? }
type Star = { From: string?, Model: string, Size: number, Lean: number?, Tail: string? }
type Look = { Air: { Air }, Stars: { Star }, Rate: number, Wide: number, Tilt: number, Wave: number, Tumble: number, Disc: { Image: string, Color: string, Clear: number, Size: number, Spin: number }?, Ribbons: { string }?, Arcs: number? }
type Arc = { Bars: { Part }, Due: number, Till: number }
type Orb = { Part: MeshPart, Lean: CFrame, Size: Vector3, Tail: Trail? }
export type Aura = { Variant: number, Box: Part, Air: { ParticleEmitter }, Low: Part, Orbs: { Orb }, Disc: Part?, Rails: { Trail }, Sides: { Attachment }, Arcs: { Arc }, Seen: number, Level: number, Clock: number, At: Vector3, Wide: number, High: number, Long: number, Scale: number, Free: boolean, Fast: boolean, Road: boolean, Near: boolean, Plain: boolean }

local Aura = { Secret = 12 }
local AWAY = CFrame.new(0, -4000, 0)
local RAINBOW = { "ff5a5a", "ffa63d", "ffe14a", "62e06a", "4ab8ff", "b07bff" }
local TWINKLE = "rbxassetid://17062452122"
local STALE = 0.5
local SMOKE = { Puff = true, Nebula = true, Ball = true }
local JOINTS = 4
local QUIET, SMALL, CLOSE, BACK = 0.3, 0.55, 15, 0.3

local looks: { [number]: Look } = {
	[2] = {
		Rate = 1.5, Wide = 0.62, Tilt = 0.16, Wave = 0.6, Tumble = 3.4,
		Air = {
			{ Image = TWINKLE, Rate = 8.5, Life = { 0.35, 0.8 }, Speed = { 0, 0.4 }, Size = { 0.1, 2, 0.1 }, Clear = { 0.1, 0.1 }, Colors = { "fff6c4", "ffd84a" }, Glow = 1, Spin = 60 },
			{ Image = "Bit", Rate = 8.5, Life = { 0.8, 1.4 }, Speed = { 1, 3 }, Size = { 0.34, 0.34, 0.1 }, Clear = { 0, 0.1 }, Colors = { "ffe27a", "ffb91f" }, Fall = -7, Glow = 0.3, Spin = 300 },
		},
		Stars = { { Model = "Coin", Size = 0.62 }, { Model = "Coin", Size = 0.46 }, { Model = "Coin", Size = 0.62 } },
		Disc = { Image = "Rays", Color = "ffd23c", Clear = 0.1, Size = 1.45, Spin = 0.5 },
	},
	[3] = {
		Rate = 0.8, Wide = 0.7, Tilt = 0.1, Wave = 0.9, Tumble = 1.2,
		Air = {
			{ Image = TWINKLE, Rate = 13.6, Life = { 0.3, 0.7 }, Speed = { 0, 0.4 }, Size = { 0.1, 2.3, 0.1 }, Clear = { 0, 0 }, Colors = { "ffffff", "8fe6ff" }, Glow = 1, Spin = 40 },
			{ Image = "Puff", Rate = 5.1, Life = { 1, 1.7 }, Speed = { 0.4, 1.2 }, Size = { 0.8, 1.8, 2.6 }, Clear = { 0.62, 1 }, Colors = { "dff6ff", "c9efff" }, Fall = -0.6, Spin = 20, Low = true },
		},
		Stars = { { Model = "Gem", Size = 0.62, Lean = 0.2 }, { Model = "Gem", Size = 0.44, Lean = -0.3 }, { Model = "Gem", Size = 0.54, Lean = 0.3 } },
		Disc = { Image = "Hoop", Color = "9deaff", Clear = 0.1, Size = 1.2, Spin = 0 },
	},
	[4] = {
		Rate = 0.9, Wide = 0.6, Tilt = 0.14, Wave = 0.8, Tumble = 1.6,
		Air = {
			{ Image = "Star", Rate = 15.3, Life = { 0.5, 1 }, Speed = { 0.6, 2 }, Size = { 0.3, 1.1, 0.1 }, Clear = { 0, 0 }, Colors = RAINBOW, Fall = 2, Glow = 0.4, Spin = 160 },
		},
		Stars = { { Model = "StarR", Size = 0.52 }, { Model = "StarY", Size = 0.52 }, { Model = "StarB", Size = 0.52 } },
		Disc = { Image = "Hoop", Color = "ffffff", Clear = 0.25, Size = 1.15, Spin = 0 },
		Ribbons = RAINBOW,
	},
	[5] = {
		Rate = 1.1, Wide = 0.64, Tilt = 0.12, Wave = 1.1, Tumble = 2,
		Air = {
			{ Image = "Bit", Rate = 18.7, Life = { 0.9, 1.5 }, Speed = { 1, 3 }, Size = { 0.42, 0.42, 0.3 }, Clear = { 0, 0 }, Colors = { "ff6fb5", "ffffff", "7be3ff", "ffe14a", "8df08a", "c89bff" }, Fall = -6, Spin = 420 },
			{ Image = "Heart", Rate = 3.7, Life = { 1, 1.6 }, Speed = { 1, 2 }, Size = { 0.3, 1.2, 0.5 }, Clear = { 0, 0.2 }, Colors = { "ffffff", "ffd0e8" }, Fall = 2.4, Spin = 20 },
		},
		Stars = { { Model = "Candy", Size = 0.62, Lean = 0.4 }, { Model = "Lolly", Size = 0.72, Lean = 0.3 }, { Model = "Candy", Size = 0.5, Lean = -0.4 } },
		Disc = { Image = "Hoop", Color = "ff9fd0", Clear = 0.3, Size = 1.15, Spin = 0 },
	},
	[6] = {
		Rate = 0.7, Wide = 0.66, Tilt = 0.22, Wave = 0.7, Tumble = 1.6,
		Air = {
			{ Image = "Glow", Rate = 34, Life = { 0.6, 1.3 }, Speed = { 1.5, 4 }, Size = { 1.2, 0.9, 0.05 }, Clear = { 0, 0.1 }, Colors = { "ffe27a", "ff7a1f", "ff3a14" }, Fall = 7, Glow = 1 },
			{ Image = "Puff", Rate = 4.4, Life = { 1, 1.8 }, Speed = { 1, 2 }, Size = { 0.7, 1.8, 3 }, Clear = { 0.5, 1 }, Colors = { "6b4038", "3a2a2c" }, Fall = 4, Spin = 40 },
		},
		Stars = { { Model = "Rock", Size = 0.58, Lean = 0.3 }, { Model = "Rock", Size = 0.4, Lean = -0.5 }, { Model = "Rock", Size = 0.5, Lean = 0.8 } },
		Disc = { Image = "rbxassetid://12402863039", Color = "ff6a1f", Clear = 0, Size = 1.35, Spin = 0.8 },
		Ribbons = { "ff3a14", "ff8a1f", "ffd23c", "ffd23c", "ff8a1f", "ff3a14" },
	},
	[7] = {
		Rate = 0.95, Wide = 0.78, Tilt = 0.34, Wave = 0.5, Tumble = 0.7,
		Air = {
			{ Image = TWINKLE, Rate = 15.3, Life = { 0.4, 1 }, Speed = { 0, 0.5 }, Size = { 0.1, 2.1, 0.1 }, Clear = { 0, 0 }, Colors = { "ffffff", "c9a8ff", "8fd4ff" }, Glow = 1, Spin = 50 },
			{ Image = "Nebula", Rate = 9, Life = { 0.9, 1.6 }, Speed = { 0.2, 0.8 }, Size = { 1.2, 2.6, 3.2 }, Clear = { 0.45, 1 }, Colors = { "a05cff", "5a6bff", "ff6fd8" }, Glow = 0.8, Spin = 30 },
		},
		Stars = { { Model = "Saturn", Size = 0.82, Lean = 0.42, Tail = "ffcf8a" }, { Model = "Earth", Size = 0.5, Lean = 0.3, Tail = "6fdcff" }, { Model = "Moon", Size = 0.36, Lean = 0, Tail = "d6c8ff" } },
		Disc = { Image = "Galaxy", Color = "ffffff", Clear = 0.12, Size = 1.4, Spin = 0.6 },
	},
	[8] = {
		Rate = 0.7, Wide = 0.66, Tilt = 0.12, Wave = 1.2, Tumble = 1.1,
		Air = {
			{ Image = "Ball", Rate = 9, Life = { 0.8, 1.5 }, Speed = { 0.4, 1.4 }, Size = { 0.3, 1.1, 1.4 }, Clear = { 0.05, 0.3 }, Colors = { "d8ff5a", "7dff2a" }, Fall = 5, Glow = 0.4, Spin = 20 },
			{ Image = "Drop", Rate = 10, Life = { 0.5, 0.8 }, Speed = { 0, 0.6 }, Size = { 0.5, 0.9, 0.7 }, Clear = { 0, 0 }, Colors = { "8dff3a", "4fd02a" }, Fall = -16, Glow = 0.3 },
			{ Image = "Puff", Rate = 3.6, Life = { 1.1, 1.8 }, Speed = { 0.4, 1.2 }, Size = { 0.8, 2, 3 }, Clear = { 0.6, 1 }, Colors = { "b8ff5a", "5fbf3a" }, Fall = 1, Spin = 26, Low = true },
		},
		Stars = { { Model = "Flask", Size = 0.66, Lean = 0.3 }, { Model = "Goo", Size = 0.42 }, { Model = "Goo", Size = 0.32 } },
		Disc = { Image = "DiscGoo", Color = "ffffff", Clear = 0, Size = 1.35, Spin = 0.08 },
	},
	[9] = {
		Rate = 1.6, Wide = 0.64, Tilt = 0.24, Wave = 0.9, Tumble = 3.2,
		Air = {
			{ Image = TWINKLE, Rate = 13, Life = { 0.15, 0.4 }, Speed = { 0, 0.6 }, Size = { 0.1, 2.2, 0.1 }, Clear = { 0, 0 }, Colors = { "fffbd0", "ffd21f" }, Glow = 1, Spin = 90 },
			{ Image = "Bit", Rate = 14, Life = { 0.3, 0.7 }, Speed = { 4, 9 }, Size = { 0.34, 0.3, 0.05 }, Clear = { 0, 0 }, Colors = { "ffffff", "ffe04a", "7fb8ff" }, Fall = -14, Glow = 1, Spin = 400, Drag = 2 },
		},
		Stars = { { Model = "Bolt", Size = 0.68, Lean = 0.15 }, { Model = "Bolt", Size = 0.5, Lean = -0.2 }, { Model = "Bolt", Size = 0.58, Lean = 0.1 } },
		Disc = { Image = "DiscZap", Color = "ffffff", Clear = 0, Size = 1.4, Spin = 2.2 },
		Arcs = 2,
	},
	[10] = {
		Rate = 1.2, Wide = 0.68, Tilt = 0.3, Wave = 0, Tumble = 0.9,
		Air = {
			{ Image = "Glow", Rate = 9, Life = { 0.8, 1.4 }, Speed = { 0.4, 1 }, Size = { 0.2, 0.9, 0.1 }, Clear = { 0, 0.1 }, Colors = { "ffffff", "eef2ff" }, Fall = 3, Glow = 0.8 },
			{ Image = "Glow", Rate = 9, Life = { 0.8, 1.4 }, Speed = { 0.4, 1 }, Size = { 0.2, 1, 0.1 }, Clear = { 0, 0.1 }, Colors = { "191b2b", "3a3f5c" }, Fall = -3 },
		},
		Stars = { { Model = "PearlW", Size = 0.52, Tail = "ffffff" }, { Model = "PearlB", Size = 0.52, Tail = "2a2d44" } },
		Disc = { Image = "DiscYin", Color = "ffffff", Clear = 0, Size = 1.15, Spin = 0.9 },
		Ribbons = { "ffffff", "ffffff", "191b2b", "191b2b", "ffffff", "ffffff" },
	},
	[11] = {
		Rate = 0.85, Wide = 0.8, Tilt = 0.3, Wave = 0.7, Tumble = 1.5,
		Air = {
			{ Image = "Glow", Rate = 22, Life = { 0.5, 0.9 }, Speed = { 5, 8 }, Size = { 0.9, 0.7, 0.05 }, Clear = { 0, 0 }, Colors = { "ff7ae8", "9a3bff", "4a14b0" }, Glow = 1, Suck = true },
			{ Image = "Nebula", Rate = 7, Life = { 1, 1.7 }, Speed = { 0.2, 0.7 }, Size = { 1.4, 2.8, 3.4 }, Clear = { 0.35, 1 }, Colors = { "1a0838", "3a1070" }, Spin = 40 },
			{ Image = TWINKLE, Rate = 6, Life = { 0.3, 0.8 }, Speed = { 0, 0.4 }, Size = { 0.1, 1.8, 0.1 }, Clear = { 0, 0 }, Colors = { "ffffff", "ff9cf0" }, Glow = 1, Spin = 60 },
		},
		Stars = { { Model = "Hole", Size = 0.86, Lean = 0.4, Tail = "b04bff" }, { Model = "Shard", Size = 0.5, Lean = 0.3, Tail = "ff5ce0" }, { Model = "Shard", Size = 0.4, Lean = -0.4, Tail = "7a22dc" } },
		Disc = { Image = "DiscVoid", Color = "ffffff", Clear = 0, Size = 1.55, Spin = -1.6 },
		Ribbons = { "160826", "7a22dc", "ff5ce0", "ff5ce0", "7a22dc", "160826" },
	},
	[12] = {
		Rate = 0.45, Wide = -0.05, Tilt = 0.12, Wave = 0.5, Tumble = 0.6,
		Air = {
			{ Image = TWINKLE, Rate = 7, Life = { 0.5, 1.1 }, Speed = { 0, 0.3 }, Size = { 0.05, 0.55, 0.05 }, Clear = { 0, 0 }, Colors = RAINBOW, Glow = 1, Spin = 40 },
			{ Image = "Star", Rate = 4, Life = { 1, 1.8 }, Speed = { 0.1, 0.4 }, Size = { 0.08, 0.28, 0.05 }, Clear = { 0, 0 }, Colors = { "ff7fe0", "ffd21f", "4fd2ff" }, Fall = 0.5, Glow = 0.4, Spin = 90 },
		},
		Stars = { { From = "A_Mystery", Model = "QueryA", Size = 0.5 }, { From = "A_Mystery", Model = "QueryB", Size = 0.5 }, { From = "A_Mystery", Model = "QueryC", Size = 0.5 } },
		Disc = { Image = "Galaxy", Color = "ffffff", Clear = 0.05, Size = 1.05, Spin = 0.4 },
	},
}

local folder = Instance.new("Folder")
folder.Name = "Auras"
folder.Parent = Workspace

local live: { Aura } = {}
local idle: { [number]: { Aura } } = {}
local sorted = 0

local function ghost(name: string, clear: number): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Transparency = clear
	part.CFrame = AWAY
	part.Parent = folder
	return part
end

local function picture(name: string): string
	return if string.sub(name, 1, 5) == "rbxas" then name else Assets.Images[name] or ""
end

local function steps(list: { string }): ColorSequence
	if #list == 1 then
		return ColorSequence.new(Util.hex(list[1]))
	end
	local keys = {}
	for index, color in list do
		keys[index] = ColorSequenceKeypoint.new((index - 1) / (#list - 1), Util.hex(color))
	end
	return ColorSequence.new(keys)
end

local function breath(spec: Air, box: Part): ParticleEmitter
	local item = Instance.new("ParticleEmitter")
	item.Enabled = false
	item.Texture = picture(spec.Image)
	item.Rate = 0
	item.Lifetime = NumberRange.new(spec.Life[1], spec.Life[2])
	item.Speed = NumberRange.new(spec.Speed[1], spec.Speed[2])
	item.SpreadAngle = Vector2.new(180, 180)
	item.Acceleration = Vector3.new(0, spec.Fall or 0, 0)
	item.Drag = spec.Drag or 1
	if spec.Suck then
		item.Shape, item.ShapeStyle, item.ShapeInOut = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleEmitterShapeInOut.Inward
		item.SpreadAngle, item.Drag = Vector2.zero, 0
	end
	item.Rotation = NumberRange.new(-180, 180)
	item.RotSpeed = NumberRange.new(-(spec.Spin or 0), spec.Spin or 0)
	item.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, spec.Clear[1]), NumberSequenceKeypoint.new(0.7, spec.Clear[1] + (spec.Clear[2] - spec.Clear[1]) * 0.5), NumberSequenceKeypoint.new(1, 1) })
	item.Color = steps(spec.Colors)
	item.LightEmission = spec.Glow or 0
	item.LightInfluence = if (spec.Glow or 0) > 0 then 0 else 0.5
	item.Parent = box
	return item
end

local function plate(name: string, image: string, color: string, clear: number): Part
	local part = ghost(name, 1)
	for _, face in { Enum.NormalId.Top, Enum.NormalId.Bottom } do
		local look = Instance.new("Decal")
		look.Face = face
		look.Texture = picture(image)
		look.Color3 = Util.hex(color)
		look.Transparency = clear
		look.Parent = part
		if name == "Disc" then
			break
		end
	end
	return part
end

local function ribbon(a: Attachment, b: Attachment, color: string, life: number, parent: Part): Trail
	local item = Instance.new("Trail")
	item.Attachment0, item.Attachment1 = a, b
	item.Color = ColorSequence.new(Util.hex(color))
	item.Lifetime = life
	item.LightEmission = 0.35
	item.LightInfluence = 0
	item.MinLength = 0.2
	item.FaceCamera = false
	item.Transparency = NumberSequence.new(0.1, 1)
	item.WidthScale = NumberSequence.new(1, 0.2)
	item.Enabled = false
	item.Parent = parent
	return item
end

local function orb(star: Star): Orb
	local part = Models.children(star.From or "A_Charms")[star.Model]:Clone()
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.CFrame = AWAY
	part.Parent = folder
	local size = part.Size
	size *= star.Size / math.max(size.X, size.Y, size.Z) * 1.9
	local tail: Trail?
	if star.Tail then
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Parent, b.Parent = part, part
		tail = ribbon(a, b, star.Tail, 0.4, part :: any)
		;(tail :: Trail).FaceCamera = true
	end
	return { Part = part, Lean = CFrame.Angles(0, 0, star.Lean or 0), Size = size, Tail = tail }
end

local function arc(): Arc
	local bars = {}
	for index = 1, JOINTS do
		local part = ghost("Arc", 0)
		part.Material = Enum.Material.Neon
		part.Color = Util.hex(if index % 2 == 0 then "fff6b0" else "ffd21f")
		bars[index] = part
	end
	return { Bars = bars, Due = 0, Till = 0 }
end

local function part(self: Arc)
	self.Till = 0
	for _, bar in self.Bars do
		Mover.put(bar, AWAY)
	end
end

local function spark(self: Arc, t: number, from: Vector3, to: Vector3, scale: number)
	if self.Till > 0 and t > self.Till then
		part(self)
	end
	if t < self.Due then
		return
	end
	local on = math.random() < 0.7
	self.Due = t + (if on then 0.07 else 0.12 + math.random() * 0.5)
	if not on then
		part(self)
		return
	end
	self.Till = t + 0.1
	local last = from
	for index, bar in self.Bars do
		local share = index / #self.Bars
		local shake = if index == #self.Bars then 0 else 0.55 * scale
		local at = from:Lerp(to, share) + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * shake
		local wide = 0.13 * scale ^ 0.7
		bar.Size = Vector3.new(wide, wide, (at - last).Magnitude + wide * 0.5)
		Mover.put(bar, CFrame.lookAt((last + at) / 2, at + Vector3.new(0, 0.001, 0)))
		last = at
	end
end

local function build(variant: number): Aura
	local look = looks[variant]
	local box, low = ghost("Air", 1), ghost("Low", 1)
	local airs, orbs, rails, sides, arcs = {}, {}, {}, {}, {}
	for _, spec in look.Air do
		table.insert(airs, breath(spec, if spec.Low then low else box))
	end
	for _, star in look.Stars do
		table.insert(orbs, orb(star))
	end
	if look.Ribbons then
		for _ = 1, 8 do
			local spot = Instance.new("Attachment")
			spot.Parent = low
			table.insert(sides, spot)
		end
		for index, color in look.Ribbons do
			local from = if index <= 3 then index else index + 1
			table.insert(rails, ribbon(sides[from], sides[from + 1], color, 0.42, low))
		end
	end
	for _ = 1, look.Arcs or 0 do
		table.insert(arcs, arc())
	end
	local disc = look.Disc
	return {
		Variant = variant, Box = box, Air = airs, Low = low, Orbs = orbs, Rails = rails, Sides = sides, Arcs = arcs,
		Disc = if disc then plate("Disc", disc.Image, disc.Color, disc.Clear) else nil,
		Seen = 0, Level = 0, Clock = math.random() * 6, At = Vector3.zero, Wide = 1, High = 1, Long = 1, Scale = 1, Free = false, Fast = false, Plain = false, Road = false, Near = false,
	}
end

local function sizes(self: Aura)
	local grow = self.Scale ^ 0.8 * 1.35 * (if self.Road then SMALL else 1)
	for index, spec in looks[self.Variant].Air do
		local item = self.Air[index]
		item.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, spec.Size[1] * grow), NumberSequenceKeypoint.new(0.3, spec.Size[2] * grow), NumberSequenceKeypoint.new(1, spec.Size[3] * grow) })
		item.Speed = NumberRange.new(spec.Speed[1] * grow, spec.Speed[2] * grow)
		item.Acceleration = Vector3.new(0, (spec.Fall or 0) * grow, 0)
		item.LockedToPart = self.Road
	end
end

local function rates(self: Aura)
	local look = looks[self.Variant]
	local share = if self.Level >= 2 then 1 elseif self.Level == 1 then 0.4 else 0
	if self.Road then
		share *= if self.Near then 0 else QUIET
	elseif self.Fast and not self.Plain then
		share *= 2.2
	end
	for index, item in self.Air do
		item.Enabled = share > 0 and not (self.Road and SMOKE[look.Air[index].Image])
		item.Rate = look.Air[index].Rate * share
	end
	for _, item in self.Rails do
		item.Enabled = self.Level >= 2 and self.Fast and not self.Plain and not self.Road
	end
	for _, item in self.Orbs do
		if item.Tail then
			item.Tail.Enabled = self.Level >= 2 and not self.Plain and not self.Fast and not self.Road
		end
	end
end

local function hush(self: Aura)
	self.Level = 0
	rates(self)
	for _, item in self.Orbs do
		Mover.put(item.Part, AWAY)
	end
	for _, item in self.Arcs do
		part(item)
	end
	for _, part in { self.Box, self.Low, self.Disc :: any } do
		Mover.put(part, AWAY)
	end
end

function Aura.new(variant: number, wide: number, high: number, long: number, plain: boolean?): Aura?
	local look = looks[variant]
	if not look then
		return nil
	end
	local shelf = idle[variant]
	local self = if shelf and #shelf > 0 then table.remove(shelf, #shelf) :: Aura else build(variant)
	local scale = math.clamp((wide + high + long) / (if plain then 34 else 13), 0.6, 9)
	self.Plain, self.Fast, self.Road, self.Near = plain == true, false, Fx.Road, false
	self.Free, self.Wide, self.High, self.Long, self.Scale, self.Level, self.Seen = false, wide, high, long, scale, 0, 0
	self.Box.Size = Vector3.new(wide * 1.25, high * 1.05, long * 1.15)
	self.Low.Size = Vector3.new(wide * 1.3, 0.4, long * 1.2)
	sizes(self)
	for _, item in self.Orbs do
		local grow = scale ^ 0.8 * 1.25
		item.Part.Size = item.Size * grow
		if item.Tail then
			local a, b = item.Tail.Attachment0 :: Attachment, item.Tail.Attachment1 :: Attachment
			a.CFrame, b.CFrame = CFrame.new(0, item.Size.Y * grow * 0.2, 0), CFrame.new(0, -item.Size.Y * grow * 0.2, 0)
		end
	end
	for index, spot in self.Sides do
		local side = if index <= 4 then -1 else 1
		spot.CFrame = CFrame.new(side * (wide * 0.62 + (index - (if side < 0 then 1 else 5)) * 0.42 * scale), 0.5 * scale, long * 0.4)
	end
	local disc = look.Disc
	if self.Disc and disc then
		local across = math.max(wide, long) * disc.Size
		self.Disc.Size = Vector3.new(across, 0.05, across)
	end
	table.insert(live, self)
	return self
end

function Aura.step(self: Aura, base: CFrame, core: CFrame, speed: number, dt: number)
	self.Seen = os.clock()
	self.At = core.Position
	if self.Level == 0 then
		return
	end
	self.Clock += dt
	local look = looks[self.Variant]
	local t = self.Clock
	local fast, road = speed > 14, Fx.Road
	local eye = (Workspace.CurrentCamera :: Camera).CFrame.Position
	local near = road and (core.Position - eye).Magnitude < CLOSE + self.Long * 0.5
	if road ~= self.Road then
		self.Road = road
		sizes(self)
		self.Fast = not fast
	end
	if fast ~= self.Fast or near ~= self.Near then
		self.Fast, self.Near = fast, near
		rates(self)
	end
	local ground = CFrame.new(base.Position) * CFrame.Angles(0, select(2, base:ToOrientation()), 0)
	local middle = ground * CFrame.new(0, self.High * 0.5 + (core.Position.Y - base.Position.Y) * 0.15, 0)
	Mover.put(self.Box, middle)
	Mover.put(self.Low, ground * CFrame.new(0, 0.3 * self.Scale, 0))
	if self.Plain then
		return
	end
	local disc = look.Disc
	if self.Disc and disc then
		Mover.put(self.Disc, ground * CFrame.new(0, 0.12 + self.Variant * 0.01, 0) * CFrame.Angles(0, t * disc.Spin, 0))
	end
	if self.Disc and look.Ribbons == RAINBOW then
		(self.Disc:FindFirstChildOfClass("Decal") :: Decal).Color3 = Color3.fromHSV(t * 0.35 % 1, 0.5, 1)
	end
	if self.Level < 2 then
		return
	end
	local far = math.max(self.Wide * 0.5, self.Long * 0.36) + (0.85 + look.Wide) * self.Scale
	local count = #self.Orbs
	local tilt = CFrame.Angles(math.sin(t * 0.4) * look.Tilt, 0, look.Tilt)
	for index, item in self.Orbs do
		local angle = t * look.Rate + index / count * math.pi * 2
		local lift = math.sin(t * 1.7 + index * 2.1) * look.Wave * 0.5 * self.Scale
		local deep = math.sin(angle) * far
		if road and deep > 0 then
			deep *= BACK
		end
		local at = if near then AWAY else middle * tilt * CFrame.new(math.cos(angle) * far, lift + self.High * 0.08, deep)
		Mover.put(item.Part, at * item.Lean * CFrame.Angles(0, t * look.Tumble + index, 0))
		local flash = self.Arcs[index]
		if flash and near then
			part(flash)
		elseif flash then
			local skin = middle * CFrame.new((math.random() - 0.5) * self.Wide * 0.8, (math.random() - 0.2) * self.High * 0.6, (math.random() - 0.5) * self.Long * 0.7)
			spark(flash, t, at.Position, skin.Position, self.Scale)
		end
	end
end

function Aura.free(self: Aura)
	if self.Free then
		return
	end
	self.Free = true
	hush(self)
	local spot = table.find(live, self)
	if spot then
		table.remove(live, spot)
	end
	local shelf = idle[self.Variant] or {}
	idle[self.Variant] = shelf
	table.insert(shelf, self)
end

local function sort(dt: number)
	sorted -= dt
	if sorted > 0 or #live == 0 then
		return
	end
	sorted = 0.25
	local now = os.clock()
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	table.sort(live, function(a: Aura, b: Aura)
		return (a.At - eye).Magnitude / a.Scale < (b.At - eye).Magnitude / b.Scale
	end)
	local phone = Input.Kind == "Touch"
	local full, some = if phone then 4 else 8, if phone then 8 else 18
	if Low.On then
		full, some = 0, 0
	end
	local count = 0
	for _, item in live do
		local level = 0
		if now - item.Seen < STALE then
			local far = (item.At - eye).Magnitude / item.Scale
			if far < 260 then
				count += 1
				level = if count <= full and far < 120 then 2 elseif count <= some then 1 else 0
			end
		end
		if level ~= item.Level then
			if level == 0 then
				hush(item)
			else
				if item.Level == 2 then
					for _, star in item.Orbs do
						Mover.put(star.Part, AWAY)
					end
					for _, flash in item.Arcs do
						part(flash)
					end
				end
				item.Level = level
				rates(item)
			end
		end
	end
end

RunService.Heartbeat:Connect(sort)

local ZAPS = { "Zap1", "Zap2", "Zap3" }
local BLOCKS: { [number]: { string } } = {
	[2] = { "ffcf2e", "ffe27a", "ffb01f", "fff3b0" }, [3] = { "6fdcff", "dff7ff", "a7b8ff", "ffffff" }, [4] = RAINBOW,
	[5] = { "ff6fb5", "ffffff", "7be3ff", "ffe14a", "9df0a0" }, [6] = { "ff6a1f", "3a2226", "ffb03a", "ff3a14" }, [7] = { "9a6bff", "3a2a8c", "ff7fd0", "6fdcff", "ffffff" },
	[8] = { "7dff2a", "2fbf3a", "d8ff5a", "7a35c9" }, [9] = { "ffd21f", "fff27a", "2a3f9e", "7fb8ff" }, [10] = { "ffffff", "191b2b", "dfe4f2", "3a3f5c" }, [11] = { "160826", "7a22dc", "ff5ce0", "35107a" },
}

function Aura.burst(variant: number, at: Vector3, floor: number, scale: number?)
	local colors = BLOCKS[variant]
	if not colors or Low.On then
		return
	end
	local big = scale or 1
	local low = Vector3.new(at.X, floor + 0.4, at.Z)
	Spray.burst({ At = low, Count = 22, Size = 1.1 * big, Up = 34 * big ^ 0.5, Out = 17 * big ^ 0.5, Wide = 4 * big, Colors = colors, Floor = floor, Life = 1.3 })
	if variant == 2 then
		Audio.play("Coins", 1, 1.2)
		Fx.burst("Flare", at, 1, "ffe27a")
		Fx.burst("Coin", at, 34, "ffd84a")
		Fx.burst("Twinkle", at, 9, "fff0a8")
		Flair.wave(CFrame.new(low), "ffcf2e", 44 * big, 0.5)
	elseif variant == 3 then
		Audio.play("IceCrack", 1.5, 0.55)
		Audio.play("Shine", 1.25)
		Fx.burst("Shock", low, 1, "9deaff")
		Fx.burst("Twinkle", at, 16, "dff7ff")
		Fx.burst("Mist", low, 9, "dff6ff")
	elseif variant == 4 then
		Audio.play("Harp", 1.12)
		for index, color in RAINBOW do
			task.delay((index - 1) * 0.06, function()
				Flair.wave(CFrame.new(low + Vector3.new(0, index * 0.05, 0)), color, (26 + index * 7) * big, 0.6)
				Fx.burst("Star", at, 6, color)
			end)
		end
	elseif variant == 5 then
		Audio.play("Pop", 1.1, 1.1)
		Audio.play("Bubble", 0.9)
		Fx.burst("Confetti", at + Vector3.new(0, 2, 0), 34)
		Fx.burst("Heart", at, 12)
		Flair.wave(CFrame.new(low), "ff8fc6", 42 * big, 0.55)
	elseif variant == 6 then
		Audio.play("Flames", 1.15, 0.9)
		Audio.play("Stomp", 0.9, 0.7)
		Fx.burst("Swirl", low, 2, "ff6a1f")
		Fx.burst("Ember", at, 26, "ffb03a")
		Fx.burst("Ember", at, 14, "ff4a14")
		Fx.burst("Dust", low, 10, "5a3a38")
		Fx.shake(0.4)
	elseif variant == 8 then
		Audio.play("Goo", 1, 1.1)
		Audio.play("Splat", 1.1, 0.8)
		Fx.burst("Bubbles", low, 26, "c8ff4a")
		Fx.burst("Swirl", low, 2, "7dff2a")
		Fx.burst("Mist", at, 12, "8dff3a")
		Flair.wave(CFrame.new(low), "7dff2a", 40 * big, 0.55)
	elseif variant == 9 then
		Audio.play(ZAPS[math.random(#ZAPS)], 1, 1.1)
		task.delay(0.14, Audio.play, ZAPS[math.random(#ZAPS)], 1.15, 0.8)
		Fx.burst("Flare", at, 1, "fff6b0")
		Fx.burst("Shock", low, 2, "ffd21f")
		Fx.burst("Spark", at, 34, "ffe04a")
		Fx.burst("Twinkle", at, 12, "9fd0ff")
		Fx.shake(0.3)
	elseif variant == 10 then
		Audio.play("Gong", 1, 1)
		Fx.burst("Crescent", low, 1, "ffffff")
		Fx.burst("Swirl", low, 1, "3a3f5c")
		Fx.burst("Star", at, 16, "ffffff")
		Fx.burst("Dust", low, 12, "3a3f5c")
		Flair.wave(CFrame.new(low), "ffffff", 46 * big, 0.7)
		task.delay(0.16, Flair.wave, CFrame.new(low + Vector3.new(0, 0.05, 0)), "191b2b", 46 * big, 0.7)
	elseif variant == 11 then
		Audio.play("Suck", 1, 1.1)
		task.delay(0.3, Audio.play, "Hiss", 0.8, 0.9)
		Fx.burst("Swirl", low, 3, "7a22dc")
		Fx.burst("Swirl", at, 2, "ff5ce0")
		Fx.burst("Gust", at, 8, "35107a")
		Fx.burst("Twinkle", at, 16, "ff9cf0")
		Flair.wave(CFrame.new(low), "160826", 34 * big, 0.45)
		task.delay(0.3, Flair.wave, CFrame.new(low), "b04bff", 60 * big, 0.6)
		Fx.shake(0.4)
	else
		Audio.play("Glory", 1.1, 0.9)
		Audio.play("Sweep", 0.8)
		Fx.burst("Swirl", low, 3, "9a6bff")
		Fx.burst("Crescent", low, 2, "6fa8ff")
		Fx.burst("Gust", at, 8, "8a5cff")
		Fx.burst("Twinkle", at, 22, "e4d4ff")
		Fx.burst("Comet", at, 6, "c9a8ff")
		Fx.shake(0.35)
	end
end

return Aura
