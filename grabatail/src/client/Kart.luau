--!strict
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Shade = require(script.Parent.Shade)

local Kart = {}
Kart.__index = Kart
local SCALE = 0.88
local WHEELS = { "RaceKart_WheelFR", "RaceKart_WheelFL", "RaceKart_WheelBR", "RaceKart_WheelBL" }
Kart.Nose = CFrame.new(0, 1.15, -4.2)
Kart.Seat = CFrame.new(0, 0.95, 1.15)
Kart.Grip = CFrame.new(0, 2.3, -0.5)
Kart.Back = { CFrame.new(2.4, 0.3, 2.9), CFrame.new(-2.4, 0.3, 2.9) }
Kart.Pipe = CFrame.new(0, 1.9, 4.2)

function Kart.new(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Kart"
	local wheels: { MeshPart } = {}
	local function piece(name: string): MeshPart
		local part = Models.clone(name, SCALE)
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.Parent = folder
		return part
	end
	local body = piece("RaceKart")
	for index, name in WHEELS do
		wheels[index] = piece(name)
	end
	folder.Parent = parent
	return setmetatable({ Body = body, Wheels = wheels, Spin = 0, Steer = 0, At = CFrame.new(), Shade = Shade.new(6.6, 9.4, folder) }, Kart)
end

export type Kart = typeof(Kart.new(workspace))

function Kart.put(self: Kart, at: CFrame, floor: CFrame, speed: number, steer: number, dt: number)
	self.At = at
	self.Spin = (self.Spin + speed * dt / 1.1) % (math.pi * 2)
	self.Steer += (steer - self.Steer) * math.min(1, dt * 12)
	Mover.put(self.Body, at * Models.offset("RaceKart", SCALE))
	for index, wheel in self.Wheels do
		local info = Models.Infos[WHEELS[index]]
		local turn = if index <= 2 then CFrame.Angles(0, -self.Steer * 0.42, 0) else CFrame.new()
		Mover.put(wheel, at * CFrame.new(info.pivot * SCALE) * turn * CFrame.Angles(-self.Spin, 0, 0) * CFrame.new(info.centre * SCALE))
	end
	Mover.put(self.Shade.Part, floor * CFrame.new(0, 0.09, 0))
end

return Kart
