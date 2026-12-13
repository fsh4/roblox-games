local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")

local Lobby = require("./lobby")
local Region1 = require("./journey/Region1")
local Scene = require("./lib/Scene")

local OUT = "build"

if not fs.isDir(OUT) then
	fs.writeDir(OUT)
end

local lobby = Lobby.build(nil)
local kit = roblox.Instance.new("Folder")
kit.Name = "JourneyKit"
local region, stats = Region1.build(kit)

fs.writeFile(OUT .. "/Lobby.rbxm", roblox.serializeModel({ lobby }))
fs.writeFile(OUT .. "/JourneyKit.rbxm", roblox.serializeModel({ kit }))
local chunks = {}
for _, m in region:GetChildren() do
	chunks[m.Name] = Scene.of(m)
end
fs.writeFile(OUT .. "/scene.json", serde.encode("json", { lobby = Scene.of(lobby) }))
fs.writeFile(OUT .. "/region1.json", serde.encode("json", chunks))

local total, len = 0, 0
for _, s in stats do
	total += s.parts
	len += s.length
	print(string.format("%-18s %4d studs  %4d parts  stops %d", s.id, s.length, s.parts, s.stops))
end
print(string.format("Lobby parts: %d  Region1: %d chunks, %d studs, %d parts", Scene.count(lobby), #stats, len, total))
