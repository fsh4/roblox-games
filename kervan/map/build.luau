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
local _, stats = Region1.build(kit)

fs.writeFile(OUT .. "/Lobby.rbxm", roblox.serializeModel({ lobby }))
fs.writeFile(OUT .. "/JourneyKit.rbxm", roblox.serializeModel({ kit }))
fs.writeFile(OUT .. "/scene.json", serde.encode("json", { lobby = Scene.of(lobby) }))

local total = 0
for _, s in stats do
	total += s.parts
	print(string.format("%-24s %5d parts", s.id, s.parts))
end
print(string.format("Lobby parts: %d  Region1 kit: %d props, %d parts", Scene.count(lobby), #stats, total))
