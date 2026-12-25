--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Assets = require(script.Parent.Assets)
local Fx = require(script.Parent.Fx)
local Mover = require(script.Parent.Mover)

local Flair = {}
local AWAY = CFrame.new(0, -4000, 0)
local WHITE = Color3.new(1, 1, 1)
local ROAD, MOST = 0.6, 30

local folder = Instance.new("Folder")
folder.Name = "Flair"
folder.Parent = Workspace

local function ghost(size: Vector3): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = size
	part.CFrame = AWAY
	part.Parent = folder
	return part
end

type Wave = { Part: Part, Look: Decal, At: CFrame, T: number, Life: number, Size: number }
local waves: { Wave } = {}
local nextWave = 0

function Flair.wave(at: CFrame, color: string, size: number, life: number?)
	nextWave = nextWave % 5 + 1
	local wave = waves[nextWave]
	if not wave then
		local part = ghost(Vector3.new(1, 0.1, 1))
		local look = Instance.new("Decal")
		look.Face = Enum.NormalId.Top
		look.Texture = Assets.Images.Hoop or ""
		look.ZIndex = 3
		look.Parent = part
		wave = { Part = part, Look = look, At = at, T = 0, Life = 1, Size = 1 }
		waves[nextWave] = wave
	end
	wave.At, wave.T, wave.Life, wave.Size = at, 0, life or 0.45, if Fx.Road then math.min(size * ROAD, MOST) else size
	wave.Look.Color3 = Util.hex(color)
end

type Pillar = { Part: Part, Beam: Beam, Glow: Beam, Key: string }
local pillars: { Pillar } = {}

local function beam(part: Part, high: number, wide: number, clear: number): Beam
	local low, top = Instance.new("Attachment"), Instance.new("Attachment")
	top.CFrame = CFrame.new(0, high, 0)
	low.Parent, top.Parent = part, part
	local item = Instance.new("Beam")
	item.Attachment0, item.Attachment1 = low, top
	item.Width0, item.Width1 = wide, wide * 1.5
	item.FaceCamera = true
	item.Segments = 1
	item.LightEmission = 1
	item.LightInfluence = 0
	item.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, clear), NumberSequenceKeypoint.new(0.55, clear + (1 - clear) * 0.45), NumberSequenceKeypoint.new(1, 1) })
	item.Enabled = false
	item.Parent = part
	return item
end

function Flair.pillar(index: number, at: Vector3?, color: Color3?, key: string?)
	local pillar = pillars[index]
	if not at then
		if pillar and pillar.Beam.Enabled then
			pillar.Beam.Enabled, pillar.Glow.Enabled = false, false
		end
		return
	end
	if not pillar then
		local part = ghost(Vector3.one)
		pillar = { Part = part, Beam = beam(part, 58, 1.1, 0.25), Glow = beam(part, 46, 5.4, 0.72), Key = "" }
		pillars[index] = pillar
	end
	if color and pillar.Key ~= key then
		pillar.Key = key or ""
		pillar.Beam.Color = ColorSequence.new(color:Lerp(WHITE, 0.45))
		pillar.Glow.Color = ColorSequence.new(color)
	end
	pillar.Beam.Enabled, pillar.Glow.Enabled = true, true
	Mover.put(pillar.Part, CFrame.new(at))
end

local tailPart: Part?
local tailTrail: Trail?
function Flair.trail(at: CFrame?, color: Color3?)
	if not tailPart then
		if not at then
			return
		end
		local part = ghost(Vector3.one)
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.CFrame, b.CFrame = CFrame.new(-1.3, 0, 0), CFrame.new(1.3, 0, 0)
		a.Parent, b.Parent = part, part
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a, b
		trail.Lifetime = 0.07
		trail.MinLength = 0.05
		trail.LightEmission = 0.7
		trail.LightInfluence = 0
		trail.FaceCamera = true
		trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
		trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
		trail.Enabled = false
		trail.Parent = part
		tailPart, tailTrail = part, trail
	end
	local part, trail = tailPart :: Part, tailTrail :: Trail
	if at then
		if color then
			trail.Color = ColorSequence.new(color)
		end
		part.CFrame = at
		if not trail.Enabled then
			trail:Clear()
			trail.Enabled = true
		end
	elseif trail.Enabled then
		trail.Enabled = false
	end
end

function Flair.step(dt: number)
	for _, wave in waves do
		if wave.T < wave.Life then
			wave.T += dt
			local k = math.min(1, wave.T / wave.Life)
			local size = wave.Size * (0.2 + 0.8 * (1 - (1 - k) ^ 3))
			wave.Part.Size = Vector3.new(size, 0.1, size)
			wave.Look.Transparency = k * k
			Mover.put(wave.Part, if k >= 1 then AWAY else wave.At)
		end
	end
end

function Flair.hide()
	for index = 1, #pillars do
		Flair.pillar(index)
	end
	Flair.trail()
end

return Flair
