--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Util = require(Shared.Util)
local Mover = require(script.Parent.Mover)

local Rope = {}
Rope.__index = Rope
local COUNT = 9
local away = CFrame.new(0, -4000, 0)

function Rope.new(parent: Instance)
	local parts = {}
	for index = 1, COUNT do
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.Massless = true
		part.Material = Enum.Material.Plastic
		part.TopSurface = Enum.SurfaceType.Studs
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Size = Vector3.new(1, 1, 1)
		part.CFrame = away
		part.Parent = parent
		parts[index] = part
	end
	return setmetatable({ Parts = parts, Long = 0, Thick = 1, Shown = false, Wave = 0, Tuft = 1, Tail = "" }, Rope)
end

export type Rope = typeof(Rope.new(workspace))

local TINTS: { [number]: { string } } = { [2] = { "ffd23c", "f0a51e" }, [3] = { "8fe8ff", "4fb6ee" }, [5] = { "ff8fc6", "fff6fb" }, [6] = { "3a2630", "ff7a1f" }, [7] = { "4b2fa8", "c08bff" }, [8] = { "7dff2a", "7a35c9" }, [9] = { "ffd21f", "2a3f9e" }, [10] = { "ffffff", "1c1e2e" }, [11] = { "160826", "a63dff" } }

function Rope.tint(name: string, variant: number): (Color3, Color3)
	local pair = TINTS[variant]
	if pair then
		return Util.hex(pair[1]), Util.hex(pair[2])
	end
	local info = Animals.ByName[name]
	return Util.hex(info.Tail[1]), Util.hex(info.Tail[2])
end

function Rope.dress(self: Rope, name: string, variant: number)
	local info = Animals.ByName[name]
	local a, b = Rope.tint(name, variant)
	for index, part in self.Parts do
		if variant == 4 then
			part.Color = Color3.fromHSV((index - 1) / COUNT, 0.62, 1)
		else
			part.Color = if index % 2 == 1 then a else b
		end
	end
	self.Thick = math.clamp(0.62 + info.Rope * 0.05, 0.85, 1.25)
	self.Long = 0
end

function Rope.draw(self: Rope, from: Vector3, to: Vector3, sag: number, dt: number, tuft: number?)
	self.Wave += dt * 14
	local gap = to - from
	local far = gap.Magnitude
	local long = math.sqrt(far * far + 7 * sag * sag) / COUNT + 0.42
	local knob = tuft or 1
	if math.abs(long - self.Long) > 0.12 or knob ~= self.Tuft then
		self.Long, self.Tuft = long, knob
		for index, part in self.Parts do
			local w = self.Thick * (1.12 - index * 0.045) * (if index == COUNT then knob else 1)
			part.Size = Vector3.new(w, w, long)
		end
	end
	local side = if far > 0.1 then gap.Unit:Cross(Vector3.yAxis) else Vector3.xAxis
	local function at(t: number): Vector3
		local bow = 4 * t * (1 - t)
		return from + gap * t + Vector3.new(0, -sag * bow, 0) + side * (math.sin(self.Wave - t * 7) * 0.24 * bow)
	end
	local before = at(0)
	for index, part in self.Parts do
		local after = at(index / COUNT)
		local mid = (before + after) / 2
		if (after - before).Magnitude > 0.01 then
			Mover.put(part, CFrame.lookAt(mid, after))
		end
		before = after
	end
	self.Shown = true
end

function Rope.hide(self: Rope)
	if self.Shown then
		self.Shown = false
		for _, part in self.Parts do
			Mover.put(part, away)
		end
	end
end

return Rope
