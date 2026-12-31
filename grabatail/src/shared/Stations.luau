--!strict
export type Tier = { Name: string, Kind: string, Model: string, Arm: string?, Level: number?, Color: string, Gain: number, Price: number }
export type Beat = { Slow: number, Quick: number }

local function neat(n: number): number
	local unit = 10 ^ (math.floor(math.log10(n)) - 1)
	return math.floor(n / unit + 0.5) * unit
end

local list: { Tier } = {
	{ Name = "Farm bar", Kind = "Bar", Model = "Bar1", Color = "5cd62a", Gain = 3, Price = 0 },
	{ Name = "Safari bar", Kind = "Bar", Model = "Bar2", Color = "ffb02e", Gain = 6, Price = 1200 },
	{ Name = "Bell rope", Kind = "Rope", Model = "GymRope", Color = "ff8a3c", Gain = 10, Price = 12000 },
	{ Name = "Jungle bar", Kind = "Bar", Model = "Bar3", Color = "4fd06a", Gain = 17, Price = 75000 },
	{ Name = "Climbing wall", Kind = "Wall", Model = "GymWall", Color = "8fd0ff", Gain = 29, Price = 450000 },
	{ Name = "Ice bar", Kind = "Bar", Model = "Bar4", Color = "9fe4ff", Gain = 50, Price = 3000000 },
	{ Name = "Spinning tail", Kind = "Spin", Model = "GymSpin", Arm = "GymTail", Color = "ff7ab8", Gain = 85, Price = 20000000 },
	{ Name = "Dino bar", Kind = "Bar", Model = "Bar5", Color = "ff7a3c", Gain = 145, Price = 110000000 },
	{ Name = "Golden rope", Kind = "Rope", Model = "GymGold", Color = "ffd23c", Gain = 245, Price = 700000000 },
	{ Name = "Moon bar", Kind = "Bar", Model = "Bar6", Color = "b9a6ff", Gain = 415, Price = 4500000000 },
	{ Name = "Dragon spin", Kind = "Spin", Model = "GymFire", Arm = "GymDragon", Color = "ff6a1f", Gain = 700, Price = 35000000000 },
}
local LEVELS, GAIN, COST = 3, 1.22, 3.2
local late: { Tier } = {
	{ Name = "Giraffe climb", Kind = "Wall", Model = "GymGiraffe", Color = "ffc65a", Gain = 0, Price = 0 },
	{ Name = "Shark bar", Kind = "Bar", Model = "GymShark", Color = "49c4f0", Gain = 0, Price = 0 },
	{ Name = "Waffle wall", Kind = "Wall", Model = "GymWaffle", Color = "ffb84a", Gain = 0, Price = 0 },
	{ Name = "Comet spin", Kind = "Spin", Model = "GymSky", Arm = "GymComet", Color = "a88bff", Gain = 0, Price = 0 },
	{ Name = "Giant hands", Kind = "Bar", Model = "GymGiant", Color = "8fb4ff", Gain = 0, Price = 0 },
}
local last = list[#list]
for index, base in late do
	for level = 1, LEVELS do
		local step = (index - 1) * LEVELS + level
		local tier = table.clone(base)
		tier.Name = if level > 1 then base.Name .. " " .. level else base.Name
		tier.Level = level
		tier.Gain = math.floor(last.Gain * GAIN ^ step / 10 + 0.5) * 10
		tier.Price = neat(last.Price * COST ^ step)
		table.insert(list, tier)
	end
end

local Stations = {
	List = list,
	Gain = {} :: { number },
	Price = {} :: { number },
	Old = { 1, 2, 4, 6, 8, 10 },
	Beats = { Bar = { Slow = 1.35, Quick = 0.68 }, Rope = { Slow = 1.2, Quick = 0.6 }, Wall = { Slow = 1.15, Quick = 0.58 }, Spin = { Slow = 1.45, Quick = 0.74 } } :: { [string]: Beat },
}
for index, tier in list do
	Stations.Gain[index] = tier.Gain
	Stations.Price[index] = tier.Price
end

function Stations.at(index: number): Tier
	return list[math.clamp(index, 1, #list)]
end

function Stations.beat(index: number): Beat
	return Stations.Beats[Stations.at(index).Kind]
end

return Stations
