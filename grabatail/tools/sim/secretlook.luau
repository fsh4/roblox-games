local process = require("@lune/process")
local World = require("./world")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local me = World.join(1, "Farx")
World.run(2.5)
local ctx = World.client(me)
local profile, Pens = World.server("Data").get(me), World.server("Pens")
profile.Runs, profile.Rebirths, profile.Open, profile.Slots = 90, 11, true, 6
for index, row in { { "Reindeer", 4, 5 }, { "Mammoth", 11, 5 }, { "Pig", 1, 1 }, { "Lion", 7, 2 }, { "Cow", 2, 1 }, { "Mystery", 1, 1 } } do
	table.insert(profile.Pets, { Id = 100 + index, Name = row[1], Variant = row[2], Size = row[3], Odds = 5000 })
end
World.server("Runs").stats(me)
Pens.changed(me)
local Layout = World.within(World.serverContext, function()
	return World.Engine.require(World.game:GetService("ReplicatedStorage").Shared.Pens)
end)
local index = me:GetAttribute("Pen")
local home = Layout.at(index)
me.Character.HumanoidRootPart.CFrame = home * CFrame.new(0, 3, -16)
World.run(3)
local camera = World.game.Workspace.CurrentCamera
local root = me.Character.HumanoidRootPart
local function shot(name, at, to)
	local flat = Vector3.new(to.X - at.X, 0, to.Z - at.Z).Unit
	local eye = at - flat * 13 + Vector3.new(0, 5, 0)
	local view = CFrame.lookAt(home * eye, home * (at + Vector3.new(0, 4, 0) + flat * 6))
	root.CFrame = CFrame.lookAt(home * at, home * (at + flat))
	for _ = 1, 45 do
		camera.CFrame = view
		World.run(1 / 30, 30)
	end
	World.snapshot(name, me, { cf = view, fov = 70 })
end
local MID = Vector3.new(0, 3, 18)
shot("front", Vector3.new(0, 3, -34), MID)
shot("side", Vector3.new(44, 3, -10), MID)
shot("under", Vector3.new(3, 3, 0), MID)
shot("far", Vector3.new(0, 3, -75), MID)
shot("back", Vector3.new(-40, 3, 40), MID)
local guest
for _, one in World.module(ctx, "Pen").List[index].Guests do
	if one.Pet.Name == "Mystery" then
		guest = one
	end
end
print("ghost", guest.Beast.Ghost, guest.Beast.Core.Position, camera.CFrame.Position)
World.snapshot("whole", me, { cf = CFrame.lookAt(home * Vector3.new(26, 26, -34), home * Vector3.new(0, 16, 18)), fov = 60 })
World.within(ctx, function()
	camera.CFrame = CFrame.lookAt(home * Vector3.new(0, 14, -26), guest.Beast.Core.Position)
	print("pat", World.module(ctx, "Pen").pat(if phone then 422 else 640, if phone then 195 else 360), guest.Beast.Mood)
end)
World.run(0.2)
World.snapshot("pat", me, { cf = CFrame.lookAt(home * Vector3.new(0, 14, -26), guest.Beast.Core.Position), fov = 60 })
World.run(2)
print("calm again", guest.Beast.Mood)
World.within(ctx, function()
	World.module(ctx, "UI.Pets").open()
end)
World.run(1)
World.snapshot("pets", me)
World.button(ctx, "Pets.Pet106")
World.run(1)
World.snapshot("petside", me)
World.within(ctx, function()
	local root = World.module(ctx, "UI.Kit").Top
	World.module(ctx, "UI.PetInfo").show(guest.Pet, root:FindFirstChild("Pet106", true))
end)
World.run(0.6)
World.snapshot("info", me)
World.within(ctx, function()
	World.module(ctx, "UI.PetInfo").hide()
	World.module(ctx, "UI.Admin").open()
end)
World.run(0.6)
pcall(World.button, ctx, "Admin.Tabs.Spawn")
World.run(0.6)
World.snapshot("admin", me)
pcall(World.button, ctx, "Admin.Mystery")
World.run(0.6)
World.snapshot("adminpick", me)
World.write(if phone then "build/msecretlook.json" else "build/secretlook.json")
print("problems", World.problems())
