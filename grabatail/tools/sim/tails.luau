local process = require("@lune/process")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local World = require("./world")
local Engine = World.Engine
World.load("build/game.rbxl", { 640, 400 }, true)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.8)
local c1 = World.client(p)
World.run(1)
local shared = World.game:GetService("ReplicatedStorage").Shared
local names = {}
local from, to = tonumber(process.args[1]), tonumber(process.args[2])
local wanted = "Pig"
for _, context in { c1, World.serverContext } do
	World.within(context, function()
		Engine.require(shared.Herd).pick = function()
			return wanted, 1
		end
		if context == c1 then
			for _, info in Engine.require(shared.Animals).List do
				table.insert(names, info.Name)
			end
		end
	end)
end
local scale = tonumber(process.args[3])
for index = from, math.min(to, #names) do
	wanted = names[index]
	local Run = World.module(c1, "Run")
	World.within(c1, function()
		Run.begin(1, true)
	end)
	World.run(2.2)
	World.within(c1, Run.tap)
	World.run(1.4)
	local sim = Run.now()
	if scale and sim.Mount then
		sim.Mount.Goal, sim.Mount.Step = scale, 9
		World.run(1.2)
	end
	local hands = p.Character.RightHand.CFrame.Position
	local tail, body, far
	local at = hands + Vector3.new(0, 0, -3)
	World.snapshot("tail" .. index .. wanted, p, { cf = CFrame.lookAt(at + Vector3.new(9 * (scale or 1) ^ 0.7, 3, 3), at) })
	sim.Phase = "Drag"
	sim:over("Grip")
	World.within(c1, function() sim.Dead = true end)
	World.run(7)
end
World.write("build/tails" .. from .. ".json")
print(from, "problems", World.problems())
