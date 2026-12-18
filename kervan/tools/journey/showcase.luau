-- Preview of the v5 site kit: lune run tools/journey/showcase.luau <out.json>
-- Puts every big site and one of each small thing in a row on a stud sand floor (x along the row, fronts to -Z).
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Region = require("../../map/journey/Region")
local Kit = require("../../map/lib/Kit")
local Scene = require("../../map/lib/Scene")
local Road = require("../../src/shared/Road")

local out = process.args[1] or "build/showcase.json"
local kit = {}
for _, e in Region.props() do
	kit[e.name] = e.k
end
local folder = roblox.Instance.new("Folder")
local row = {
	{ "StartCamp", 0, 0 },
	{ "WellOasis", 200, 0 },
	{ "MarketOasis", 380, 0 },
	{ "MillOasis", 590, 0 },
	{ "City", 840, 40 },
	{ "House_1", 0, 230 },
	{ "House_3", 50, 230 },
	{ "Hamlet_1", 110, 230 },
	{ "Hamlet_2", 180, 230 },
	{ "Ruin_1", 240, 230 },
	{ "Tent_3", 290, 230 },
	{ "Wreck_1", 330, 230 },
	{ "Cactus_3", 360, 220 },
	{ "Cactus_1", 368, 230 },
	{ "Skull_1", 376, 220 },
	{ "Bush_2", 384, 230 },
	{ "Rock_2", 392, 220 },
	{ "Cairn_2", 400, 230 },
	{ "Dune_2", 470, 240 },
	{ "Grove_2", 560, 240 },
}
-- lune run tools/journey/showcase.luau <out.json> Name_1,Name_2,...: only those, 45 studs apart
if process.args[2] then
	row = {}
	for i, name in string.split(process.args[2], ",") do
		table.insert(row, { name, (i - 1) * 45, 0 })
	end
end
for _, r in row do
	Kit.build(kit[r[1]], folder, roblox.CFrame.new(r[2], 0, r[3]), nil, r[1])
end
for tx = -1, 5 do
	for tz = -1, 1 do
		Road.tile(tx, tz, 1, folder, roblox)
	end
end
fs.writeFile(out, serde.encode("json", { world = Scene.of(folder) }))
print("parts", Scene.count(folder))
