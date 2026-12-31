local process = require("@lune/process")
local Engine = require("./engine")
local World = require("./world")
local roblox = require("@lune/roblox")
local phone = process.args[1] == "phone"
Engine.Epoch = 1766448000
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local me = World.join(1, "Farx")
World.run(2.5)
World.client(me)
World.run(8)
local Tell = World.server("Tell")
local rows = {}
for index, name in { "TailMaster", "Mia", "xX_LongPlayerName_Xx", "Bo", "Ada", "Kai", "Zed", "Noah" } do
	rows[index] = { name, 98540 - index * 6100, index + 10 }
end
World.server("Data").get(me).Week = { Id = 0, Best = 0 }
Tell.to(me, "Boards", { Week = rows, Luck = rows, Pen = rows, Champ = { "TailMaster" } })
World.run(2)
World.snapshot("board", me, { cf = roblox.CFrame.lookAt(roblox.Vector3.new(-190, 11, 48), roblox.Vector3.new(-209, 11, 48)), fov = 60 })
World.snapshot("boardfar", me, { cf = roblox.CFrame.lookAt(roblox.Vector3.new(-165, 9, 56), roblox.Vector3.new(-209, 11, 56)), fov = 70 })
Tell.to(me, "Boards", { Week = {}, Luck = rows, Pen = rows })
World.run(2)
World.snapshot("empty", me, { cf = roblox.CFrame.lookAt(roblox.Vector3.new(-190, 11, 48), roblox.Vector3.new(-209, 11, 48)), fov = 60 })
local card = World.server("Tell")
World.server("Perks").give(me, "Mega", 60)
card.to(me, "Champ", { { Key = "Ultra", Count = 1 }, { Key = "Coins", Count = 128500 } })
World.run(3)
World.snapshot("card", me)
World.module(World.Clients[me], "UI.Modal").shut()
World.server("Data").get(me).Rebirths = 12
World.run(3)
local chip = me.PlayerGui:FindFirstChild("Boosts", true):FindFirstChild("Luck")
local seen = { shut = not me.PlayerGui:FindFirstChild("Champ", true).Visible, luck = chip.Visible and string.find(chip.Left.Text, "^5x 59:") ~= nil }
print("card closed", seen.shut, "luck chip", seen.luck)
World.snapshot("hud", me)
card.to(me, "Champ", { { Key = "Ultra", Count = 1 }, { Key = "Lucky", Count = 3 } })
World.run(3)
World.snapshot("card2", me)
World.write("build/weeklook.json")
print("problems", World.problems())
