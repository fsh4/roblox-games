local Pure = require("./pure")
local need = Pure.load()
local Random = require("./engine").Random
local Animals, Catch, Layout, Gloves, Herd = need("Animals"), need("Catch"), need("Pens"), need("Gloves"), need("Herd")
local OPEN = { { 0, 1 }, { 4.5, 2 }, { 20, 3 }, { 33, 4 }, { 68, 5 }, { 115, 6 } }
local CYCLE = 75
local function play(seed: number, minutes: number)
	local rng = Random.new(seed)
	local coins, slots, glove, pets, log, id = 0, Layout.Least, 1, {}, {}, 0
	local marks = { 5, 10, 20, 30, 45, 60, 90, 120, 180, 240 }
	for run = 1, minutes * 60 // CYCLE do
		local now = run * CYCLE / 60
		local world = 1
		for _, row in OPEN do
			if now >= row[1] then
				world = row[2]
			end
		end
		local pick, value, skin = nil, -1, 1
		for _ = 1, 4 do
			local name, variant = Herd.pick(rng:NextInteger(1, 1000000), rng:NextInteger(3, 40), world, { Boost = 1, Gold = "", Stampede = false })
			local worth = Animals.ByName[name].Income * Animals.Variants[variant].Pay
			if worth > value then
				pick, value, skin = Animals.ByName[name], worth, variant
			end
		end
		local income = 0
		for index = 1, math.min(#pets, slots) do
			income += Catch.income(pets[index])
		end
		coins += income * CYCLE + 40 * world * world
		if pick then
			id += 1
			local luck = Catch.luck({ Metres = 1100, Perfects = 5, Glove = Gloves.List[glove].Luck, Friends = 0, Pass = false, Stampede = false, Fell = rng:NextNumber() < 0.35 })
			table.insert(pets, Catch.open(rng, id, pick.Name, skin, world, luck))
			table.sort(pets, function(a, b)
				return Catch.income(a) > Catch.income(b)
			end)
		end
		while true do
			local nextGlove = Gloves.List[glove + 1]
			local slotPrice = Layout.price(slots)
			local a, b = if nextGlove then nextGlove.Price else math.huge, slotPrice or math.huge
			if math.min(a, b) > coins then
				break
			end
			if a <= b then
				coins -= a
				glove += 1
			else
				coins -= b
				slots = Layout.grow(slots)
			end
		end
		if marks[1] and now >= marks[1] then
			table.insert(log, string.format("%dm $%d/s s%d g%d", table.remove(marks, 1), income, slots, glove))
		end
	end
	return table.concat(log, " | ")
end
for seed = 1, 5 do
	print(play(seed, 240))
end
