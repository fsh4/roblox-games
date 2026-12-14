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
	{ "WellOasis", 140, 0 },
	{ "MarketOasis", 280, 0 },
	{ "MillOasis", 420, 0 },
	{ "City", 640, 40 },
	{ "House_1", 0, 140 },
	{ "House_3", 50, 140 },
	{ "Hamlet_1", 110, 140 },
	{ "Hamlet_2", 180, 140 },
	{ "Ruin_1", 240, 140 },
	{ "Tent_3", 290, 140 },
	{ "Wreck_1", 330, 140 },
	{ "Cactus_3", 360, 130 },
	{ "Cactus_1", 368, 140 },
	{ "Skull_1", 376, 130 },
	{ "Bush_2", 384, 140 },
	{ "Rock_2", 392, 130 },
	{ "Cairn_2", 400, 140 },
	{ "Dune_2", 470, 150 },
	{ "Grove_2", 560, 150 },
}
for _, r in row do
	Kit.build(kit[r[1]], folder, roblox.CFrame.new(r[2], 0, r[3]), nil, r[1])
end
for tx = -1, 3 do
	for tz = -1, 1 do
		Road.tile(tx, tz, 1, folder, roblox)
	end
end
fs.writeFile(out, serde.encode("json", { world = Scene.of(folder) }))
print("parts", Scene.count(folder))
