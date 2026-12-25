--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Assets = require(script.Parent.Assets)
local Mover = require(script.Parent.Mover)

local Flair = {}
local AWAY = CFrame.new(0, -4000, 0)
local LINES = 16
local WHITE = Color3.new(1, 1, 1)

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
	wave.At, wave.T, wave.Life, wave.Size = at, 0, life or 0.45, size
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

type Streak = { Part: Part, X: number, Y: number, Z: number, Speed: number }
local streaks: { Streak } = {}
local rng = Random.new()

local function deal(streak: Streak, z: number)
	local angle, far = rng:NextNumber(0, math.pi * 2), rng:NextNumber(13, 26)
	streak.X, streak.Y, streak.Z = math.cos(angle) * far, math.sin(angle) * far * 0.6, z
	streak.Speed = rng:NextNumber(1.1, 1.7)
end

local windy = false
Flair.Still = false
function Flair.wind(speed: number, dt: number)
	local level = if Flair.Still then 0 else math.clamp((speed - 62) / 60, 0, 1)
	if level <= 0 then
		if windy then
			windy = false
			for _, streak in streaks do
				Mover.put(streak.Part, AWAY)
			end
		end
		return
	end
	windy = true
	if #streaks == 0 then
		for index = 1, LINES do
			local part = ghost(Vector3.new(0.09, 0.09, 11))
			part.Material = Enum.Material.Neon
			part.Color = WHITE
			streaks[index] = { Part = part, X = 0, Y = 0, Z = 0, Speed = 1 }
			deal(streaks[index], -rng:NextNumber(10, 130))
		end
	end
	local view = (Workspace.CurrentCamera :: Camera).CFrame
	local flat = CFrame.lookAlong(view.Position, view.LookVector * Vector3.new(1, 0, 1) + Vector3.new(0, 0, -1e-4))
	for index, streak in streaks do
		streak.Z += speed * streak.Speed * dt
		if streak.Z > 8 then
			deal(streak, -rng:NextNumber(90, 130))
		end
		local on = index <= math.ceil(LINES * level)
		streak.Part.Transparency = if on then 0.9 - 0.38 * math.min(1, (streak.Z + 130) / 60) else 1
		Mover.put(streak.Part, if on then flat * CFrame.new(streak.X, streak.Y, streak.Z) else AWAY)
	end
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
		trail.Lifetime = 0.42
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
	Flair.wind(0, 0)
end

return Flair
