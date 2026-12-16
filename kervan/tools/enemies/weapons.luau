-- Preview of the weapons' ground looks: lune run tools/enemies/weapons.luau
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Scene = require("../../map/lib/Scene")
local Items = require("../../src/shared/Items")
local f = roblox.Instance.new("Folder")
local x = 0
for _, id in { "Club", "Scimitar", "Flintlock", "OldSword", "Torch" } do
	local m = Items.build(id, { anchored = true })
	for _, p in m:GetChildren() do
		p.CFrame = roblox.CFrame.new(x, 0, 0) * p.CFrame
		p.Parent = f
	end
	x += 2.5
end
fs.writeFile("build/scene_weapons.json", serde.encode("json", { o = Scene.of(f) }))
