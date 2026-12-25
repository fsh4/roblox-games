--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Fx = require(script.Parent.Fx)
local Mover = require(script.Parent.Mover)

export type Jet = { At: Vector3, Count: number, Size: number, Up: number, Out: number, Push: Vector3?, Colors: { string }, Floor: number?, Life: number?, Wide: number? }
type Brick = { Part: Part, At: Vector3, V: Vector3, Rot: CFrame, Spin: Vector3, T: number, Life: number, Size: number, Floor: number }

local Spray = {}
local MOST, ROAD = 110, 0.5
local GRAVITY = 88
local away = CFrame.new(0, -4000, 0)
local live: { Brick } = {}
local spare: { Part } = {}
local rng = Random.new()

local folder = Instance.new("Folder")
folder.Name = "Spray"
folder.Parent = Workspace

local function brick(): Part
	local old = table.remove(spare)
	if old then
		return old
	end
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Studs
	part.Parent = folder
	return part
end

function Spray.burst(jet: Jet)
	for index = 1, if Fx.Road then math.ceil(jet.Count * ROAD) else jet.Count do
		if #live >= MOST then
			return
		end
		local part = brick()
		local size = jet.Size * rng:NextNumber(0.55, 1.35)
		local angle, far = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber())
		local side = Vector3.new(math.cos(angle), 0, math.sin(angle))
		part.Color = Util.hex(jet.Colors[(index - 1) % #jet.Colors + 1])
		part.Size = Vector3.new(size, size * 0.8, size)
		table.insert(live, {
			Part = part,
			At = jet.At + side * far * (jet.Wide or 1),
			V = side * jet.Out * (0.35 + far * 0.65) + Vector3.new(0, jet.Up * rng:NextNumber(0.35, 1.05) * (1.15 - far * 0.4), 0) + (jet.Push or Vector3.zero),
			Rot = CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0),
			Spin = Vector3.new(rng:NextNumber(-7, 7), rng:NextNumber(-7, 7), rng:NextNumber(-7, 7)),
			T = 0,
			Life = (jet.Life or 1.6) * rng:NextNumber(0.7, 1.15),
			Size = size,
			Floor = jet.Floor or -1e5,
		})
	end
end

local function drop(index: number)
	local item = live[index]
	Mover.put(item.Part, away)
	table.insert(spare, item.Part)
	live[index] = live[#live]
	live[#live] = nil
end

function Spray.step(dt: number)
	for index = #live, 1, -1 do
		local item = live[index]
		item.T += dt
		item.V -= Vector3.new(0, GRAVITY * dt, 0)
		item.At += item.V * dt
		if item.T >= item.Life or (item.At.Y < item.Floor - item.Size and item.V.Y < 0) then
			drop(index)
		else
			item.Rot *= CFrame.Angles(item.Spin.X * dt, item.Spin.Y * dt, item.Spin.Z * dt)
			Mover.put(item.Part, if Fx.clear(item.At) then CFrame.new(item.At) * item.Rot else away)
		end
	end
end

function Spray.clear()
	for index = #live, 1, -1 do
		drop(index)
	end
end

return Spray
