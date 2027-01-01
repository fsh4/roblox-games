--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.Data.World) :: any
local Util = require(Shared.Util)
local Assets = require(script.Parent.Assets)
local Mover = require(script.Parent.Mover)

local Water = {}
Water.Tones = { Meadow = "2aa8ff", City = "3aa8f0", Reef = "1267d8", Toy = "ff6fb0", Myth = "27c7b4", Rift = "35d8e8", Story = "e0489a", Savanna = "22bfc4", Jungle = "0fb39a", Snow = "3cc8f5", Dino = "ff6a10", Moon = "8a4cff" } :: { [string]: string }

local LEVEL = -0.7
local rng = Random.new(7)
local clock = 0
type Bit = { Part: BasePart, Step: (number) -> CFrame }
local bits: { Bit } = {}
local sheets: { [Texture]: number } = {}

local function block(size: Vector3, at: Vector3, color: string, parent: Instance): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Size = size
	part.CFrame = CFrame.new(at)
	part.Color = Util.hex(color)
	part.Parent = parent
	return part
end

function Water.ripple(part: BasePart, tint: string?)
	local sheet = Instance.new("Texture")
	sheet.Face = Enum.NormalId.Top
	sheet.Texture = Assets.Images.Flow or ""
	sheet.StudsPerTileU, sheet.StudsPerTileV = 26, 26
	sheet.Transparency = 0.35
	if tint then
		sheet.Color3 = Util.hex(tint)
	end
	sheet.Parent = part
	sheets[sheet] = rng:NextNumber(1.4, 2.4)
end

local function falling(fall: any, parent: Instance)
	local lip = fall.y - 0.8
	local high = lip - LEVEL + 1.2
	block(Vector3.new(fall.w, 1, 28), Vector3.new(fall.x, lip - 0.5, fall.z + 13), "2aa8ff", parent)
	for index, row in Data.Hub.strips do
		local x, wide, out, color = fall.x + row[1], row[2], row[3], row[4]
		block(Vector3.new(wide, high, 1), Vector3.new(x, lip - high / 2 + 0.05, fall.z - out), color, parent)
		local speed = 15 + index % 3 * 3
		for k = 1, 3 do
			local long, thin = rng:NextNumber(2.2, 4.6), wide * rng:NextNumber(0.3, 0.55)
			local streak = block(Vector3.new(thin, long, 0.3), Vector3.new(x, 0, 0), if k % 2 == 0 then "ffffff" elseif color == "2aa8ff" then "9fe0ff" else "e8f8ff", parent)
			local side, shift = x + (wide - thin) * rng:NextNumber(-0.45, 0.45), k * high / 3 + rng:NextNumber(0, 3)
			table.insert(bits, { Part = streak, Step = function(t: number)
				return CFrame.new(side, lip - long / 2 - (t * speed + shift) % high, fall.z - out - 0.55)
			end })
		end
		local cap = block(Vector3.new(wide + 0.3, 1.3, 2.2), Vector3.zero, if index % 2 == 0 then "ffffff" else "e3f6ff", parent)
		table.insert(bits, { Part = cap, Step = function(t: number)
			return CFrame.new(x, lip + 0.15 + math.sin(t * 5 + index * 1.7) * 0.14, fall.z - out + 0.4)
		end })
	end
	for index = 1, 10 do
		local size = rng:NextNumber(0.8, 1.7)
		local drop = block(Vector3.one * size, Vector3.zero, if index % 3 == 0 then "c4ecff" else "ffffff", parent)
		local x, z, rate, shift = fall.x + rng:NextNumber(-0.5, 0.5) * (fall.w + 1), fall.z - rng:NextNumber(2, 5.4), rng:NextNumber(1.1, 1.7), rng:NextNumber()
		table.insert(bits, { Part = drop, Step = function(t: number)
			local k = (t * rate + shift) % 1
			return CFrame.new(x, LEVEL - size + math.sin(k * math.pi) * 3.4, z - k * 1.6) * CFrame.Angles(k * 3, 0, k * 2)
		end })
	end
end

local function stream(fall: any, parent: Instance)
	local creek, basin = Data.Hub.creek, Data.Hub.basin
	block(Vector3.new(creek.w * 2, 1, creek.d), Vector3.new(0, LEVEL - 0.5, creek.z), "2aa8ff", parent)
	block(Vector3.new(basin.w, 1, basin.d), Vector3.new(basin.x, LEVEL - 0.48, basin.z), "2aa8ff", parent)
	local from, long = basin.w / 2 - 2, creek.w - basin.w / 2
	for index = 1, 34 do
		local side = if index % 2 == 0 then 1 else -1
		local cube = index % 5 == 0
		local size = if cube then Vector3.one * rng:NextNumber(0.9, 1.5) else Vector3.new(rng:NextNumber(3, 7), 0.1, rng:NextNumber(0.4, 0.8))
		local part = block(size, Vector3.zero, if cube then "ffffff" elseif index % 3 == 0 then "ffffff" else "8fd8ff", parent)
		local speed, shift = rng:NextNumber(5, 7.5), index * long / 34 * 2.6
		local z, roll = creek.z + rng:NextNumber(-3, 3), rng:NextNumber(0, 6)
		table.insert(bits, { Part = part, Step = function(t: number)
			local far = (t * speed + shift) % long
			local sink = math.clamp(math.min(far, long - far) / 4, 0, 1)
			local y = if cube then LEVEL + 0.1 + math.sin(t * 2.4 + roll) * 0.22 - (1 - sink) * 1.6 else LEVEL + 0.02 - (1 - sink) * 0.2
			return CFrame.new(fall.x + side * (from + far), y, z + math.sin(t * 0.7 + roll) * 0.4) * (if cube then CFrame.Angles(math.sin(t * 1.6 + roll) * 0.2, t * 0.4 * side + roll, 0) else CFrame.identity)
		end })
	end
end

function Water.start(parent: Instance)
	local fall = Data.Hub.fall
	falling(fall, parent)
	stream(fall, parent)
	Water.step(0)
end

function Water.step(dt: number)
	clock += dt
	for _, bit in bits do
		Mover.put(bit.Part, bit.Step(clock))
	end
end

function Water.drift(dt: number)
	for sheet, speed in sheets do
		sheet.OffsetStudsU = (sheet.OffsetStudsU + speed * dt) % 26
		sheet.OffsetStudsV = (sheet.OffsetStudsV + speed * 0.3 * dt) % 26
	end
end

return Water
