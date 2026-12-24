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
local Beast, Mover = World.module(client, "Beast"), World.module(client, "Mover")
Engine.Context = client
local Animals = Engine.require(game:GetService("ReplicatedStorage").Shared.Animals)
local roblox = require("@lune/roblox")
local args = require("@lune/process").args
local from, till = tonumber(args[1]) or 1, tonumber(args[2]) or 99
local scenes = {}
for index = from, math.min(till, #Animals.List) do
	local info = Animals.List[index]
	local folder = Engine.Instance.new("Folder")
	folder.Parent = game:GetService("Workspace")
	local wide = 0
	for frame = 1, 4 do
		local beast = Beast.new(info.Name, 1, folder)
		beast:face("Run")
		wide = math.max(wide, beast.Rig and beast.Rig.width or 0)
		for step = 1, 20 + frame * 4 do
			beast:pose(roblox.CFrame.new((frame - 2.5) * -(info.Rope * 1.1 + 5), 0, 0) * roblox.CFrame.Angles(0, math.rad(60), 0), info.Speed, 0, 0, 1 / 30)
		end
		Mover.flush()
	end
	local items, _, lo, hi = World.pieces(folder)
	table.insert(scenes, { name = "zoo_" .. info.Name, items = items, lo = lo, hi = hi })
end
fs.writeFile("build/zoo" .. from .. ".json", serde.encode("json", scenes))
print("zoo", #scenes, World.problems())
