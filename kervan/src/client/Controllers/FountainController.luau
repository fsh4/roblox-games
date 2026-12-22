--!strict
-- The lobby fountains' moving water: streams that arc from bowl to bowl (Beams with a scrolling texture), slow light on
-- the still water, small drops and rings where a stream lands, a quiet murmur close by, a splash for whoever steps in.
-- Everything rests while the camera is far away.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Fountain = require(Shared:WaitForChild("Fountain"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local SoundController = require(script.Parent:WaitForChild("SoundController"))
local WaterController = require(script.Parent:WaitForChild("WaterController"))

local FountainController = {}

local CAUSTICS = "rbxassetid://73526963347682"
local STREAM = "rbxassetid://124983653873499"
local RING = "rbxassetid://71301193812433"
local DROP = "rbxasset://textures/particles/sparkles_main.dds"
local FOAM = Color3.fromRGB(236, 250, 252)
local BLUE = Color3.fromRGB(150, 224, 236)
local FAR = 130
local MURMUR = 0.2

type Sheet = { tex: Texture, u: number, v: number }
type Set = { center: Vector3, beams: { Beam }, emitters: { ParticleEmitter }, sheets: { Sheet }, on: boolean }

local sets: { Set } = {}
local pool: Vector3? = nil

local function newSet(center: Vector3): Set
	local s: Set = { center = center, beams = {}, emitters = {}, sheets = {}, on = true }
	table.insert(sets, s)
	return s
end

local function attach(core: BasePart, pos: Vector3, dir: Vector3): Attachment
	local side = dir:Cross(Vector3.yAxis)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.zAxis
	local a = Instance.new("Attachment")
	a.Parent = core
	a.WorldCFrame = CFrame.fromMatrix(pos, dir, side:Cross(dir).Unit)
	return a
end

-- a stream from a to b bent through c, the way thrown water falls
function FountainController.stream(set: Set, core: BasePart, a: Vector3, b: Vector3, c: Vector3, width: number, length: number): Beam
	local beam = Instance.new("Beam")
	beam.Attachment0 = attach(core, a, (c - a).Unit)
	beam.Attachment1 = attach(core, b, (b - c).Unit)
	beam.CurveSize0 = (c - a).Magnitude * 2 / 3
	beam.CurveSize1 = (b - c).Magnitude * 2 / 3
	beam.Segments = 12
	beam.FaceCamera = true
	beam.Width0 = width * 0.7
	beam.Width1 = width * 1.25
	beam.Texture = STREAM
	beam.TextureMode = Enum.TextureMode.Static
	beam.TextureLength = length
	beam.TextureSpeed = 1.1
	beam.Color = ColorSequence.new(BLUE, FOAM)
	beam.LightEmission = 0.15
	beam.LightInfluence = 0.8
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.8, 0.12), NumberSequenceKeypoint.new(1, 0.45) })
	beam.Parent = core
	table.insert(set.beams, beam)
	return beam
end

local function emitter(set: Set, parent: Instance, props: { [string]: any })
	local e = Instance.new("ParticleEmitter")
	for k, v in props do
		(e :: any)[k] = v
	end
	e.EmissionDirection = Enum.NormalId.Top
	e.Parent = parent
	table.insert(set.emitters, e)
end

local function drops(set: Set, at: Attachment, size: number)
	emitter(set, at, {
		Texture = DROP,
		Color = ColorSequence.new(FOAM),
		Rate = 7,
		Lifetime = NumberRange.new(0.25, 0.4),
		Speed = NumberRange.new(3 * size, 5 * size),
		SpreadAngle = Vector2.new(38, 38),
		Acceleration = Vector3.new(0, -26, 0),
		Size = NumberSequence.new(0.16 * size, 0.05),
		Transparency = NumberSequence.new(0.25, 1),
	})
end

local function rings(set: Set, at: Attachment, size: number)
	emitter(set, at, {
		Texture = RING,
		Color = ColorSequence.new(FOAM),
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Rate = 1.6,
		Lifetime = NumberRange.new(1.1, 1.5),
		Speed = NumberRange.new(0.02),
		Size = NumberSequence.new(0.3 * size, 2.1 * size),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }),
	})
end

-- an attachment standing upright on the water, for what springs up from it
local function spot(core: BasePart, pos: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Parent = core
	a.WorldCFrame = CFrame.new(pos)
	return a
end

-- two sheets of light drifting across each other
local function light(set: Set, part: BasePart, face: Enum.NormalId, tile: number)
	for i, dir in { { 0.42, 0.26 }, { -0.31, 0.37 } } do
		local t = Instance.new("Texture")
		t.Texture = CAUSTICS
		t.Face = face
		t.Color3 = FOAM
		t.Transparency = 0.55 + 0.14 * i
		t.StudsPerTileU = tile * (if i == 1 then 1 else 1.37)
		t.StudsPerTileV = t.StudsPerTileU
		t.Parent = part
		table.insert(set.sheets, { tex = t, u = dir[1], v = dir[2] })
	end
end

local function court(core: BasePart)
	local base = core.Position
	local set = newSet(base)
	pool = base
	for k, s in Fountain.STREAMS do
		for i = 1, s.n do
			local a = (i + k * 0.37) / s.n * math.pi * 2
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local function p(rv: { number }): Vector3
				return base + out * rv[1] + Vector3.yAxis * rv[2]
			end
			FountainController.stream(set, core, p(s.from), p(s.to), p(s.ctrl), s.width, s.length)
			if s.into ~= "UPPER" then
				local at = spot(core, p(s.to) + Vector3.yAxis * 0.05)
				drops(set, at, if s.into == "POOL" then 1 else 0.7)
				if s.into == "POOL" then
					rings(set, at, 1)
				end
			end
		end
	end
	local id = Sounds.SFX.fountain
	local murmur = Instance.new("Sound")
	murmur.Name = "Murmur"
	murmur.SoundId = "rbxassetid://" .. tostring(id)
	murmur.Looped = true
	murmur.Volume = MURMUR
	murmur.RollOffMode = Enum.RollOffMode.InverseTapered
	murmur.RollOffMinDistance = 9
	murmur.RollOffMaxDistance = 60
	murmur.SoundGroup = SoundService:WaitForChild("KervanSfx", 10) :: SoundGroup?
	local soft = Instance.new("EqualizerSoundEffect")
	soft.LowGain, soft.MidGain, soft.HighGain = 0, -1, -7
	soft.Parent = murmur
	murmur.Parent = core
	murmur:Play()
	local model = core.Parent :: Instance
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "FountainWater" then
			light(set, d, Enum.NormalId.Right, if d.Size.Y > 10 then 7 else 3.4)
		end
	end
end

-- the small spouts in the back wall: one stream each instead of the stone-still block
local function spout(block: BasePart)
	block.Transparency = 1
	local set = newSet(block.Position)
	local out = block.CFrame.LookVector
	local a = block.Position + Vector3.new(0, 0.8, 0)
	local b = block.Position + out * 1.1 - Vector3.new(0, 0.72, 0)
	FountainController.stream(set, block, a, b, a + out * 0.75, 0.3, 2.4)
	local at = spot(block, b + Vector3.new(0, 0.05, 0))
	drops(set, at, 0.6)
	rings(set, at, 0.5)
end

-- anyone wading in the pool: a splash on the way in, rings while they move
local wading: { [Player]: number } = {}

local function waders(now: number)
	local base = pool :: Vector3
	for _, p in Players:GetPlayers() do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local d = if root then root.Position - base else nil
		if root and d and d.Y > 0 and d.Y < 4.6 and Vector2.new(d.X, d.Z).Magnitude < Fountain.POOL.r - 0.6 then
			local at = Vector3.new(root.Position.X, base.Y + Fountain.POOL.y + 0.04, root.Position.Z)
			if not wading[p] then
				WaterController.splash(at, 0.7)
				SoundController.playAt(root, "splash", 0.25, 45)
				wading[p] = now
			elseif root.AssemblyLinearVelocity.Magnitude > 4 and now - wading[p] > 0.45 then
				WaterController.ripple(at, 1.1)
				wading[p] = now
			end
		else
			wading[p] = nil
		end
	end
end

local function rest(set: Set, on: boolean)
	if set.on ~= on then
		set.on = on
		for _, b in set.beams do
			b.Enabled = on
		end
		for _, e in set.emitters do
			e.Enabled = on
		end
	end
end

local function build(d: Instance)
	if d:IsA("BasePart") and not d:GetAttribute("Flowing") then
		if d.Name == "FountainCore" then
			d:SetAttribute("Flowing", true)
			court(d)
		elseif d.Name == "SpoutStream" then
			d:SetAttribute("Flowing", true)
			spout(d)
		elseif d.Name == "SpoutWater" then
			d:SetAttribute("Flowing", true)
			light(newSet(d.Position), d, Enum.NormalId.Top, 3)
		end
	end
end

function FountainController.start()
	if Workspace:GetAttribute("Mode") == "Journey" then
		return
	end
	local lobby = Workspace:WaitForChild("Lobby", 30)
	if not lobby then
		return
	end
	for _, d in lobby:GetDescendants() do
		build(d)
	end
	Players.PlayerRemoving:Connect(function(p)
		wading[p] = nil
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		local now = os.clock()
		local cam = Workspace.CurrentCamera
		acc += dt
		if acc > 0.2 and cam then
			acc = 0
			for _, s in sets do
				rest(s, (cam.CFrame.Position - s.center).Magnitude < FAR)
			end
			if pool then
				waders(now)
			end
		end
		for _, s in sets do
			if s.on then
				for _, sheet in s.sheets do
					sheet.tex.OffsetStudsU = (now * sheet.u) % sheet.tex.StudsPerTileU
					sheet.tex.OffsetStudsV = (now * sheet.v) % sheet.tex.StudsPerTileV
				end
			end
		end
	end)
end

return FountainController
