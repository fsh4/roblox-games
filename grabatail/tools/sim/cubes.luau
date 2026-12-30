local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check, send, state, row, act = Suite.check, Suite.send, Suite.state, Suite.row, Suite.act
local Data, Runs = World.server("Data"), World.server("Runs")
local Road, Curio, Catch, Cart, Animals = Suite.shared("Road"), Suite.shared("Curio"), Suite.shared("Catch"), Suite.shared("Cart"), Suite.shared("Animals")
local road = Road.new(Runs.Road)
local a, la, pa = Suite.arrive(11, "Ada")
pa.Runs = 4
World.within(World.serverContext, function()
	Runs.offer(a)
end)
act(a, "Start", 1)
local run = Runs.Live[a]
World.run(3)
local cubes, chest = {}, nil
for index = 0, 60 do
	for _, item in road:items(index) do
		if item.Kind == "Cube" then
			table.insert(cubes, item)
		elseif item.Kind == "Coin" then
			chest = chest or item
		end
		check("no sticky hands or double coins on the road", item.Kind ~= "Honey" and item.Kind ~= "Power")
	end
end
for index = 2, #cubes do
	check("room between two blocks", cubes[index].S - cubes[index - 1].S > 560, cubes[index].S - cubes[index - 1].S)
end
check("blocks come now and then", #cubes >= 10 and #cubes <= 18 and cubes[1].S > 600, #cubes)
local first = cubes[1]
act(a, "Cube", first.Key, run.Held.K)
check("a far block gives nothing", la.n.Cube == nil)
act(a, "Cube", chest.Key, run.Held.K)
check("a coin is no block", la.n.Cube == nil)
World.run(12)
state(a, row(first.S - 20))
World.run(0.2)
check("the server follows the ride", math.abs(run.S - (first.S - 20)) < 60, run.S)
act(a, "Cube", first.Key + 0.5, run.Held.K)
act(a, "Cube", first.Key, 999)
act(a, "Cube", 0 / 0, 0 / 0)
act(a, "Cube", first.Key + 1, run.Held.K)
check("wrong numbers give nothing", la.n.Cube == nil, la.n.Cube)
act(a, "Cube", first.Key, run.Held.K, "Size", 5, 5, 7)
check("the block answers once", la.n.Cube == 1 and la.Cube[1] == first.Key)
local got = la.Cube
check("the server rolls, not the player", got[3] == (if first.Name == "CubeSize" then "Size" else "Skin") and got[5] == (run.Held.Size or 1) and got[6] == run.Held.Variant)
for _ = 1, 5 do
	act(a, "Cube", first.Key, run.Held.K)
end
check("the same block never pays twice", la.n.Cube == 1)
local size, variant, name = run.Held.Size or 1, run.Held.Variant, run.Held.Name
check("a new look is a new tail", variant == 1 or bit32.btest(pa.Tails[name], bit32.lshift(1, variant - 1)))
World.run(8)
send(a, "End", 700, 10, "Home", { run.Held.K })
World.run(0.6)
local result = la.Result and la.Result[1]
local pet = result and result.Catch and result.Catch.Pet
check("the big animal comes home big", pet and pet.Name == name and pet.Size >= size and Animals.better(pet.Variant, variant) == pet.Variant, pet and pet.Size)
act(a, "Cube", cubes[2].Key, 0)
check("no block after the ride", la.n.Cube == 1)
local state0 = 7
local dice = {
	NextNumber = function()
		state0 = (state0 * 16807) % 2147483647
		return state0 / 2147483647
	end,
}
for _, case in { { "Size", 1, 1 }, { "Skin", 1, 1 }, { "Size", 10, 3 }, { "Skin", 6, 2 }, { "Skin", 10, 40 } } do
	local kind, world, luck = case[1], case[2], case[3]
	local rows = {}
	for _ = 1, 40000 do
		local value = Curio.roll(dice, kind, world, luck)
		rows[value] = (rows[value] or 0) + 1
	end
	local sum = 0
	for _, item in Curio.odds(kind, world, luck) do
		sum += item.Odds
		local seen = (rows[item.Value] or 0) / 40000
		check(kind .. " odds are what the reel says", math.abs(seen - item.Odds) < math.max(0.012, item.Odds * 0.05), seen)
	end
	check(kind .. " odds add up", math.abs(sum - 1) < 1e-9, sum)
end

for _, kind in { "Skin", "Size" } do
	for world = 1, 10 do
		local before
		for _, luck in { 1, 2, 4, 8, 20, 100, 1000 } do
			local rows = Curio.odds(kind, world, luck)
			local rare, top = 1 - rows[1].Odds, rows[#rows].Odds
			check("luck always helps", before == nil or rare > before[1] and top > before[2], kind .. world .. " " .. luck)
			check("luck never makes rare the rule", rows[1].Odds > 0.34 and top <= (if kind == "Skin" then 0.0061 else 0.0201), kind .. world .. " " .. luck)
			before = { rare, top }
		end
	end
end
local function shareOf(value, luck)
	for _, item in Curio.odds("Skin", 10, luck) do
		if item.Value == value then return item.Odds end
	end
	return 0
end
check("base odds are the listed ones", math.abs(shareOf(7, 1) - 0.0008) < 1e-9 and math.abs(shareOf(5, 1) - 0.18) < 1e-9)
check("a lucky pass is felt", shareOf(7, 2) / shareOf(7, 1) > 1.7 and shareOf(4, 2) / shareOf(4, 1) > 1.6, shareOf(4, 2) / shareOf(4, 1))
check("no void from a block", shareOf(11, 1e6) == 0)
for _, luck in { 1, 2, 8.5, 100 } do
	local out = {}
	for _, item in Curio.odds("Skin", 10, luck) do
		table.insert(out, Animals.Variants[item.Value].Name .. string.format(" %.2f", item.Odds * 100))
	end
	print("luck " .. luck, table.concat(out, ", "))
end
check("worth grows with size", Cart.worth("Pig", 1, 5) == Cart.worth("Pig", 1) * Catch.Sizes[5].Pay)
Suite.finish()
