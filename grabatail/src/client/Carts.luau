--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Road = require(Shared.Road)
local Util = require(Shared.Util)
local Beast = require(script.Parent.Beast)
local Fit = require(script.Parent.Fit)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)

export type Load = { K: number, Name: string, Variant: number }
type Car = { Load: Load, Part: MeshPart, Rope: Part, Beast: Beast.Beast, From: Vector3?, T: number, Roll: number, At: Vector3 }

local Carts = {}
Carts.__index = Carts

local SIZE = 0.62
local FLOOR, LONG, GAP, HITCH = 2.5 * SIZE, 10 * SIZE, 1.5, 1.7 * SIZE
local JUMP = 0.5
local away = CFrame.new(0, -4000, 0)

function Carts.new(parent: Instance)
	return setmetatable({ Parent = parent, List = {} :: { Car }, Clock = 0 }, Carts)
end

export type Carts = typeof(Carts.new(workspace))

local function build(self: Carts, load: Load, from: Vector3?): Car
	local rope = Instance.new("Part")
	rope.Anchored = true
	rope.CanCollide, rope.CanTouch, rope.CanQuery, rope.CastShadow = false, false, false, false
	rope.Material = Enum.Material.Plastic
	rope.Color = Util.hex("e2b06a")
	rope.Size = Vector3.new(0.32, 0.32, GAP)
	rope.CFrame = away
	rope.Parent = self.Parent
	local beast = Beast.new(load.Name, load.Variant, self.Parent, Fit.scale(load.Name, LONG * 0.8, 5.2, 9 * SIZE * 0.72))
	beast.Stroll = true
	beast:face("Idle")
	return { Load = load, Part = Models.take("Trolley", self.Parent, SIZE), Rope = rope, Beast = beast, From = from, T = 0, Roll = 0, At = Vector3.zero }
end

local function drop(car: Car)
	Models.give("Trolley", car.Part)
	car.Rope:Destroy()
	car.Beast:free()
end

function Carts.set(self: Carts, loads: { Load }, from: Vector3?)
	local list = self.List
	for index = #list, 1, -1 do
		local kept = false
		for _, load in loads do
			if load.K == list[index].Load.K and load.Name == list[index].Load.Name and load.Variant == list[index].Load.Variant then
				kept = true
			end
		end
		if not kept then
			drop(table.remove(list, index) :: Car)
		end
	end
	for index, load in loads do
		if index > #list then
			table.insert(list, build(self, load, from))
		end
	end
end

function Carts.step(self: Carts, road: Road.Road, place: (number) -> (Vector3, Vector3), hook: Vector3, speed: number, dt: number): number
	self.Clock += dt
	local far = 0
	for index, car in self.List do
		far += GAP + LONG / 2
		local at, dir = place(far)
		far += LONG / 2
		local ground = road:point(-at.Z, 0).Y
		local lift = math.max(0, at.Y - ground - 0.3)
		local bump = math.abs(math.sin(self.Clock * 9 - index)) * math.min(speed / 90, 1) * 0.22
		local spot = Vector3.new(at.X, ground + lift + bump, at.Z)
		car.At = spot
		local lean = math.sin(self.Clock * 6 - index * 1.1) * math.min(speed / 90, 1) * 0.05
		local frame = CFrame.lookAlong(spot, Vector3.new(dir.X, dir.Y * 0.4, math.min(dir.Z, -0.2)).Unit) * CFrame.Angles(0, 0, lean)
		Mover.put(car.Part, frame * Models.offset("Trolley", SIZE))
		local front = frame * Vector3.new(0, HITCH, -LONG / 2)
		local gap = front - hook
		if gap.Magnitude > 0.05 then
			local long = math.floor(gap.Magnitude * 4 + 0.5) / 4
			if math.abs(car.Rope.Size.Z - long) > 0.2 then
				car.Rope.Size = Vector3.new(0.32, 0.32, long)
			end
			Mover.put(car.Rope, CFrame.lookAt((front + hook) / 2, front))
		end
		hook = frame * Vector3.new(0, HITCH, LONG / 2)
		car.T += dt
		local seat = frame * CFrame.new(0, FLOOR, 0)
		local from = car.From
		if from and car.T < JUMP then
			local k = car.T / JUMP
			local here = from:Lerp(seat.Position, k) + Vector3.new(0, math.sin(k * math.pi) * 7, 0)
			car.Beast:pose(CFrame.new(here) * seat.Rotation * CFrame.Angles(k * math.pi * 2, 0, 0), 0, 0, 0, dt)
		else
			local land = car.T - JUMP
			car.Beast.Jump = if land < 0.35 then math.sin(land / 0.35 * math.pi) * 0.9 else math.max(0, math.sin(self.Clock * 9 - index)) * math.min(speed / 90, 1) * 0.3
			car.Beast:pose(seat, 0, 0, 0, dt)
		end
	end
	return far
end

function Carts.free(self: Carts)
	for _, car in self.List do
		drop(car)
	end
	table.clear(self.List)
end

return Carts
