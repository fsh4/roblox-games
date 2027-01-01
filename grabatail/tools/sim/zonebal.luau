local Play = require("./play")
local Worlds, Herd, Animals, Catch, Curio, Rarity, Album = Play.shared("Worlds"), Play.shared("Herd"), Play.shared("Animals"), Play.shared("Catch"), Play.shared("Curio"), Play.shared("Rarity"), Play.shared("Album")
local N = 20000
local function show(value: number): string
	return if value >= 1e6 then string.format("%.2fM", value / 1e6) elseif value >= 1e3 then string.format("%.1fK", value / 1e3) else string.format("%.0f", value)
end
local last, bad = 0, 0
local function want(ok: boolean, text: string)
	if not ok then
		bad += 1
		print("FAIL", text)
	end
end
for index, world in Worlds.List do
	local own, called = 0, 0
	for _, info in Animals.List do
		if info.World == world.Name and not info.Season then
			own += 1
			called += if info.Rare then 1 else 0
		end
	end
	local shares, text, sum = Herd.shares(index), {}, 0
	for rank, share in shares do
		sum += share
		if share > 0.0005 then
			table.insert(text, string.format("%s %.1f", string.sub(Rarity.List[rank].Name, 1, 3), share * 100))
		end
	end
	local pays = table.create(N)
	local mean, blocks = 0, 0
	for k = 1, N do
		local name, variant = Herd.pick(k * 31, 6 + k % 40, index, { Boost = 1 })
		local pay = Catch.income({ Name = name, Variant = variant, Size = 1 } :: any)
		pays[k] = pay
		mean += pay / N
	end
	table.sort(pays)
	for seed = 1, 50 do
		for spot = 1, 40 do
			blocks += if Curio.at(spot, seed) then 1 / 50 else 0
		end
	end
	local size, skin = Curio.odds("Size", index, 1), Curio.odds("Skin", index, 1)
	local function total(rows: any): number
		local all = 0
		for _, row in rows do
			all += row.Odds
		end
		return all
	end
	want(math.abs(sum - 1) < 1e-6, world.Name .. " rank shares")
	want(math.abs(total(size) - 1) < 1e-6 and math.abs(total(skin) - 1) < 1e-6, world.Name .. " block odds")
	want(Album.need(world.Name, 2) == own and Album.need(world.Name, 1) == math.ceil(own / 2), world.Name .. " index steps")
	want(world.Any or mean > last, world.Name .. " pays less than the zone before")
	local lucky = Curio.odds("Skin", index, 20)
	print(string.format("%-8s pets %2d called %d index %d/%d | pay mid %7s mean %7s x%.1f top1%% %7s | block/40 %.1f size3+ %4.1f%% 5x %.2f%% skin best %.3f%% (luck20 %.2f%%) | %s", world.Name, own, called, Album.need(world.Name, 1) or 0, Album.need(world.Name, 2) or 0, show(pays[N // 2]), show(mean), if last > 0 then mean / last else 1, show(pays[math.floor(N * 0.99)]), blocks, (1 - size[1].Odds) * 100, size[4].Odds * 100, skin[#skin].Odds * 100, lucky[#lucky].Odds * 100, table.concat(text, " ")))
	last = mean
end
print("problems " .. bad)
