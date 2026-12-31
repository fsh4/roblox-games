local World = require("./world")
local roblox = require("@lune/roblox")
World.load("build/game.rbxl", { 1280, 720 }, false)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(2.5)
local c1 = World.client(p1)
local profile = World.server("Data").get(p1)
profile.Runs, profile.Rebirths, profile.Open = 90, 4, true
World.server("Runs").stats(p1)
World.server("Pens").changed(p1)
p1.Character.HumanoidRootPart.CFrame = roblox.CFrame.new(-72, 3, 78)
World.run(1)
local camera = World.game.Workspace.CurrentCamera
for index, row in { { -48, 14, 20 }, { -30, 9, 60 }, { -85, 9, 100 } } do
	World.run(0.2)
	World.snapshot("far" .. index, p1, { cf = roblox.CFrame.lookAt(roblox.Vector3.new(row[1], row[2], row[3]), roblox.Vector3.new(-88, 7, 57)) })
end
World.within(c1, function()
	local admin = World.module(c1, "UI.Admin")
	for _, name in { "open", "Open", "show" } do
		if type(admin[name]) == "function" then
			admin[name]()
			break
		end
	end
end)
World.run(0.6)
print(pcall(World.button, c1, "Admin.Tabs.Luck"))
World.run(0.6)
World.snapshot("admin", p1)
World.write("build/labfar.json")
print("problems", World.problems())
