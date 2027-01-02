--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Assets = require(script.Parent.Assets)
local Low = require(script.Parent.Low)
local Mover = require(script.Parent.Mover)

local ROAD, CALM, SAFE = 0.45, 0.6, 18
local SLUGGISH = 1 / 34
local SMALL, SHORT, SLOW, CARRY, JUMP, NEAR = 0.55, 0.6, 0.75, 0.85, 30, 13
local HUGE = { Flare = true, Shock = true, Crescent = true, Swirl = true, Gust = true, Comet = true, Cloud = true, Geyser = true, Flame = true, Smoke = true }
local Fx = { Shake = 0, Kick = 0, Floor = 0, Road = false }

local holder = Instance.new("Part")
holder.Name = "Fx"
holder.Anchored = true
holder.CanCollide, holder.CanTouch, holder.CanQuery, holder.CastShadow = false, false, false, false
holder.Transparency = 1
holder.Size = Vector3.one
holder.CFrame = CFrame.new(0, 0, 0)
holder.Parent = Workspace

local pace = 1 / 60
local cart = holder:Clone()
cart.Name = "FxRoad"
cart.Parent = Workspace
local seen: Vector3? = nil

type Spec = { Image: string, Size: { number }, Life: { number }, Speed: { number }, Spread: number, Fall: number, Drag: number?, Spin: number?, Light: number?, Color: string?, Many: { string }?, Square: boolean?, Flat: boolean?, Flip: boolean?, Soft: boolean? }

local specs: { [string]: Spec } = {
	Dust = { Image = "Puff", Size = { 1.6, 4.2 }, Life = { 0.45, 0.85 }, Speed = { 6, 16 }, Spread = 55, Fall = -6, Drag = 3, Spin = 90, Color = "e9cf9a" },
	Ring = { Image = "Puff", Size = { 2, 5 }, Life = { 0.35, 0.6 }, Speed = { 18, 26 }, Spread = 180, Fall = 0, Drag = 4, Spin = 60, Color = "ffffff" },
	Star = { Image = "Star", Size = { 1.7, 0.2 }, Life = { 0.5, 0.9 }, Speed = { 14, 30 }, Spread = 180, Fall = -30, Drag = 2, Spin = 200, Light = 0.4, Color = "ffd84a" },
	Coin = { Image = "Star", Size = { 1.1, 0.1 }, Life = { 0.25, 0.45 }, Speed = { 8, 18 }, Spread = 180, Fall = -10, Spin = 200, Light = 0.5, Color = "ffe27a" },
	Heart = { Image = "Heart", Size = { 1.5, 0.4 }, Life = { 0.7, 1.1 }, Speed = { 8, 14 }, Spread = 60, Fall = 4, Drag = 2, Spin = 20, Color = "ffffff" },
	Steam = { Image = "Puff", Size = { 0.8, 2.6 }, Life = { 0.3, 0.55 }, Speed = { 12, 20 }, Spread = 35, Fall = 8, Drag = 3, Spin = 60, Color = "ffffff" },
	Sleep = { Image = "Zed", Size = { 0.7, 1.9 }, Life = { 1.8, 2.4 }, Speed = { 2, 3 }, Spread = 12, Fall = 0.6, Spin = 0, Color = "ffffff" },
	Dizzy = { Image = "Star", Size = { 0.9, 0.7 }, Life = { 0.8, 1.2 }, Speed = { 3, 5 }, Spread = 50, Fall = -3, Spin = 200, Light = 0.3, Color = "ffe27a" },
	Confetti = { Image = "Bit", Size = { 0.85, 0.7 }, Life = { 1.3, 2.3 }, Speed = { 16, 34 }, Spread = 70, Fall = -26, Drag = 2.6, Spin = 420, Color = "ffffff", Square = true, Many = { "ff5fa2", "ffd84a", "7be84a", "4ab8ff", "b97cff", "ff8a2a" } },
	Leaf = { Image = "Leaf", Size = { 0.9, 0.6 }, Life = { 0.8, 1.4 }, Speed = { 8, 18 }, Spread = 80, Fall = -9, Drag = 2, Spin = 260, Color = "6fcf4a" },
	Spark = { Image = "Glow", Size = { 1.6, 0.1 }, Life = { 0.2, 0.4 }, Speed = { 20, 40 }, Spread = 180, Fall = -20, Drag = 3, Light = 1, Color = "fff3b0" },
	Foam = { Image = "Puff", Size = { 7, 19 }, Life = { 0.7, 1.5 }, Speed = { 24, 78 }, Spread = 50, Fall = -34, Drag = 1.6, Spin = 50, Color = "e4f3ff" },
	Mist = { Image = "Puff", Size = { 1.6, 5 }, Life = { 0.5, 1 }, Speed = { 10, 30 }, Spread = 55, Fall = -30, Drag = 1.6, Spin = 50, Color = "e4f3ff" },
	Sky = { Image = "Star", Size = { 3.4, 0.2 }, Life = { 0.9, 1.8 }, Speed = { 12, 46 }, Spread = 180, Fall = -8, Drag = 1.8, Spin = 160, Light = 0.8, Color = "ffe27a" },
	Swirl = { Image = "rbxassetid://12402863039", Size = { 8, 46 }, Life = { 0.5, 0.8 }, Speed = { 0.02, 0.03 }, Spread = 0, Fall = 0, Spin = 260, Light = 0.8, Flat = true, Soft = true },
	Crescent = { Image = "rbxassetid://14322954718", Size = { 14, 92 }, Life = { 0.6, 1.1 }, Speed = { 0.02, 0.03 }, Spread = 40, Fall = 0, Spin = 190, Light = 0.7, Flat = true, Soft = true },
	Shock = { Image = "rbxassetid://87962185594365", Size = { 20, 84 }, Life = { 0.55, 0.6 }, Speed = { 0.02, 0.03 }, Spread = 0, Fall = 0, Light = 0.7, Flip = true },
	Flare = { Image = "rbxassetid://107202748597502", Size = { 60, 4 }, Life = { 0.22, 0.3 }, Speed = { 0.02, 0.03 }, Spread = 0, Fall = 0, Light = 1 },
	Twinkle = { Image = "rbxassetid://17062452122", Size = { 10, 1 }, Life = { 0.5, 1.2 }, Speed = { 18, 70 }, Spread = 180, Fall = 0, Drag = 3, Light = 1 },
	Geyser = { Image = "Puff", Size = { 34, 96 }, Life = { 1.1, 2.2 }, Speed = { 60, 210 }, Spread = 26, Fall = -90, Drag = 0.9, Spin = 40, Color = "cfe6ff" },
	Gust = { Image = "Nebula", Size = { 10, 46 }, Life = { 0.4, 0.8 }, Speed = { 60, 130 }, Spread = 90, Fall = 0, Drag = 1.6, Spin = 60, Light = 0.7, Soft = true },
	Cloud = { Image = "Nebula", Size = { 90, 240 }, Life = { 1.2, 2.2 }, Speed = { 10, 60 }, Spread = 180, Fall = 0, Drag = 0.8, Spin = 24, Light = 0.8, Soft = true },
	Comet = { Image = "rbxassetid://17062452122", Size = { 34, 3 }, Life = { 0.8, 1.8 }, Speed = { 50, 230 }, Spread = 180, Fall = -26, Drag = 1.1, Light = 1 },
	Flame = { Image = "Nebula", Size = { 9, 62 }, Life = { 0.55, 0.95 }, Speed = { 170, 300 }, Spread = 9, Fall = 26, Drag = 0.7, Spin = 120, Light = 1, Color = "ff8a2a", Soft = true },
	Blast = { Image = "Puff", Size = { 9, 30 }, Life = { 0.5, 1.1 }, Speed = { 80, 170 }, Spread = 16, Fall = -20, Drag = 1.2, Spin = 60, Color = "ffffff" },
	Smoke = { Image = "Puff", Size = { 12, 38 }, Life = { 0.9, 1.9 }, Speed = { 14, 44 }, Spread = 80, Fall = 6, Drag = 1.4, Spin = 40, Color = "e6c79a" },
	Ember = { Image = "Glow", Size = { 3.4, 0.4 }, Life = { 0.7, 1.6 }, Speed = { 30, 120 }, Spread = 180, Fall = -30, Drag = 1.2, Light = 1, Color = "ff8a2a" },
	Leaves = { Image = "Leaf", Size = { 5, 3.4 }, Life = { 0.8, 1.8 }, Speed = { 30, 110 }, Spread = 180, Fall = -40, Drag = 1.6, Spin = 300, Color = "4fb03a" },
	Hearts = { Light = 0.15, Image = "Heart", Size = { 7, 2 }, Life = { 0.8, 1.5 }, Speed = { 20, 70 }, Spread = 180, Fall = 10, Drag = 1.8, Spin = 40, Color = "ff8fc6" },
	Drip = { Image = "Ball", Size = { 0.42, 0.16 }, Life = { 0.3, 0.55 }, Speed = { 5, 10 }, Spread = 38, Fall = -26, Spin = 20, Light = 0.2, Color = "eafaff" },
	Bubbles = { Image = "Ball", Size = { 0.8, 2.6 }, Life = { 0.6, 1.3 }, Speed = { 10, 26 }, Spread = 60, Fall = 6, Drag = 2.4, Spin = 20, Light = 0.3, Color = "c8ff4a" },
	Glow = { Image = "Star", Size = { 0.9, 0.1 }, Life = { 0.6, 1.1 }, Speed = { 1, 4 }, Spread = 180, Fall = 2, Spin = 120, Light = 0.7, Color = "ffffff" },
}

type Emitter = { Spot: Attachment, Dust: ParticleEmitter }
local pools: { [string]: { Emitter } } = {}
local turn: { [string]: number } = {}

local function emitter(name: string, road: boolean): Emitter
	local spec = specs[name]
	local small, short, slow = if road then SMALL else 1, if road then SHORT else 1, if road then SLOW else 1
	local spot = Instance.new("Attachment")
	spot.Parent = if road then cart else holder
	local dust = Instance.new("ParticleEmitter")
	dust.Enabled = false
	dust.Rate = 0
	dust.LockedToPart = road
	dust.Texture = Assets.Images[spec.Image] or (if string.sub(spec.Image, 1, 5) == "rbxas" then spec.Image else "rbxasset://textures/particles/smoke_main.dds")
	dust.Lifetime = NumberRange.new(spec.Life[1] * short, spec.Life[2] * short)
	dust.Speed = NumberRange.new(spec.Speed[1] * slow, spec.Speed[2] * slow)
	dust.SpreadAngle = Vector2.new(spec.Spread, spec.Spread)
	dust.Acceleration = Vector3.new(0, spec.Fall, 0)
	dust.Drag = spec.Drag or 0
	dust.Rotation = NumberRange.new(-20, 20)
	dust.RotSpeed = NumberRange.new(-(spec.Spin or 0), spec.Spin or 0)
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, spec.Size[1] * 0.4 * small), NumberSequenceKeypoint.new(0.15, spec.Size[1] * small), NumberSequenceKeypoint.new(1, spec.Size[2] * small) })
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(if spec.Square then 0.85 else 0.6, if spec.Square then 0 else 0.15), NumberSequenceKeypoint.new(1, 1) })
	dust.LightEmission = spec.Light or 0
	dust.LightInfluence = if spec.Light then 0 else 0.6
	dust.Color = ColorSequence.new(Util.hex(spec.Color or "ffffff"))
	dust.EmissionDirection = Enum.NormalId.Top
	if spec.Flat then
		dust.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	end
	if spec.Flip then
		dust.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		dust.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	end
	if spec.Soft then
		dust.Rotation = NumberRange.new(-180, 180)
		dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0.1), NumberSequenceKeypoint.new(0.45, 0.45), NumberSequenceKeypoint.new(1, 1) })
	end
	dust.Parent = spot
	return { Spot = spot, Dust = dust }
end

function Fx.burst(name: string, at: Vector3, count: number, color: string?, way: Vector3?)
	local road = Fx.Road
	if road and (HUGE[name] or (at - (Workspace.CurrentCamera :: Camera).CFrame.Position).Magnitude < NEAR) then
		return
	end
	local spec = specs[name]
	if spec.Many and not color then
		for index, tone in spec.Many do
			specs[name .. index] = specs[name .. index] or { Image = spec.Image, Size = spec.Size, Life = spec.Life, Speed = spec.Speed, Spread = spec.Spread, Fall = spec.Fall, Drag = spec.Drag, Spin = spec.Spin, Color = tone, Square = spec.Square }
			Fx.burst(name .. index, at, math.ceil(count / #spec.Many))
		end
		return
	end
	local key = if road then name .. "~" else name
	local pool = pools[key]
	if not pool then
		pool = {}
		pools[key] = pool
		for index = 1, if road then 4 else 3 do
			pool[index] = emitter(name, road)
		end
	end
	local index = (turn[key] or 0) % #pool + 1
	turn[key] = index
	local item = pool[index]
	item.Spot.CFrame = if way then CFrame.lookAlong(Vector3.zero, way, if math.abs(way.Unit.Y) > 0.98 then Vector3.zAxis else Vector3.yAxis) * CFrame.Angles(-math.pi / 2, 0, 0) else CFrame.identity
	item.Spot.WorldPosition = at
	item.Dust.Color = ColorSequence.new(Util.hex(color or spec.Color or "ffffff"))
	item.Dust:Emit(math.ceil(count * (if road then ROAD else 1) * (if Low.On then 0.35 elseif pace > SLUGGISH then 0.5 else 1)))
end

function Fx.clear(at: Vector3): boolean
	return not Fx.Road or (at - (Workspace.CurrentCamera :: Camera).CFrame.Position).Magnitude > SAFE
end

type Chip = { Part: BasePart, At: Vector3, V: Vector3, Spin: Vector3, Rot: CFrame, Life: number }
local chips: { Chip } = {}
local spare: { BasePart } = {}
local away = CFrame.new(0, -4000, 0)

function Fx.debris(at: Vector3, colors: { string }, count: number, push: Vector3)
	for index = 1, count do
		if #chips > 60 then
			return
		end
		local part = table.remove(spare)
		if not part then
			local made = Instance.new("Part")
			made.Anchored = true
			made.CanCollide, made.CanTouch, made.CanQuery, made.CastShadow = false, false, false, false
			made.Material = Enum.Material.Plastic
			made.TopSurface = Enum.SurfaceType.Studs
			made.Parent = holder
			part = made
		end
		local item = part :: BasePart
		local size = math.random(7, 15) / (if Fx.Road then 17 else 10)
		local side = math.random(10, 26) * (if index % 2 == 0 then 1 else -1)
		item.Size = Vector3.new(size, size * 0.8, size)
		item.Color = Util.hex(colors[(index - 1) % #colors + 1])
		table.insert(chips, {
			Part = item,
			At = at + Vector3.new(math.random(-20, 20) / 10, math.random(5, 30) / 10, math.random(-10, 10) / 10),
			V = push + (if Fx.Road then Vector3.new(side, math.random(14, 30), math.random(-16, 0)) else Vector3.new(math.random(-26, 26), math.random(22, 52), math.random(-18, 18))),
			Spin = Vector3.new(math.random(-9, 9), math.random(-9, 9), math.random(-9, 9)),
			Rot = CFrame.new(),
			Life = if Fx.Road then 0.7 else 1.4,
		})
	end
end

function Fx.shake(amount: number)
	Fx.Shake = math.max(Fx.Shake, if Fx.Road then amount * CALM else amount)
end

local function follow()
	local eye = (Workspace.CurrentCamera :: Camera).CFrame.Position
	local last = seen
	seen = if Fx.Road then eye else nil
	if last and seen then
		local gap = (eye - last) * Vector3.new(1, 0, 1)
		if gap.Magnitude < JUMP then
			Mover.put(cart, cart.CFrame + gap * CARRY)
		end
	end
end

function Fx.step(dt: number)
	pace += (math.min(dt, 0.2) - pace) * math.min(dt, 0.2)
	follow()
	Fx.Shake = math.max(0, Fx.Shake - dt * 3.2)
	for index = #chips, 1, -1 do
		local chip = chips[index]
		chip.Life -= dt
		if chip.Life <= 0 then
			Mover.put(chip.Part, away)
			table.insert(spare, chip.Part)
			table.remove(chips, index)
		else
			chip.V -= Vector3.new(0, 110 * dt, 0)
			chip.At += chip.V * dt
			if chip.At.Y < Fx.Floor + 0.5 and chip.V.Y < 0 then
				chip.At = Vector3.new(chip.At.X, Fx.Floor + 0.5, chip.At.Z)
				chip.V = Vector3.new(chip.V.X * 0.6, -chip.V.Y * 0.4, chip.V.Z * 0.6)
			end
			chip.Rot *= CFrame.Angles(chip.Spin.X * dt, chip.Spin.Y * dt, chip.Spin.Z * dt)
			Mover.put(chip.Part, if Fx.clear(chip.At) then CFrame.new(chip.At) * chip.Rot else away)
		end
	end
end

return Fx
