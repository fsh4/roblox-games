--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Assets = require(script.Parent.Parent.Assets)

local Icons = {}

type Spot = { Sheet: string, X: number, Y: number, Size: number }
local HANG = 8
local spots: { [string]: Spot } = {}

local function sheet(name: string, columns: number, list: { string })
	local size = 1024 // columns
	for index, key in list do
		if key ~= "" then
			spots[key] = { Sheet = name, X = ((index - 1) % columns) * size, Y = ((index - 1) // columns) * size, Size = size }
		end
	end
end

sheet("Icons", 4, { "", "", "", "Stall", "", "", "", "", "Again", "Honey" })
sheet("Gear", 4, { "GloveBare", "GloveGarden", "GloveCowboy", "GloveBoxing", "GloveGoo", "GloveClaw", "GloveKing", "GloveRainbow", "PassGrip", "PassCoins", "PassLuck", "Chance", "Coins1", "Coins2", "Coins3", "Heart" })
sheet("Gear2", 4, { "GloveOven", "GloveDiver", "GlovePuppet", "GloveRobot", "GloveAstro", "GloveDragon", "GlovePhoenix", "GloveOctopus" })
sheet("More", 4, { "", "", "", "", "", "", "Tag", "Crate", "Friends", "", "Flag", "", "", "", "", "Spark" })
sheet("Extra", 4, { "PowerMagnet", "PowerPurse", "PowerHelmet", "PowerBalloon", "LuckyChest", "Trolley", "GoldCrate", "Shoe", "Dice", "Dumbbell", "Bell", "Globe", "Rush", "Show", "StarGold", "PullUp" })
sheet("Event", 4, { "EvLucky", "EvGold", "EvGiant", "EvParty", "EvMeteor", "EvHole", "EvStorm", "Sleep", "Cursor", "Upgrade", "Toxic", "Shocked", "YinYang", "BarnIn", "BarnOut", "Medal" })
sheet("Wild", 4, { "EvEscape", "EvJar", "EvTug", "EvConga", "EvRace", "EvGiantNap", "EvPower", "EvSlumber", "LowOn", "LowOff", "EvBath" })
sheet("Lab", 4, { "PotionMutation", "PotionLucky", "PotionUltra", "PotionCosmic", "Cauldron", "Games", "GameHop", "GameStack" })
sheet("Gloss", 4, { "Shop", "Book", "Paw", "Gift", "Cog", "Trophy", "Crown", "Clover", "Cash", "Swap", "SoundOn", "MusicOn", "Bolt", "Target", "Stats", "Rocket" })
sheet("Gloss2", 4, { "Check", "Cross", "Hand", "Leap", "Coin", "SoundOff", "MusicOff", "Barn", "Road", "Lock", "Up", "Fence", "Home", "Tails", "Grip", "Bull" })
sheet("Toy", 4, { "TailPig", "TailLion", "TailZebra", "TailDino", "TailFox", "TailCow", "TailTiger", "TailUnicorn", "Gifts", "PawHeart", "CoinPile", "Clock", "Cup", "Gear", "Group", "Thumb" })
for name, spot in spots do
	if string.sub(name, 1, 4) == "Tail" and spot.Sheet == "Toy" then
		spot.X += HANG / 2
		spot.Size -= HANG
	end
end
sheet("Eggs", 4, { "EggLucky", "EggSpotty", "EggStripe", "EggCandy", "EggGolden", "EggCrystal", "EggCosmic", "EggRainbow", "EggDream", "CrateMix" })
sheet("Bubbles", 4, { "Bubble1", "Bubble2", "Bubble3", "Bubble4", "Bubble5" })
local SECRET = Animals.Secret.Name .. ":N"
sheet("Mystery", 4, { SECRET })
spots[SECRET].Size = 256
for _, variant in Animals.Variants do
	for page = 1, math.ceil(#Animals.List / 16) do
		local list = {}
		for index = 1, 16 do
			local info = Animals.List[(page - 1) * 16 + index]
			if info then
				list[index] = info.Name .. ":" .. variant.Id
			end
		end
		sheet("Animals" .. variant.Id .. page, 4, list)
	end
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

function Icons.page(name: string, variant: number): string?
	local look = Animals.Variants[variant]
	local spot = look and spots[name .. ":" .. look.Id]
	return if spot then (Assets.Images :: any)[spot.Sheet] else nil
end

function Icons.animal(name: string, variant: number): string
	return if Animals.hidden(name) then SECRET else name .. ":" .. Animals.Variants[variant].Id
end

return Icons
