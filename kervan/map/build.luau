local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")

local Lobby = require("./lobby")
local Road = require("./road_blockout")

local OUT = "build"

local Scene = require("./lib/Scene")

if not fs.isDir(OUT) then
	fs.writeDir(OUT)
end

local lobby = Lobby.build(nil)
local road = Road.build(nil)
local kit = roblox.Instance.new("Folder")
kit.Name = "JourneyKit"

fs.writeFile(OUT .. "/Lobby.rbxm", roblox.serializeModel({ lobby }))
fs.writeFile(OUT .. "/RoadPreview.rbxm", roblox.serializeModel({ road }))
fs.writeFile(OUT .. "/JourneyKit.rbxm", roblox.serializeModel({ kit }))
fs.writeFile(OUT .. "/scene.json", serde.encode("json", { lobby = Scene.of(lobby), road = Scene.of(road) }))

print(string.format("Lobby parts: %d  RoadPreview parts: %d", Scene.count(lobby), Scene.count(road)))
