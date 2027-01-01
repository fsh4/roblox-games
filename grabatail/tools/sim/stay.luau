local process = require("@lune/process")
local roblox = require("@lune/roblox")
local World = require("./world")
local Engine = World.Engine
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(3)
local ctx = World.client(p)
local Store, Camera, Run = World.module(ctx, "Store"), World.module(ctx, "Camera"), World.module(ctx, "Run")
World.run(8, 30, function()
	return Store.Profile == nil or p:GetAttribute("Loaded") ~= 1
end)
World.run(1)
local gui = Engine.game:GetService("GuiService")
local good, bad = 0, 0
local function check(name, ok)
	if ok then
		good += 1
	else
		bad += 1
		print("FAIL", name)
	end
end
local top, low = p.PlayerGui.TailsHand:FindFirstChild("Stay"), p.PlayerGui.TailsHand:FindFirstChild("StayWhy")
local function why()
	return low:FindFirstChild("Text").Text
end
check("hidden at first", not top.Visible and not low.Visible)
World.within(ctx, function()
	Engine.signal(gui, "MenuOpened"):Fire()
end)
World.run(0.5)
check("shown", top.Visible and low.Visible)
check("no pets, no promise of coins", not string.find(why(), "coins"))
World.snapshot("stay_new", p)
Store.Profile.Pets = { { Id = 1, Name = "Pig", Variant = 2, Size = 1, Level = 1 }, { Id = 2, Name = "Cow", Variant = 1, Size = 1, Level = 1, Barn = true } }
World.within(ctx, function()
	Engine.signal(gui, "MenuOpened"):Fire()
end)
World.run(0.5)
print(why())
check("coins while away", string.find(why(), "coins in 4 hours") ~= nil)
World.snapshot("stay_pets", p)
p:SetAttribute("Night", true)
World.within(ctx, function()
	Engine.signal(gui, "MenuOpened"):Fire()
end)
check("night pass", string.find(why(), "12 hours") ~= nil)
p:SetAttribute("Night", nil)
World.within(ctx, function()
	Engine.signal(gui, "MenuClosed"):Fire()
end)
check("gone", not top.Visible and not low.Visible)
local eye = p.Character:FindFirstChild("Head").CFrame.Position
for name, off in { far = roblox.Vector3.new(0, 34, -61), side = roblox.Vector3.new(58, 30, -25), low = roblox.Vector3.new(0, 8, 69) } do
	World.snapshot("stay_" .. name, p, { cf = roblox.CFrame.new(eye + off, eye) })
end
check("first person in the lobby", p.CameraMinZoomDistance < 1)
local part = p.Character:FindFirstChild("Head")
part.LocalTransparencyModifier = 1
World.within(ctx, function()
	Camera.hold()
end)
check("no first person in a scene", p.CameraMinZoomDistance == 6)
check("body is back", part.LocalTransparencyModifier == 0)
World.run(1.5)
check("lobby gives it back", Run.State == "Hub" and p.CameraMinZoomDistance < 1)
if not phone then
	local humanoid = p.Character:FindFirstChildOfClass("Humanoid")
	Engine.data(humanoid).goal = roblox.Vector3.new(0, 3, 38)
	World.run(3)
	World.key(ctx, "E", true)
	World.run(1)
	check("ride started", Run.State == "Run")
	check("no first person on the road", p.CameraMinZoomDistance == 6)
end
check("problems " .. World.problems(), World.problems() == 0)
print("stay", good, "good,", bad, "failed")
World.write("build/" .. (if phone then "m" else "") .. "stay.json")
