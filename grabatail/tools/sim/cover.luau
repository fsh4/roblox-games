local process = require("@lune/process")
local World = require("./world")
local Engine = World.Engine
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else nil, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.4)
local copy = World.game:GetService("ReplicatedFirst").First:Clone()
copy.Parent = p:FindFirstChildOfClass("PlayerScripts")
local context = { side = "client", key = "first", player = p, folder = copy }
World.Clients[p] = context
Engine.in_(context, function()
	Engine.run(copy.Cover)
end)
World.run(0.6)
World.snapshot("cover", p)
World.client(p)
local gui, seen = p.PlayerGui.Cover, false
local late = 0
for _ = 1, 200 do
	World.run(0.1)
	if gui.Parent == nil then
		break
	end
	late += 0.1
	if p:GetAttribute("Loaded") ~= 1 and late > 0.25 and not seen then
		seen = true
		World.snapshot("cover2", p)
	end
	assert(p:GetAttribute("Loaded") == 1 or gui.Stage.BackgroundTransparency == 0, "the cover fades before the world is there")
end
World.run(0.5)
World.snapshot("cover3", p)
World.write(if phone then "build/mcover.json" else "build/cover.json")
print("gone", gui.Parent == nil, "after", late, "loaded", p:GetAttribute("Loaded"), "problems", World.problems())
