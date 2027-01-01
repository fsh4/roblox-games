local World = require("./world")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
World.load("build/game.rbxl", { 1280, 720 }, false)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(2)
World.client(p)
p.Character:PivotTo(CFrame.new(40, 3, 60))
local SETS = {
	"Pig:1", "Lion:1,Peacock:1", "Lion:1,Peacock:1,Tiger:1,Unicorn:1,TRex:1,Zebra:1,Penguin:1,Goat:1,RedPanda:1",
	"Fox:1,Dragon:3,Peacock:5", "Chicken:1,Duck:1,Cow:1", "Crocodile:1,Horse:4,Gorilla:1", "StarStag:1,AuroraRay:1,OpalPanther:1", "Whale:1,Shark:1,Octopus:1",
}
for index, set in SETS do
	p:SetAttribute("Worn", set)
	World.run(1.2)
	local r = p.Character.HumanoidRootPart.CFrame
	World.snapshot("back" .. index, p, { cf = CFrame.lookAt(r * Vector3.new(0, 2, 8), r.Position), fov = 45 })
	World.snapshot("side" .. index, p, { cf = CFrame.lookAt(r * Vector3.new(6, 2, 5), r.Position), fov = 45 })
end
World.write("build/tailfan.json")
print("problems", World.problems())
