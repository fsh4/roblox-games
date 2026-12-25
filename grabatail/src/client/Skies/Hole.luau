--!strict
local Workspace = game:GetService("Workspace")

local Cosmos = require(script.Parent.Parent.Cosmos)
local Models = require(script.Parent.Parent.Models)
local Mover = require(script.Parent.Parent.Mover)

type Bit = { Part: MeshPart, Angle: number, Far: number, Lift: number, Rot: CFrame, Size: number }

local Hole = { At = Vector3.zero, On = false }
local FAR, SCALE, BITS = 560, 3.3, 9
local CORE = 11.5 * 1.4 * SCALE * 0.9
local RIM = 31 * 1.4 * SCALE
local away = CFrame.new(0, -4000, 0)
local WARM, COOL = Color3.fromRGB(255, 222, 178), Color3.fromRGB(176, 104, 255)
local ring: MeshPart, core: Part = nil :: any, nil :: any
local hoop: Cosmos.Panel, halo: Cosmos.Panel = nil :: any, nil :: any
local bits: { Bit } = {}
local clock, shown = 0, 0
local folder = Instance.new("Folder")
folder.Name = "Hole"
folder.Parent = Workspace

local function ghost(part: BasePart)
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.CFrame = away
	part.Parent = folder
end

local function build()
	if ring then
		return
	end
	ring = Models.clone("HoleRing", SCALE)
	ghost(ring)
	core = Instance.new("Part")
	core.Shape = Enum.PartType.Ball
	core.Material = Enum.Material.Neon
	core.Color = Color3.new(0.012, 0, 0.03)
	core.Size = Vector3.one * CORE * 2
	ghost(core)
	halo, hoop = Cosmos.panel("Burst", Enum.NormalId.Front), Cosmos.panel("Hoop", Enum.NormalId.Front)
	for index = 1, BITS do
		local size = 2.6 + index % 3
		local part = Models.clone("MeteorBit", size)
		ghost(part)
		bits[index] = { Part = part, Angle = index * 0.7, Far = 0.5 + index / BITS, Lift = (index % 4 - 1.5) * 9, Rot = CFrame.Angles(index, index * 2, 0), Size = size }
	end
end

function Hole.step(dt: number, on: boolean, eye: Vector3, way: Vector3)
	if on then
		build()
	end
	if not ring then
		return
	end
	clock += dt
	shown = math.clamp(shown + (if on then dt / 1.8 else -dt / 1.1), 0, 1)
	Hole.On = shown > 0
	if shown <= 0 then
		if core.CFrame.Position.Y > -3000 then
			for _, part in { ring :: BasePart, core } do
				Mover.put(part, away)
			end
			for _, bit in bits do
				Mover.put(bit.Part, away)
			end
			Cosmos.show(hoop, nil, 1, 1)
			Cosmos.show(halo, nil, 1, 1)
		end
		return
	end
	local k = 1 - (1 - shown) ^ 3
	local size = k * (1 + math.sin(clock * 1.7) * 0.012)
	local at = eye + way * FAR
	Hole.At = at
	local face = CFrame.lookAt(at, eye)
	local tilt = face * CFrame.Angles(0, 0, 0.3) * CFrame.Angles(-0.4, 0, 0)
	if k < 1 or ring.Size.X ~= Models.Infos.HoleRing.size.X * SCALE then
		ring.Size = Models.Infos.HoleRing.size * SCALE * k
		core.Size = Vector3.one * CORE * 2 * k
	end
	Mover.put(core, CFrame.new(at))
	Mover.put(ring, tilt * CFrame.Angles(0, clock * 0.32, 0) * CFrame.new(Models.Infos.HoleRing.centre * SCALE * k))
	Cosmos.show(halo, face * CFrame.new(0, 0, 60) * CFrame.Angles(0, 0, clock * 0.05), RIM * 3.3 * size, 0.42, COOL)
	Cosmos.show(hoop, face * CFrame.new(0, 0, -2) * CFrame.Angles(0, 0, clock * 0.4), CORE * 2.5 * size, 0.06, WARM)
	for _, bit in bits do
		bit.Far -= dt * 0.055
		if bit.Far < 0.34 then
			bit.Far = 1.5
		end
		bit.Angle += dt * 0.35 / bit.Far
		bit.Rot *= CFrame.Angles(dt * 0.9, dt * 0.6, 0)
		local reach = RIM * bit.Far
		local fade = math.clamp((bit.Far - 0.34) * 6, 0.05, 1) * k
		bit.Part.Size = Models.Infos.MeteorBit.size * bit.Size * fade
		Mover.put(bit.Part, tilt * CFrame.new(math.cos(bit.Angle) * reach, bit.Lift * bit.Far, math.sin(bit.Angle) * reach) * bit.Rot)
	end
end

return Hole
