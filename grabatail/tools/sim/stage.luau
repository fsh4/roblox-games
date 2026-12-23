local World = require("./world")
World.load("build/game.rbxl", { 1280, 720 }, false)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.6)
local c = World.client(p)
World.run(2)
local Crate, Stage, Animals = World.module(c, "Crate"), World.module(c, "Stage"), nil
local Run = World.module(c, "Run")
World.within(c, function()
	Animals = World.Engine.require(World.game:GetService("ReplicatedStorage").Shared.Animals)
end)
local sizes = {}
for round = 1, 24 do
	local list = {}
	for index = 1, 3 do
		local info = Animals.List[(round * 3 + index) % 12 + 1]
		table.insert(list, { Pet = { Id = round * 10 + index, Name = info.Name, Variant = (round + index) % 7 + 1, Size = index, Odds = 4 ^ index }, How = "Pen", Sold = 0, Count = {} })
	end
	Run.State = "Result"
	World.within(c, function()
		Crate.play(list, function() end)
	end)
	for _ = 1, 60 do
		World.within(c, function()
			if Crate.On then
				World.key(c, "Space", true)
			end
		end)
		World.run(0.2, 30)
		if not Crate.On then
			break
		end
	end
	World.within(c, Crate.clear)
	World.run(0.2, 30)
	table.insert(sizes, #Stage.Folder:GetDescendants())
end
print("stage parts after every show", table.concat(sizes, " "))
print("on", Crate.On, "problems", World.problems())
