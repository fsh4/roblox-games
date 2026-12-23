local fs = require("@lune/fs")
local serde = require("@lune/serde")
local World = require("./world")
local Engine = World.Engine
local game = World.load("build/game.rbxl")
World.boot()
local player = World.join(1, "Farx")
World.run(0.6)
local client = World.client(player)
World.run(0.3)
local Beast, Mover, Animals = World.module(client, "Beast"), World.module(client, "Mover"), nil
Engine.Context = client
Animals = Engine.require(game:GetService("ReplicatedStorage").Shared.Animals)
local roblox = require("@lune/roblox")
local only = require("@lune/process").args[1] or ""
local scenes = {}
for index, info in Animals.List do
	for variant, kind in Animals.Variants do
		if only ~= "" and not string.find(only, kind.Id) then
			continue
		end
		local folder = Engine.Instance.new("Folder")
		folder.Parent = game:GetService("Workspace")
		local beast = Beast.new(info.Name, variant, folder)
		beast:face("Run")
		for _ = 1, 3 do
			beast:pose(roblox.CFrame.new(), 0, 0, 0, 0.12)
			Mover.flush()
		end
		local items, _, lo, hi = World.pieces(folder)
		table.insert(scenes, { name = "_a_" .. kind.Id .. "_" .. index - 1, items = items, lo = lo, hi = hi })
	end
end
fs.writeFile("build/cards.json", serde.encode("json", scenes))
print("cards", #scenes, World.problems())
