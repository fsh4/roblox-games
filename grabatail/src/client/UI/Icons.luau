--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Assets = require(script.Parent.Parent.Assets)

local Icons = {}

type Spot = { Sheet: string, X: number, Y: number, Size: number }
local spots: { [string]: Spot } = {}

local function sheet(name: string, columns: number, list: { string })
	local size = 1024 // columns
	for index, key in list do
		spots[key] = { Sheet = name, X = ((index - 1) % columns) * size, Y = ((index - 1) // columns) * size, Size = size }
	end
end

sheet("Icons", 4, { "Coin", "Grip", "Tails", "Shop", "Gift", "Trophy", "Lock", "Home", "Again", "Honey", "SoundOn", "SoundOff", "MusicOn", "MusicOff", "Check", "Leap" })
sheet("Gear", 4, { "GloveBare", "GloveGarden", "GloveCowboy", "GloveBoxing", "GloveGoo", "GloveClaw", "GloveKing", "GloveRainbow", "PassGrip", "PassCoins", "PassLuck", "Chance", "Coins1", "Coins2", "Coins3", "Cannon" })
for _, variant in Animals.Variants do
	local list = {}
	for index, info in Animals.List do
		list[index] = info.Name .. ":" .. variant.Id
	end
	sheet("Animals" .. variant.Id, 5, list)
end

function Icons.set(image: ImageLabel, name: string)
	local spot = spots[name]
	if spot then
		image.Image = Assets.Images[spot.Sheet] or ""
		image.ImageRectOffset = Vector2.new(spot.X, spot.Y)
		image.ImageRectSize = Vector2.new(spot.Size, spot.Size)
		image:SetAttribute("Icon", name)
	end
end

function Icons.whole(image: ImageLabel, name: string)
	image.Image = Assets.Images[name] or ""
end

function Icons.animal(name: string, variant: number): string
	return name .. ":" .. Animals.Variants[variant].Id
end

return Icons
