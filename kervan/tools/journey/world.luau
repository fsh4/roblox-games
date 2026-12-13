-- Preview of one journey: lune run tools/journey/world.luau <seed> <s0> <s1> <out.json> [lateral]
-- Places the kit along the seeded plan for road distances s0..s1 on a flat stud sand floor with the road strip,
-- the same way JourneyService builds it in the game.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Journey = require("../../src/shared/Journey")
local Region1 = require("../../map/journey/Region1")
local Road = require("../../src/shared/Road")
local Kit = require("../../map/lib/Kit")
local Scene = require("../../map/lib/Scene")

local seed = tonumber(process.args[1]) or 12345
local s0, s1 = tonumber(process.args[2]) or -120, tonumber(process.args[3]) or 600
local out = process.args[4] or "build/world.json"
local lateral = tonumber(process.args[5]) or 520

local sp = Journey.spine(seed)
local plan = Journey.plan(sp, seed)
local kit = {}
for _, e in Region1.props() do
	kit[e.name] = e.k
end

local folder = roblox.Instance.new("Folder")
local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
for s = s0, s1, 20 do
	for _, lat in { -lateral, 0, lateral } do
		local p = Journey.at(sp, s, lat)
		x0, x1, z0, z1 = math.min(x0, p.X), math.max(x1, p.X), math.min(z0, p.Z), math.max(z1, p.Z)
	end
end
local placed = 0
for _, p in plan.places do
	if p.x >= x0 and p.x <= x1 and p.z >= z0 and p.z <= z1 then
		Kit.build(kit[Journey.modelName(p)], folder, Journey.placeCF(p), nil, p.kind)
		placed += 1
	end
end
local roadParts = 0
for b = math.floor(s0 / Road.BLOCK), math.floor(s1 / Road.BLOCK) do
	roadParts += #Road.build(sp, b, folder, roblox)
end
local T = Road.TILE
for tx = math.floor(x0 / T), math.floor(x1 / T) do
	for tz = math.floor(z0 / T), math.floor(z1 / T) do
		Road.tile(tx, tz, sp.seed, folder, roblox)
	end
end
fs.writeFile(out, serde.encode("json", { world = Scene.of(folder) }))
print(string.format("placed %d sites, %d road parts, %d parts", placed, roadParts, Scene.count(folder)))
for _, l in plan.landmarks do
	print(l.name, math.floor(l.s), math.floor(l.place.lat))
end
print("buildings", #plan.buildings)
