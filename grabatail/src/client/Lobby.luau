--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.Data.World) :: any
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Assets = require(script.Parent.Assets)
local Low = require(script.Parent.Low)
local Beast = require(script.Parent.Beast)
local Fish = require(script.Parent.Fish)
local Fit = require(script.Parent.Fit)
local Fx = require(script.Parent.Fx)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Signs = require(script.Parent.Signs)
local Audio = require(script.Parent.Sound)
local Veil = require(script.Parent.Veil)
local Water = require(script.Parent.Water)
local Theme = require(script.Parent.UI.Theme)

local Lobby = {}
local me = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name = "Lobby"
folder.Parent = Workspace

local RIM = 24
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

local GUN = Lobby.spot("Cannon")
local ARMED = GUN[6] > 0 and GUN[4] ~= 0
Lobby.Load, Lobby.Kick = 0, 0
local calm = 1

function Lobby.barrel(): CFrame
	local back = math.sin(math.clamp(1 - Lobby.Kick, 0, 1) ^ 0.4 * math.pi) * (if Lobby.Kick > 0 then 4.5 else 0)
	return base(GUN) * CFrame.new(Models.Infos.Cannon_Barrel.pivot * GUN[6]) * CFrame.Angles(0.55 + math.sin(clock * 0.8) * 0.05 * calm, math.sin(clock * 0.5) * 0.12 * calm, 0) * CFrame.new(0, 0, back + Lobby.Load * 1.2)
end

function Lobby.mouth(): CFrame
	return Lobby.barrel() * CFrame.new(0, 0, -17 * GUN[6])
end

local function part(name: string, scale: number?): MeshPart
	local item = Models.clone(name, scale)
	item.Parent = folder
	return item
end

local CROWN = 0.8
local function moving()
	local row = Lobby.spot("Windmill")
	local mill, size = base(row), row[6]
	local hub = Models.Infos.Windmill_Sails
	table.insert(spin, { Part = part("Windmill_Sails", size), Step = function(t: number)
		return mill * CFrame.new(hub.pivot * size) * CFrame.Angles(0, 0, t * 0.6) * CFrame.new(hub.centre * size)
	end })
	local wheel = Lobby.spot("Ferris")
	local ferris, big = base(wheel), wheel[6]
	local axle = Models.Infos.Ferris_Wheel
	table.insert(spin, { Part = part("Ferris_Wheel", big), Step = function(t: number)
		return ferris * CFrame.new(axle.pivot * big) * CFrame.Angles(0, 0, t * 0.2) * CFrame.new(axle.centre * big)
	end })
	for index = 1, 8 do
		local name = "Ferris_Cabin" .. (index - 1) % 4 + 1
		local cabin = Models.Infos[name]
		table.insert(spin, { Part = part(name, big), Step = function(t: number)
			local a = t * 0.2 + (index - 1) * math.pi / 4
			return ferris * CFrame.new((axle.pivot + Vector3.new(math.cos(a), math.sin(a), 0) * RIM) * big) * CFrame.Angles(0, 0, math.sin(t * 1.3 + index) * 0.05) * CFrame.new(cabin.centre * big)
		end })
	end
	if ARMED then
		table.insert(spin, { Part = part("Cannon_Barrel", GUN[6]), Step = function()
			return Lobby.barrel() * CFrame.new(Models.Infos.Cannon_Barrel.centre * GUN[6])
		end })
	end
	for index, name in { "TopHand", "TopCoin" } do
		local shop = Lobby.spot(if index == 1 then "ShopGloves" else "ShopTrade")
		local k = shop[6]
		local top, middle = base(shop) * CFrame.new(Vector3.new(0, 30.5, -5) * k), CFrame.new(Models.Infos[name].centre * k * CROWN)
		table.insert(spin, { Part = part(name, k * CROWN), Step = function(t: number)
			return if index == 1 then top * CFrame.Angles(0, 0, math.sin(t * 2.2) * 0.14) * middle else top * CFrame.Angles(0, t * 0.9, 0) * middle
		end })
	end
	local air = Models.Infos.Balloon
	table.insert(spin, { Part = part("Balloon", 0.8), Step = function(t: number)
		return CFrame.new(34 + math.sin(t * 0.09) * 14, 68 + math.sin(t * 0.45) * 3, 226 + math.cos(t * 0.07) * 8) * CFrame.Angles(0, t * 0.07, math.sin(t * 0.4) * 0.03) * CFrame.new(air.centre * 0.8)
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
	Low.watch(function(on)
		dust.Enabled = not on
	end)
	return dust
end

local function weather()
	local fall = Data.Hub.fall
	air(CFrame.new(fall.x, 1.5, fall.z - 4), Vector3.new(fall.w + 3, 1, 4), { Image = "Bit", Rate = 14, Life = { 0.7, 1.2 }, Speed = { 5, 10 }, Size = { 0.6, 0.35 }, Color = "ffffff", Clear = 0, Spread = 34, Fall = Vector3.new(0, -16, 0), Spin = 160 })
	air(CFrame.new(fall.x, 2, fall.z - 5), Vector3.new(fall.w + 4, 2, 5), { Image = "Puff", Rate = 5, Life = { 1.8, 2.8 }, Speed = { 1, 2.5 }, Size = { 3, 7 }, Color = "e6f8ff", Clear = 0.72, Spread = 30, Drag = 0.6 })
	for _, row in Data.Hub.props do
		local name, scale = row[1], row[6]
		if name == "GiantTree" then
			air(CFrame.new(row[2], row[3] + 34 * scale, row[4]), Vector3.new(52, 12, 46) * scale, { Image = "Leaf", Rate = 5, Life = { 7, 10 }, Speed = { 0.5, 1.5 }, Size = { 0.7, 0.7 }, Color = "ff9ed0", Clear = 0, Fall = Vector3.new(0.5, -0.9, 0.2), Spread = 180, Spin = 90, Drag = 0.3 })
		elseif name == "Lantern" then
			local lamp = base(row) * CFrame.new(Vector3.new(0, 11, -3) * scale)
			local light = Instance.new("PointLight")
			light.Color = Util.hex("ffd58a")
			light.Range = 11
			light.Brightness = 0.7
			light.Shadows = false
			light.Parent = Signs.spot(lamp, folder)
			Low.watch(function(on)
				light.Enabled = not on
			end)
		elseif string.sub(name, 1, 6) == "Portal" then
			local world = string.sub(name, 7)
			local color = "ffffff"
			for _, info in Worlds.List do
				if info.Name == world then
					color = info.Color
				end
			end
			air(base(row) * CFrame.new(Vector3.new(0, 7.5, 0.5) * scale), Vector3.new(12, 13, 1) * scale, { Image = "Star", Rate = 7, Life = { 1.2, 2 }, Speed = { 1.5, 3.5 }, Size = { 0.9, 0.1 }, Color = color, Clear = 0, Light = 0.6, Spread = 60, Spin = 90 })
		end
	end
	air(CFrame.new(0, 12, 100), Vector3.new(424, 18, 180), { Image = "Glow", Rate = 9, Life = { 6, 9 }, Speed = { 0.4, 1.2 }, Size = { 0.35, 0.35 }, Color = "fff6c9", Clear = 0.25, Light = 0.8, Spread = 180 })
end

local function people()
	for _, row in { { "ShopGloves", "Gorilla" }, { "ShopTrade", "Penguin" } } do
		local shop = Lobby.spot(row[1])
		local place, k = base(shop), shop[6]
		local beast = Beast.new(row[2], 1, folder, Fit.scale(row[2], 12 * k, 10.4 * k, 12 * k))
		beast:face("Idle")
		table.insert(keepers, { Beast = beast, At = place * CFrame.new(0, k, 1.4 * k), Wave = 0 })
	end
end

local function title(name: string, high: number, top: string, low: string, color: Color3)
	local row = Lobby.spot(name)
	local gui = Signs.bill(base(row) * Vector3.new(0, high * row[6], -4 * row[6]), 11, 3.2, 76, folder, nil, 50)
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
	Water.start(folder)
	Fish.start(folder)
	people()
	if ARMED then
		Lobby.Cannon = title("Cannon", 16, "Ride Together", "", Theme.Gold)
	end
	for _, row in Data.Hub.props do
		if row[1] == "Zone" then
			table.insert(rings, { Part = Signs.spot(CFrame.new(row[2], row[3], row[4]), folder), At = Vector3.new(row[2], row[3] + 0.6, row[4]) })
		end
	end
	local fall = Data.Hub.fall
	noise("Water", Vector3.new(fall.x, 5, fall.z), 0.42, 120)
	for _, x in { -170, -80, 80, 170 } do
		noise("Water", Vector3.new(x, 0, Data.Hub.creek.z), 0.16, 46, 1.3)
	end
	noise("Birds", Vector3.new(-110, 30, 180), 0.9, 230, 0.94)
	noise("Birds", Vector3.new(110, 30, 110), 0.8, 230, 1.06)
end

local sparkle = 0
local tick = 0
function Lobby.step(dt: number)
	clock += dt
	Veil.step(dt)
	Lobby.Kick = math.max(0, Lobby.Kick - dt * 1.7)
	calm = Util.approach(calm, if Lobby.Load > 0 or Lobby.Kick > 0 then 0 else 1, 5, dt)
	tick = (tick + 1) % 3
	for _, item in if Low.On and tick > 0 then {} else spin do
		Mover.put(item.Part, item.Step(clock))
	end
	if not Low.On then
		Water.step(dt)
	end
	Fish.step(dt)
	local body = if me.Character then me.Character.PrimaryPart else nil
	local who = if body then body.CFrame.Position else nil
	for _, keeper in keepers do
		keeper.Wave = math.max(0, keeper.Wave - dt)
		keeper.Beast.Jump = math.sin(keeper.Wave / 0.7 * math.pi) * 1.4
		local side = 0
		if who then
			local at = keeper.At:PointToObjectSpace(who)
			if at.Magnitude < 34 and at.Z < 0 then
				side = math.clamp(math.atan2(-at.X, -at.Z), -0.75, 0.75)
			end
		end
		keeper.Beast.Look = Util.approach(keeper.Beast.Look, side, 5, dt)
		keeper.Beast:pose(keeper.At, 0, 0, 0, dt)
	end
	sparkle -= dt
	if sparkle < 0 and not Low.On then
		sparkle = 0.5
		for _, ring in rings do
			Fx.burst("Glow", ring.At + Vector3.new(math.random(-70, 70) / 10, 0, math.random(-40, 40) / 10), 1, "ffffff")
		end
	end
end

return Lobby
