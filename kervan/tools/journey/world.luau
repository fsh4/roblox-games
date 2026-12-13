-- Preview of one journey: lune run tools/journey/world.luau <seed> <s0> <s1> <out.json> [step] [lateral]
-- Places the kit along the seeded plan for road distances s0..s1 and samples the same terrain the game writes.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Journey = require("../../src/shared/Journey")
local Region1 = require("../../map/journey/Region1")
local Kit = require("../../map/lib/Kit")
local Scene = require("../../map/lib/Scene")

local seed = tonumber(process.args[1]) or 12345
local s0, s1 = tonumber(process.args[2]) or -120, tonumber(process.args[3]) or 600
local out = process.args[4] or "build/world.json"
local step = tonumber(process.args[5]) or 4
local lateral = tonumber(process.args[6]) or 460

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
		local k = kit[Journey.modelName(p)]
		local m = Kit.build(k, folder, Journey.placeCF(sp, plan, p), nil, p.kind)
		if p.kind == "Milestone" then
			m:SetAttribute("Km", p.km)
		end
		placed += 1
	end
end

x0, z0 = math.floor(x0 / step) * step, math.floor(z0 / step) * step
local nx, nz = math.floor((x1 - x0) / step) + 1, math.floor((z1 - z0) / step) + 1
local h, m = table.create(nx * nz), table.create(nx * nz)
for j = 0, nz - 1 do
	for i = 0, nx - 1 do
		local hh, mm = Journey.column(sp, plan, x0 + i * step, z0 + j * step)
		h[j * nx + i + 1] = hh
		m[j * nx + i + 1] = mm
	end
end
local road = {}
for s = s0, s1, 10 do
	local p = Journey.pointAt(sp, s)
	table.insert(road, { p.X, p.Z })
end
fs.writeFile(out, serde.encode("json", {
	world = Scene.of(folder),
	terrain = { { x0 = x0, z0 = z0, nx = nx, nz = nz, step = step, h = h, m = m } },
	road = road,
}))
print(string.format("placed %d sites, %d parts, terrain %dx%d", placed, Scene.count(folder), nx, nz))
for _, st in plan.stops do
	print(st.name, math.floor(st.s), math.floor(st.place.lat), math.floor(st.place.x), math.floor(st.place.z))
end
print("big", math.floor(plan.big.s), math.floor(plan.big.lat), math.floor(plan.big.x), math.floor(plan.big.z))
