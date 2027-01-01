--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sim = require(Shared.Sim)
local Worlds = require(Shared.Worlds)
local Fx = require(script.Parent.Fx)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)

local Hide = {}
type Spot = { Name: string, Part: MeshPart, At: CFrame, Shake: number, S: number, Clock: number }
local spots: { [Sim.Mount]: Spot } = {}

type Place = { Name: string, Scale: number, Bits: { string } }
local PLACES: { [string]: Place } = {
	Meadow = { Name = "Hay", Scale = 1.15, Bits = { "ffd84a", "e9b52e", "fff0a0" } },
	City = { Name = "Snackcart", Scale = 1, Bits = { "ff5a4d", "ffffff", "ffd23c" } },
	Savanna = { Name = "DryGrass", Scale = 1.6, Bits = { "e6c05a", "c99a3a", "f3dc8c" } },
	Jungle = { Name = "DarkFern", Scale = 1.5, Bits = { "2fae4a", "1c7a35", "7be36a" } },
	Reef = { Name = "TubeCoral", Scale = 1.1, Bits = { "ff7fb0", "8f7dff", "ffd0e6" } },
	Snow = { Name = "SnowRock", Scale = 1.1, Bits = { "ffffff", "d8f0ff", "a9d8ff" } },
	Dino = { Name = "DarkFern", Scale = 1.5, Bits = { "4a8f5a", "7f5cc0", "2c5c3a" } },
	Toy = { Name = "ToyBlock", Scale = 1.1, Bits = { "ff5a4d", "3fa0ff", "ffd23c" } },
	Moon = { Name = "MoonRock", Scale = 1.1, Bits = { "d5daea", "a9b0cc", "8f7dff" } },
	Myth = { Name = "ObUrn", Scale = 1, Bits = { "ff7a2a", "d9421c", "ffd23c" } },
	Story = { Name = "StoryBooks", Scale = 1, Bits = { "d8323c", "1f9f8c", "ffc93a" } },
	Rift = { Name = "RiftGeode", Scale = 0.9, Bits = { "35e8d0", "ff9be0", "7a5cff" } },
}
local COVER, BEHIND = 0.62, 420

function Hide.put(mount: Sim.Mount, at: CFrame)
	if spots[mount] then
		return
	end
	local place = PLACES[Worlds.List[mount.World].Name]
	local info = Models.Infos[place.Name]
	local scale = place.Scale * math.clamp(mount.Tall * COVER / math.max(info.size.Y * place.Scale, 1), 0.8, 1.7)
	local part = Models.take(place.Name, Workspace, scale)
	local base = at * CFrame.new(0, 0, mount.Rear * 0.5 + info.size.Z * scale * 0.5 + 0.6)
	part.CFrame = base * Models.offset(place.Name, scale)
	spots[mount] = { Name = place.Name, Part = part, At = base * Models.offset(place.Name, scale), Shake = 0, S = mount.S, Clock = math.random() * 3 }
end

function Hide.burst(mount: Sim.Mount)
	local spot = spots[mount]
	if spot then
		spot.Shake = 1
		Fx.debris(spot.At.Position + Vector3.new(0, 1.5, 0), PLACES[Worlds.List[mount.World].Name].Bits, 14, Vector3.new(0, 12, -6))
	end
end

function Hide.step(s: number, dt: number)
	for mount, spot in spots do
		if spot.S < s - 60 or spot.S > s + BEHIND then
			Models.give(spot.Name, spot.Part)
			spots[mount] = nil
			continue
		end
		spot.Clock += dt
		spot.Shake = math.max(0, spot.Shake - dt * 1.6)
		local rustle = if mount.Wait == 0 and spot.Clock % 1.5 < 0.35 then 0.35 else 0
		local power = math.max(spot.Shake, rustle)
		if power > 0 then
			Mover.put(spot.Part, spot.At * CFrame.Angles(math.sin(spot.Clock * 34) * 0.13 * power, 0, math.sin(spot.Clock * 41) * 0.16 * power))
		end
	end
end

function Hide.clear()
	for mount, spot in spots do
		Models.give(spot.Name, spot.Part)
		spots[mount] = nil
	end
end

return Hide
