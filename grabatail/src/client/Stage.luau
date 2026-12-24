--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Assets = require(script.Parent.Assets)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Signs = require(script.Parent.Signs)

local Stage = { At = CFrame.new(0, 1, 62), On = false, Spin = 1 }
local BEHIND, NEAR = 24, 60
local WIDE, HIGH = 300, 130
local away = CFrame.new(0, -4000, 0)
local WHITE = Color3.new(1, 1, 1)
local DAY = Util.hex("3f7bff")
local me = Players.LocalPlayer

local folder = Instance.new("Folder")
folder.Name = "Stage"
folder.Parent = Workspace
Stage.Folder = folder

local ready = false
local halo: BillboardGui, dusk: BillboardGui = nil :: any, nil :: any
local glow: ImageLabel, rays: ImageLabel, shade: ImageLabel = nil :: any, nil :: any, nil :: any
local ring: Part, hoop: Decal = nil :: any, nil :: any
local floor: MeshPart? = nil
local tone, want, pace = DAY, DAY, 4
local shine, shineWant = WHITE, WHITE
local wide, wideWant, dim, dimWant = 60, 60, 0.35, 0.35
local deep, deepWant = 1, 0.35
local clock = 0
local hidden: { [Instance]: boolean } = {}
local names: { [Humanoid]: Enum.HumanoidDisplayDistanceType } = {}

local function picture(gui: BillboardGui, name: string, z: number): ImageLabel
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.Image = Assets.Images[name] or ""
	image.ZIndex = z
	image.Parent = gui
	return image
end

local function make()
	if ready then
		return
	end
	ready = true
	dusk = Signs.bill(away.Position, WIDE, HIGH, 600, folder, 0)
	dusk.Name = "Dusk"
	shade = picture(dusk, "Dusk", 1)
	halo = Signs.bill(away.Position, 60, 60, 600, folder, 0)
	halo.Name = "Halo"
	glow, rays = picture(halo, "Glow", 1), picture(halo, "Rays", 2)
	halo.Enabled, dusk.Enabled = false, false
	ring = Signs.spot(away, folder)
	ring.Size = Vector3.new(30, 0.1, 30)
	hoop = Instance.new("Decal")
	hoop.Face = Enum.NormalId.Top
	hoop.Texture = Assets.Images.Ring or ""
	hoop.Parent = ring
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

function Stage.dusk(clear: number)
	deepWant = clear
end

local function crowd()
	for _, player in Players:GetPlayers() do
		local character = if player ~= me then player.Character else nil
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if character and root and (root.Position - Stage.At.Position).Magnitude < NEAR then
			for _, item in character:GetDescendants() do
				if (item:IsA("BasePart") or item:IsA("Decal")) and not hidden[item] then
					hidden[item] = true;
					(item :: any).LocalTransparencyModifier = 1
				end
			end
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid and not names[humanoid] then
				names[humanoid] = humanoid.DisplayDistanceType
				humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			end
		end
	end
end

local function uncrowd()
	for item in hidden do
		(item :: any).LocalTransparencyModifier = 0
	end
	for humanoid, kind in names do
		humanoid.DisplayDistanceType = kind
	end
	table.clear(hidden)
	table.clear(names)
end

function Stage.show()
	make()
	Stage.On = true
	Stage.Spin = 1
	Stage.tone(DAY, 4, true)
	Stage.light(Util.hex("9fd4ff"), 70, 0.35, true)
	deep, deepWant = 1, 0.35
	halo.Enabled, dusk.Enabled = true, true
	if not floor then
		floor = Models.take("StagePlate", folder)
	end
	Mover.put(floor :: MeshPart, Stage.At * CFrame.new(0, -1, 0) * Models.offset("StagePlate", 1))
	Signs.hush(folder)
	crowd()
end

function Stage.veil(on: boolean)
	if ready then
		local shown = Stage.On and not on
		halo.Enabled, dusk.Enabled = shown, shown
		hoop.Transparency = if on then 1 else 0.15
	end
end

function Stage.hide()
	if not Stage.On then
		return
	end
	Stage.On = false
	Signs.hush(nil)
	uncrowd()
	for _, part in { halo.Parent, dusk.Parent, ring } :: { any } do
		Mover.put(part, away)
	end
	halo.Enabled, dusk.Enabled = false, false
	if floor then
		Models.give("StagePlate", floor)
		floor = nil
	end
end

function Stage.step(dt: number, mid: Vector3)
	if not Stage.On then
		return
	end
	local before = clock
	clock += dt * Stage.Spin
	if before // 0.5 ~= clock // 0.5 then
		crowd()
	end
	local k = 1 - math.exp(-pace * dt)
	tone = tone:Lerp(want, k)
	shine = shine:Lerp(shineWant, k)
	wide += (wideWant - wide) * math.min(1, k * 1.6)
	dim += (dimWant - dim) * k
	deep += (deepWant - deep) * k
	shade.ImageColor3, shade.ImageTransparency = tone, deep
	glow.ImageColor3, glow.ImageTransparency = shine, dim * 0.6
	rays.ImageColor3, rays.ImageTransparency = shine:Lerp(WHITE, 0.3), math.min(1, dim + 0.12)
	rays.Rotation = clock * 24
	halo.Size = UDim2.fromScale(wide, wide)
	hoop.Color3 = shine:Lerp(WHITE, 0.25)
	hoop.Transparency = if halo.Enabled then 0.15 + math.sin(clock * 4) * 0.1 else 1
	local gap = mid - (Workspace.CurrentCamera :: Camera).CFrame.Position
	local flat = Vector3.new(gap.X, 0, gap.Z)
	if flat.Magnitude > 0.1 then
		Mover.put(halo.Parent :: BasePart, CFrame.new(mid + gap.Unit * BEHIND))
		Mover.put(dusk.Parent :: BasePart, CFrame.new(Stage.At.Position + flat.Unit * (BEHIND + 3) + Vector3.new(0, HIGH / 2 - 9, 0)))
	end
	local size = math.clamp(wide * 0.42, 24, 46)
	ring.Size = Vector3.new(size, 0.1, size)
	Mover.put(ring, Stage.At * CFrame.new(0, 0.12, 0) * CFrame.Angles(0, clock * 0.7, 0))
end

return Stage
