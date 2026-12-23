--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Assets = require(script.Parent.Assets)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Signs = require(script.Parent.Signs)

local Stage = { At = CFrame.new(0, 1500, 0), On = false, Spin = 1 }
local ROOM, BRICKS = 92, 26
local away = CFrame.new(0, -4000, 0)
local WHITE = Color3.new(1, 1, 1)
local DAY = Util.hex("3f7bff")

type Brick = { Part: Part, Angle: number, Far: number, High: number, Speed: number, Tilt: number }

local folder = Instance.new("Folder")
folder.Name = "Stage"
folder.Parent = Workspace
Stage.Folder = folder

local walls: { Part } = {}
local bricks: { Brick } = {}
local plate: MeshPart = nil :: any
local halo: BillboardGui = nil :: any
local glow: ImageLabel = nil :: any
local rays: ImageLabel = nil :: any
local tone, want, pace = DAY, DAY, 4
local shine, shineWant = WHITE, WHITE
local wide, wideWant, dim, dimWant = 60, 60, 0.35, 0.35
local clock = 0

local function flat(size: Vector3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Material = material
	part.Size = size
	part.CFrame = away
	part.Parent = folder
	return part
end

local SIDES = {
	{ Vector3.new(0, 0, 1), Vector3.new(2, 2, 0) },
	{ Vector3.new(0, 0, -1), Vector3.new(2, 2, 0) },
	{ Vector3.new(1, 0, 0), Vector3.new(0, 2, 2) },
	{ Vector3.new(-1, 0, 0), Vector3.new(0, 2, 2) },
	{ Vector3.new(0, 1, 0), Vector3.new(2, 0, 2) },
	{ Vector3.new(0, -1, 0), Vector3.new(2, 0, 2) },
}

local function make()
	if plate then
		return
	end
	plate = Models.clone("StagePlate")
	plate.CFrame = away
	plate.Parent = folder
	for index, side in SIDES do
		walls[index] = flat(side[2] * ROOM + Vector3.one * 4, Enum.Material.Neon)
	end
	local rng = Random.new(7)
	for index = 1, BRICKS do
		local part = flat(Vector3.new(rng:NextInteger(3, 6), 1.6, rng:NextInteger(2, 4)), Enum.Material.Plastic)
		part.TopSurface = Enum.SurfaceType.Studs
		bricks[index] = { Part = part, Angle = index / BRICKS * math.pi * 2, Far = rng:NextNumber(42, 72), High = rng:NextNumber(-22, 34), Speed = rng:NextNumber(0.03, 0.09), Tilt = rng:NextNumber(0, 6) }
	end
	halo = Signs.bill(Vector3.zero, 60, 60, 600, folder, 0)
	halo.Enabled = false
	local function picture(name: string, z: number): ImageLabel
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.Image = Assets.Images[name] or ""
		image.ZIndex = z
		image.Parent = halo
		return image
	end
	glow = picture("Glow", 1)
	rays = picture("Rays", 2)
end

function Stage.tone(color: Color3, rate: number?, now: boolean?)
	want, pace = color, rate or 4
	if now then
		tone = color
	end
end

function Stage.light(color: Color3, size: number, clear: number, now: boolean?)
	shineWant, wideWant, dimWant = color, size, clear
	if now then
		shine, wide, dim = color, size, clear
	end
end

function Stage.show()
	make()
	Stage.On = true
	Stage.Spin = 1
	Stage.tone(DAY, 4, true)
	Stage.light(Util.hex("9fd4ff"), 70, 0.35, true)
	Mover.put(plate, Stage.At * Models.offset("StagePlate", 1))
	for index, side in SIDES do
		walls[index].Color = tone
		Mover.put(walls[index], Stage.At * CFrame.new(side[1] * ROOM))
	end
	halo.Enabled = true
end

function Stage.hide()
	if not Stage.On then
		return
	end
	Stage.On = false
	Mover.put(plate, away)
	for _, wall in walls do
		Mover.put(wall, away)
	end
	for _, brick in bricks do
		Mover.put(brick.Part, away)
	end
	Mover.put(halo.Parent :: BasePart, away)
	halo.Enabled = false
end

function Stage.step(dt: number, mid: Vector3)
	if not Stage.On then
		return
	end
	clock += dt * Stage.Spin
	local k = 1 - math.exp(-pace * dt)
	if (Vector3.new(tone.R, tone.G, tone.B) - Vector3.new(want.R, want.G, want.B)).Magnitude > 0.004 then
		tone = tone:Lerp(want, k)
		for _, wall in walls do
			wall.Color = tone
		end
	end
	shine = shine:Lerp(shineWant, k)
	wide += (wideWant - wide) * math.min(1, k * 1.6)
	dim += (dimWant - dim) * k
	glow.ImageColor3, glow.ImageTransparency = shine, dim * 0.6
	rays.ImageColor3, rays.ImageTransparency = shine:Lerp(WHITE, 0.3), math.min(1, dim + 0.12)
	rays.Rotation = clock * 24
	halo.Size = UDim2.fromScale(wide, wide)
	local eye = (Workspace.CurrentCamera :: Camera).CFrame.Position
	Mover.put(halo.Parent :: BasePart, CFrame.new(mid + (mid - eye).Unit * 26))
	for index, brick in bricks do
		local angle = brick.Angle + clock * brick.Speed
		brick.Part.Color = tone:Lerp(shine, 0.35 + (index % 4) * 0.12)
		Mover.put(brick.Part, Stage.At * CFrame.new(math.sin(angle) * brick.Far, brick.High + math.sin(clock * 0.7 + brick.Tilt) * 2, math.cos(angle) * brick.Far) * CFrame.Angles(math.sin(clock * 0.4 + brick.Tilt) * 0.35, angle, math.cos(clock * 0.3 + brick.Tilt) * 0.3))
	end
end

return Stage
