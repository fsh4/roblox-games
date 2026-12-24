--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Giant = require(script.Parent.Giant)
local Mover = require(script.Parent.Mover)

local Constellation = {}
Constellation.__index = Constellation

type Star = { Key: string, At: Vector3, Size: number, When: number }
local STARS: { Star } = {
	{ Key = "Fluke", At = Vector3.new(0, 5, 108), Size = 3.4, When = 0 },
	{ Key = "Fluke", At = Vector3.new(34, 5, 120), Size = 2.6, When = 0.08 },
	{ Key = "Fluke", At = Vector3.new(-34, 5, 120), Size = 2.6, When = 0.08 },
	{ Key = "TailB", At = Vector3.new(0, 9.4, 86), Size = 2, When = 0.14 },
	{ Key = "TailB", At = Vector3.new(0, -2.4, 86), Size = 1.6, When = 0.17 },
	{ Key = "TailA", At = Vector3.new(0, 11.4, 64), Size = 2, When = 0.24 },
	{ Key = "TailA", At = Vector3.new(0, -6.8, 62), Size = 2, When = 0.27 },
	{ Key = "Waist", At = Vector3.new(0, 29, 41), Size = 3, When = 0.36 },
	{ Key = "Waist", At = Vector3.new(0, -14.6, 34), Size = 2, When = 0.38 },
	{ Key = "Body", At = Vector3.new(0, 20, 14), Size = 2.2, When = 0.46 },
	{ Key = "Body", At = Vector3.new(0, -19.6, 10), Size = 2.2, When = 0.49 },
	{ Key = "Body", At = Vector3.new(0, 21, -12), Size = 2.4, When = 0.56 },
	{ Key = "Body", At = Vector3.new(0, -20.6, -12), Size = 2, When = 0.58 },
	{ Key = "FinR", At = Vector3.new(18, -6, -10), Size = 2.4, When = 0.6 },
	{ Key = "FinR", At = Vector3.new(41, -9, 2), Size = 2, When = 0.66 },
	{ Key = "TipR", At = Vector3.new(62, -11, 20), Size = 3, When = 0.72 },
	{ Key = "Head", At = Vector3.new(0, 20.4, -36), Size = 2.4, When = 0.68 },
	{ Key = "Jaw", At = Vector3.new(0, -17, -38), Size = 2, When = 0.7 },
	{ Key = "Head", At = Vector3.new(0, 15, -58), Size = 2, When = 0.78 },
	{ Key = "Jaw", At = Vector3.new(0, -11, -58), Size = 2, When = 0.8 },
	{ Key = "Head", At = Vector3.new(0, 4, -72), Size = 3, When = 0.88 },
	{ Key = "EyeR", At = Vector3.new(21, 3, -44), Size = 4.4, When = 0.96 },
}
local LINES = {
	{ 1, 2 }, { 1, 3 }, { 1, 4 }, { 1, 5 }, { 4, 6 }, { 5, 7 }, { 6, 8 }, { 7, 9 }, { 8, 10 }, { 9, 11 }, { 10, 12 }, { 11, 13 }, { 6, 9 }, { 10, 14 }, { 13, 14 }, { 14, 15 }, { 15, 16 }, { 12, 17 }, { 13, 18 }, { 17, 19 }, { 18, 20 }, { 19, 21 }, { 20, 21 }, { 17, 22 }, { 21, 22 },
}
local away = CFrame.new(0, -4000, 0)
local WHITE = Color3.new(1, 1, 1)

local function neon(shape: Enum.PartType, parent: Instance): Part
	local part = Instance.new("Part")
	part.Shape = shape
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Material = Enum.Material.Neon
	part.CFrame = away
	part.Parent = parent
	return part
end

function Constellation.new(color: string)
	local folder = Instance.new("Folder")
	folder.Name = "Constellation"
	folder.Parent = Workspace
	local stars, lines = {}, {}
	local tone = Util.hex(color)
	for index, star in STARS do
		local part = neon(Enum.PartType.Ball, folder)
		part.Color = if index % 3 == 0 then tone:Lerp(WHITE, 0.3) else WHITE
		stars[index] = part
	end
	for index in LINES do
		local part = neon(Enum.PartType.Block, folder)
		part.Color = tone:Lerp(WHITE, 0.35)
		lines[index] = part
	end
	return setmetatable({ Folder = folder, Stars = stars, Lines = lines, Lit = 0 }, Constellation)
end

export type Constellation = typeof(Constellation.new("ffffff"))

function Constellation.step(self: Constellation, giant: Giant.Giant, k: number, web: number, glow: number): number
	local spots: { Vector3 } = {}
	local fresh = 0
	local lit = 0
	for index, star in STARS do
		spots[index] = giant:spot(star.Key, star.At)
		local age = (k - star.When) / 0.1
		if age > 0 then
			lit += 1
			local pop = if age < 1 then 0.3 + age * 1.5 else 1 + 0.8 * math.max(0, 1 - (age - 1) / 1.6)
			local size = math.max(0.05, star.Size * giant.Scale * pop * glow * 1.2)
			self.Stars[index].Size = Vector3.one * size
		end
		Mover.put(self.Stars[index], if age > 0 and glow > (if star.Key == "EyeR" then 0.9 else 0.02) then CFrame.new(spots[index]) else away)
	end
	if lit > self.Lit then
		fresh = lit
	end
	self.Lit = lit
	for index, pair in LINES do
		local from, to = STARS[pair[1]], STARS[pair[2]]
		local late = math.max(from.When, to.When)
		local grown = math.clamp((k - late + 0.06) / 0.14, 0, 1)
		local a, b = spots[pair[1]], spots[pair[2]]
		if to.When < from.When then
			a, b = b, a
		end
		local gap = b - a
		if grown > 0 and web > 0.02 and gap.Magnitude > 0.1 then
			local long = gap.Magnitude * grown
			local thick = 0.9 * giant.Scale * web
			self.Lines[index].Size = Vector3.new(thick, thick, long)
			Mover.put(self.Lines[index], CFrame.lookAlong(a + gap.Unit * long / 2, gap, if math.abs(gap.Unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis))
		else
			Mover.put(self.Lines[index], away)
		end
	end
	return fresh
end

function Constellation.spot(giant: Giant.Giant, index: number): Vector3
	return giant:spot(STARS[index].Key, STARS[index].At)
end

function Constellation.free(self: Constellation)
	self.Folder:Destroy()
end

return Constellation
