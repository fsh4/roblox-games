local process = require("@lune/process")
local Engine = require("./engine")
local World = require("./world")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
if phone then
	Engine.Wide, Engine.High = 844, 390
end
World.run(0.3)
local p1 = World.join(1, "Farem1111")
World.run(0.6)
local Data = World.server("Data")
local profile = Data.get(p1)
profile.Runs, profile.Best, profile.Coins, profile.Trained, profile.Goal = 5, 33500, 60000, 900, 5
World.server("Pens").changed(p1)
World.client(p1)
local now = World.game:GetService("Workspace"):GetServerTimeNow()
profile.Boost = { Luck = 272, Coins = 95 }
World.run(3)
local Tell = World.server("Tell")
local function shot(name, wait)
	World.run(wait)
	World.snapshot(name, p1)
end
Tell.all("News", "Farem1111", { Id = 0, Name = "Tiger", Variant = 4, Size = 2, Odds = 182000 }, 1)
shot("note1", 1)
Tell.all("Toast", "New pet: Zebra")
shot("note2", 0.8)
World.run(4)
Tell.all("Nap", { Id = 1, K = 1, World = 5, Name = "Mermaid", Variant = 2, S = 18240, U = 0, Till = now + 200 })
shot("note3", 1)
World.run(4)
Tell.all("News", "xX_LongestNameEver_Xx", { Id = 0, Name = "WorldSerpent", Variant = 7, Size = 5, Odds = 88000000 }, 1)
shot("note4", 1)
World.write("build/" .. (if phone then "m" else "") .. "notes.json")
print("problems", World.problems())
