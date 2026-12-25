--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Rarity = require(Shared.Rarity)
local Sim = require(Shared.Sim)
local Audio = require(script.Parent.Sound)
local Beast = require(script.Parent.Beast)
local Flair = require(script.Parent.Flair)
local Fx = require(script.Parent.Fx)

local Dive = { On = false, Rate = 0.32 }
local TIME, REST, LEAST = 1.15, 14, 5
local goal: Sim.Mount? = nil
local color = "ffffff"
local left, rest, beat = 0, 0, 0

local function special(mount: Sim.Mount): boolean
	if mount.Variant > 1 then
		return Animals.rush(mount.Name, mount.Variant) > 0
	end
	return mount.Info.Rarity >= LEAST
end

function Dive.start(self: Sim.Sim, mount: Sim.Mount): boolean
	if self.Luck.First or os.clock() < rest or not special(mount) then
		return false
	end
	color = if mount.Variant > 1 then Animals.Variants[mount.Variant].Color else Rarity.List[mount.Info.Rarity].Top
	goal, left, beat = mount, TIME, 0
	Dive.On = true
	rest = os.clock() + REST
	Audio.muffle(0.7, 0.12)
	Audio.play("Riser", 1.25, 0.8)
	Audio.play("Deep", 1.1, 0.7)
	return true
end

function Dive.look(aim: Vector3, herd: { [Sim.Mount]: Beast.Beast }): Vector3
	local mount = if Dive.On then goal else nil
	local beast = if mount then herd[mount] else nil
	return if beast then aim:Lerp(beast.Core.Position, 0.55) else aim
end

function Dive.stop()
	if Dive.On then
		Dive.On = false
		Audio.muffle(0, 0.2)
	end
	goal = nil
end

function Dive.step(self: Sim.Sim, herd: { [Sim.Mount]: Beast.Beast }, dt: number): boolean
	left -= dt
	beat -= dt
	local mount = goal
	local beast = if mount then herd[mount] else nil
	if beast and beat <= 0 then
		beat = 0.16
		local at = beast.Core.Position
		Fx.burst("Star", at + Vector3.new(0, beast.Tall * 0.3, 0), 3, color)
		Fx.burst("Glow", beast.Tail.Position, 2, color)
	end
	if left <= 0 or self.Phase ~= "Leap" then
		Dive.On = false
		Audio.muffle(0, 0.25)
		return true
	end
	return false
end

function Dive.land(self: Sim.Sim, mount: Sim.Mount, here: Vector3, floor: CFrame): boolean
	local hit = goal == mount
	goal = nil
	if hit then
		Dive.stop()
		Audio.play("Stars", 1.05, 0.9)
		Flair.wave(floor, color, 46, 0.7)
		Fx.burst("Star", here + Vector3.new(0, 2, 0), 22, color)
		Fx.burst("Spark", here, 16, color)
	end
	return hit
end

return Dive
