local Random = require("./engine").Random
local Pure = require("./pure")
local shared = Pure.load()
local Animals, Catch, Fuse, Herd, Stampede, Config, Grip = shared("Animals"), shared("Catch"), shared("Fuse"), shared("Herd"), shared("Stampede"), shared("Config"), shared("Grip")
local fails = 0
local function check(name, ok, extra)
	if not ok then
		fails += 1
		print("FAIL " .. name, extra)
	end
end
local count = #Animals.Variants
check("ladder holds every look once", #Animals.Ladder == count)
local seen = {}
for step, index in Animals.Ladder do
	seen[index] = true
	check("step " .. index, Animals.Step[index] == step)
	if step > 2 then
		check("rarer up the ladder " .. index, Animals.Variants[index].Odds <= Animals.Variants[Animals.Ladder[step - 1]].Odds)
	end
	check("pays more up the ladder " .. index, step == 1 or Animals.Variants[index].Pay > Animals.Variants[Animals.Ladder[step - 1]].Pay)
end
for index = 1, count do
	check("in ladder " .. index, seen[index])
	check("cart hold " .. index, Config.Cart.Skin[index] ~= nil)
	local up = Fuse.next(index)
	if up then
		check("three never become more than three " .. index, Animals.Variants[up].Pay <= Animals.Variants[index].Pay * Fuse.Need, up)
		check("fused pays more " .. index, Animals.Variants[up].Pay > Animals.Variants[index].Pay)
	end
end
check("only the top cannot fuse", Fuse.next(11) == nil and Fuse.next(7) == 11)
check("cargo code has room", count < Config.Cart.Code)
local tails = { Cow = 2 ^ count - 1 }
for index = 1, count do
	check("owns " .. index, Grip.owns(tails, "Cow", index))
end
local function rolls(luck, hot, n)
	local rng, got = Random.new(11), table.create(count, 0)
	for _ = 1, n do
		got[Catch.open(rng, 5, "Cow", 1, 10, luck, false, 1, nil, hot).Variant] += 1
	end
	return got
end
for _, luck in { 1, 8, 30 } do
	local got = rolls(luck, nil, 200000)
	local line = {}
	for _, index in Animals.Ladder do
		table.insert(line, string.format("%s %.3f%%", Animals.Variants[index].Name, got[index] / 2000))
	end
	print("luck " .. luck, table.concat(line, "  "))
end
for kind, look in Stampede.Look do
	local plain, hot = rolls(4, nil, 400000)[look], rolls(4, 2 ^ (kind - 1), 400000)[look]
	print("event " .. kind, Animals.Variants[look].Name, plain, hot, string.format("%.1fx", hot / plain))
	local heat = Stampede.Heat[kind]
	check("event look comes as often as promised", hot / plain > heat * 0.6 and hot / plain < heat * 1.4, hot / plain)
end
print("looks fails " .. fails)
