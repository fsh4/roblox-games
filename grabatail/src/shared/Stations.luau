--!strict
export type Tier = { Name: string, Kind: string, Model: string, Arm: string?, Color: string, Gain: number, Price: number }
export type Beat = { Slow: number, Quick: number }

local list: { Tier } = {
	{ Name = "Farm bar", Kind = "Bar", Model = "Bar1", Color = "5cd62a", Gain = 3, Price = 0 },
	{ Name = "Safari bar", Kind = "Bar", Model = "Bar2", Color = "ffb02e", Gain = 6, Price = 1200 },
	{ Name = "Bell rope", Kind = "Rope", Model = "GymRope", Color = "ff8a3c", Gain = 11, Price = 12000 },
	{ Name = "Jungle bar", Kind = "Bar", Model = "Bar3", Color = "4fd06a", Gain = 20, Price = 75000 },
	{ Name = "Climbing wall", Kind = "Wall", Model = "GymWall", Color = "8fd0ff", Gain = 37, Price = 450000 },
	{ Name = "Ice bar", Kind = "Bar", Model = "Bar4", Color = "9fe4ff", Gain = 67, Price = 3000000 },
	{ Name = "Spinning tail", Kind = "Spin", Model = "GymSpin", Arm = "GymTail", Color = "ff7ab8", Gain = 120, Price = 20000000 },
	{ Name = "Dino bar", Kind = "Bar", Model = "Bar5", Color = "ff7a3c", Gain = 215, Price = 110000000 },
	{ Name = "Golden rope", Kind = "Rope", Model = "GymGold", Color = "ffd23c", Gain = 390, Price = 700000000 },
	{ Name = "Moon bar", Kind = "Bar", Model = "Bar6", Color = "b9a6ff", Gain = 700, Price = 4500000000 },
	{ Name = "Dragon spin", Kind = "Spin", Model = "GymFire", Arm = "GymDragon", Color = "ff6a1f", Gain = 1260, Price = 35000000000 },
}
local last = list[#list]
for level = 2, 9 do
	local tier = table.clone(last)
	tier.Name = last.Name .. " " .. level
	tier.Gain = math.floor(last.Gain * 1.5 ^ (level - 1) / 10 + 0.5) * 10
	tier.Price = last.Price * 12 ^ (level - 1)
	table.insert(list, tier)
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
