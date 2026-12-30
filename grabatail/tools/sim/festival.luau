local process = require("@lune/process")
local roblox = require("@lune/roblox")
local World = require("./world")
local Engine = require("./engine")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(6)
local ctx = World.client(p)
local space = World.game:GetService("Workspace")
local profile = World.server("Data").get(p)
profile.Runs, profile.Best, profile.Trained, profile.Coins = 9, 42000, 3000, 1e6
local now = space:GetServerTimeNow()
space:SetAttribute("EventCalls", string.format("0,0,%.1f,0,1|9,0,%.1f,%d,0|8,0,%.1f,%d,0", now + 900, now + 300, math.floor(now) + 1, now + 300, math.floor(now) + 1))
World.run(4)
local function put(at, to)
	p.Character.HumanoidRootPart.CFrame = CFrame.lookAt(at, to)
end
local SITE = Vector3.new(0, 0, 72)
local function shot(name, from, to)
	World.snapshot(name, p, { cf = CFrame.lookAt(from, to) })
end
put(Vector3.new(6, 3, 66), Vector3.new(0, 3, 72))
World.run(0.4)
shot("jarwide", Vector3.new(20, 12, 46), SITE + Vector3.new(0, 7, 0))
shot("jarnear", Vector3.new(12, 6, 56), SITE + Vector3.new(0, 5, 0))
Engine.Context = ctx
World.within(ctx, function()
	World.module(ctx, "Net").send("JarGive", space:GetAttribute("JarId"), 4)
end)
for i = 1, 4 do
	World.run(0.45)
	shot("jartoss" .. i, Vector3.new(15, 7, 56), SITE + Vector3.new(0, 5, 0))
end
World.run(1)
shot("jarfull", Vector3.new(15, 8, 52), SITE + Vector3.new(0, 6, 0))
local folder = space:FindFirstChild("PetEscape")
local pets = folder:GetChildren()
for i = 1, 3 do
	local at = pets[i].CFrame.Position
	shot("pet" .. i, at + Vector3.new(4, 7, 9), at)
end
Engine.Context = World.serverContext
for _, pet in pets do
	local spot = pet.CFrame.Position
	if spot.Z < 60 or spot.Z > 110 or p:GetAttribute("PetThrow") then
		continue
	end
	for _ = 1, 2 do
		put(pet.CFrame.Position + Vector3.new(2.5, 1.7, 0), pet.CFrame.Position + Vector3.new(0, 1.7, 0))
		World.run(0.1)
	end
	Engine.signal(pet.PetEscapeThrow, "PromptButtonHoldBegan"):Fire(p)
	World.run(1.2)
	Engine.signal(pet.PetEscapeThrow, "Triggered"):Fire(p)
	World.run(0.1)
	World.run(0.3)
	print("throw", spot, p:GetAttribute("PetThrow"))
end
local at = p.Character.HumanoidRootPart.CFrame.Position
for i = 1, 6 do
	World.run(0.7)
	shot("throw" .. i, at + (Vector3.new(0, at.Y, 7) - at).Unit * 11 + Vector3.new(6, 5, 0), at + Vector3.new(0, 1, 0))
end
World.run(0.5)
space:SetAttribute("EventCalls", string.format("0,0,%.1f,0,1", now + 900))
for i = 1, 5 do
	World.run(1.2)
	shot("open" .. i, Vector3.new(26, 14, 40), SITE + Vector3.new(0, 10, 0))
end
World.write(if phone then "build/mfestival.json" else "build/festival.json")
print("problems", World.problems())
