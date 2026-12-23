--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.Data.World) :: any
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Assets = require(script.Parent.Assets)
local Beast = require(script.Parent.Beast)
local Fit = require(script.Parent.Fit)
local Fx = require(script.Parent.Fx)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Signs = require(script.Parent.Signs)
local Audio = require(script.Parent.Sound)
local Veil = require(script.Parent.Veil)
local Theme = require(script.Parent.UI.Theme)

local Lobby = {}
local folder = Instance.new("Folder")
folder.Name = "Lobby"
folder.Parent = Workspace

local clock = 0
local spin: { { Part: MeshPart, Step: (number) -> CFrame } } = {}
local keepers: { { Beast: Beast.Beast, At: CFrame, Wave: number } } = {}
local rings: { { Part: BasePart, At: Vector3 } } = {}

function Lobby.spot(name: string): { any }
	for _, row in Data.Hub.props do
		if row[1] == name then
			return row
		end
	end
	return { name, 0, 0, 0, 0, 1 }
end

local function base(row: { any }): CFrame
	return CFrame.new(row[2], row[3], row[4]) * CFrame.Angles(0, math.rad(row[5]), 0)
end
Lobby.base = base

local function part(name: string, scale: number?): MeshPart
	local item = Models.clone(name, scale)
	item.Parent = folder
	return item
end

local function moving()
	local row = Lobby.spot("Windmill")
	for _, other in Data.Hub.props do
		if other[1] == "Windmill" and other[4] > 0 then
			row = other
		end
	end
	local mill, size = base(row), row[6]
	local hub = Models.Infos.Windmill_Sails
	table.insert(spin, { Part = part("Windmill_Sails", size), Step = function(t: number)
		return mill * CFrame.new(hub.pivot * size) * CFrame.Angles(0, 0, t * 0.6) * CFrame.new(hub.centre * size)
	end })
	local ferris = base(Lobby.spot("Ferris"))
	local axle = Models.Infos.Ferris_Wheel
	table.insert(spin, { Part = part("Ferris_Wheel"), Step = function(t: number)
		return ferris * CFrame.new(axle.pivot) * CFrame.Angles(0, 0, t * 0.2) * CFrame.new(axle.centre)
	end })
	local cabin = Models.Infos.Ferris_Cabin
	for index = 1, 8 do
		table.insert(spin, { Part = part("Ferris_Cabin"), Step = function(t: number)
			local a = t * 0.2 + (index - 1) * math.pi / 4
			return ferris * CFrame.new(axle.pivot + Vector3.new(math.cos(a), math.sin(a), 0) * 22.8) * CFrame.Angles(0, 0, math.sin(t * 1.3 + index) * 0.06) * CFrame.new(cabin.centre)
		end })
	end
	local gun = Lobby.spot("Cannon")
	local cannon, fat = base(gun), gun[6]
	local tube = Models.Infos.Cannon_Barrel
	table.insert(spin, { Part = part("Cannon_Barrel", fat), Step = function(t: number)
		return cannon * CFrame.new(tube.pivot * fat) * CFrame.Angles(0.55 + math.sin(t * 0.8) * 0.05, math.sin(t * 0.5) * 0.12, 0) * CFrame.new(tube.centre * fat)
	end })
	local air = Models.Infos.Balloon
	table.insert(spin, { Part = part("Balloon"), Step = function(t: number)
		return CFrame.new(34 + math.sin(t * 0.09) * 14, 60 + math.sin(t * 0.45) * 3, 250 + math.cos(t * 0.07) * 10) * CFrame.Angles(0, t * 0.07, math.sin(t * 0.4) * 0.03) * CFrame.new(air.centre)
	end })
end

type Air = { Image: string, Rate: number, Life: { number }, Speed: { number }, Size: { number }, Color: string, Clear: number, Fall: Vector3?, Spread: number?, Spin: number?, Light: number?, Drag: number? }

local function air(at: CFrame, size: Vector3, o: Air): ParticleEmitter
	local holder = Signs.spot(at, folder)
	holder.Size = size
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = Assets.Images[o.Image] or ""
	dust.Rate = o.Rate
	dust.Lifetime = NumberRange.new(o.Life[1], o.Life[2])
	dust.Speed = NumberRange.new(o.Speed[1], o.Speed[2])
	dust.SpreadAngle = Vector2.new(o.Spread or 20, o.Spread or 20)
	dust.Acceleration = o.Fall or Vector3.zero
	dust.Drag = o.Drag or 0
	dust.Rotation = NumberRange.new(0, 360)
	dust.RotSpeed = NumberRange.new(-(o.Spin or 20), o.Spin or 20)
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, o.Size[1]), NumberSequenceKeypoint.new(1, o.Size[2]) })
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, o.Clear), NumberSequenceKeypoint.new(0.7, o.Clear), NumberSequenceKeypoint.new(1, 1) })
	dust.LightEmission = o.Light or 0
	dust.LightInfluence = if o.Light then 0 else 0.8
	dust.Color = ColorSequence.new(Util.hex(o.Color))
	dust.Shape = Enum.ParticleEmitterShape.Box
	dust.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	dust.Parent = holder
	return dust
end

local function weather()
	local fall = Data.Hub.fall
	air(CFrame.new(fall.x, 0.4, fall.z - 3), Vector3.new(fall.w, 1, 4), { Image = "Puff", Rate = 16, Life = { 0.9, 1.5 }, Speed = { 4, 8 }, Size = { 2.2, 5.4 }, Color = "eafcff", Clear = 0.35, Spread = 35, Drag = 1 })
	air(CFrame.new(fall.x, fall.y / 2, fall.z - 1.6), Vector3.new(fall.w - 2, fall.y, 0.4), { Image = "Puff", Rate = 14, Life = { 0.7, 0.9 }, Speed = { 0, 1 }, Size = { 1.1, 2 }, Color = "ffffff", Clear = 0.45, Fall = Vector3.new(0, -46, 0) })
	for _, row in Data.Hub.props do
		local name = row[1]
		if name == "GiantTree" then
			air(CFrame.new(row[2], 34, row[4]), Vector3.new(52, 12, 46), { Image = "Leaf", Rate = 5, Life = { 7, 10 }, Speed = { 0.5, 1.5 }, Size = { 0.7, 0.7 }, Color = "ff9ed0", Clear = 0, Fall = Vector3.new(0.5, -0.9, 0.2), Spread = 180, Spin = 90, Drag = 0.3 })
		elseif name == "Lantern" then
			local lamp = base(row) * CFrame.new(0, 11, -3)
			local light = Instance.new("PointLight")
			light.Color = Util.hex("ffd58a")
			light.Range = 14
			light.Brightness = 0.7
			light.Shadows = false
			light.Parent = Signs.spot(lamp, folder)
		elseif string.sub(name, 1, 6) == "Portal" then
			local world = string.sub(name, 7)
			local color = "ffffff"
			for _, info in Worlds.List do
				if info.Name == world then
					color = info.Color
				end
			end
			air(base(row) * CFrame.new(0, 7.5, 0.5), Vector3.new(12, 13, 1), { Image = "Star", Rate = 7, Life = { 1.2, 2 }, Speed = { 1.5, 3.5 }, Size = { 0.9, 0.1 }, Color = color, Clear = 0, Light = 0.6, Spread = 60, Spin = 90 })
		end
	end
	air(CFrame.new(0, 16, 130), Vector3.new(260, 22, 240), { Image = "Glow", Rate = 9, Life = { 6, 9 }, Speed = { 0.4, 1.2 }, Size = { 0.35, 0.35 }, Color = "fff6c9", Clear = 0.25, Light = 0.8, Spread = 180 })
end

local function people()
	for _, row in { { "ShopGloves", "Gorilla" }, { "ShopTrade", "Penguin" } } do
		local place = base(Lobby.spot(row[1]))
		local beast = Beast.new(row[2], 1, folder, Fit.scale(row[2], 12, 10.4, 12))
		beast:face("Idle")
		table.insert(keepers, { Beast = beast, At = place * CFrame.new(0, 0.8, 1.4), Wave = 0 })
	end
end

local function title(at: Vector3, top: string, low: string, color: Color3)
	local gui = Signs.bill(at, 17, 5, 110, folder)
	local one = Signs.line(gui, 0, 0.56, color)
	one.Text = top
	local two = Signs.line(gui, 0.56, 0.4, Theme.White)
	two.Text = low
	return two
end

function Lobby.greet(index: number)
	local keeper = keepers[index]
	if keeper then
		keeper.Wave = 0.7
	end
end

Lobby.Cannon = nil :: TextLabel?

local voices: { Sound } = {}
local function noise(name: string, at: Vector3, loud: number, far: number, pitch: number?)
	local sound = Audio.place(name, at, loud, far, folder, pitch)
	if sound then
		table.insert(voices, sound)
	end
end

function Lobby.sound(on: boolean)
	for _, sound in voices do
		if on and not sound.IsPlaying then
			sound:Play()
		elseif not on and sound.IsPlaying then
			sound:Pause()
		end
	end
end

function Lobby.start()
	Veil.start(Workspace:WaitForChild("Hub"))
	moving()
	weather()
	people()
	title(Vector3.new(-47, 34.5, 34), "GLOVES", "Better grip and luck", Theme.Paint.Pink.Top)
	title(Vector3.new(47, 35.5, 34), "TRADER", "Sell your animals", Theme.Paint.Blue.Top)
	Lobby.Cannon = title(Vector3.new(129, 15.5, 36), "RIDE TOGETHER", "", Theme.Gold)
	for _, row in Data.Hub.props do
		if row[1] == "Ring" then
			table.insert(rings, { Part = Signs.spot(CFrame.new(row[2], row[3], row[4]), folder), At = Vector3.new(row[2], row[3] + 0.6, row[4]) })
		end
	end
	local fall = Data.Hub.fall
	noise("Water", Vector3.new(fall.x, 6, fall.z), 0.22, 95)
	noise("Birds", Vector3.new(-90, 30, 160), 0.9, 200, 0.94)
	noise("Birds", Vector3.new(90, 30, 90), 0.8, 200, 1.06)
end

local sparkle = 0
function Lobby.step(dt: number)
	clock += dt
	Veil.step(dt)
	for _, item in spin do
		Mover.put(item.Part, item.Step(clock))
	end
	for _, keeper in keepers do
		keeper.Wave = math.max(0, keeper.Wave - dt)
		keeper.Beast.Jump = math.sin(keeper.Wave / 0.7 * math.pi) * 1.4
		keeper.Beast:pose(keeper.At, 0, 0, 0, dt)
	end
	sparkle -= dt
	if sparkle < 0 then
		sparkle = 0.5
		for _, ring in rings do
			Fx.burst("Glow", ring.At + Vector3.new(math.random(-50, 50) / 10, 0, math.random(-50, 50) / 10), 1, "8ff0ff")
		end
	end
end

return Lobby
