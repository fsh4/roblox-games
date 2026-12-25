local World = require("./world")
local Bot = require("./bot")
local roblox = require("@lune/roblox")
local Engine = World.Engine
World.load("build/game.rbxl", { 844, 390 }, true)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(2)
local ctx = World.client(p)
local bot = Bot.new(ctx, 0.6)
local Run, Result, Modal, Menu, Kit, Store = bot.Run, World.module(ctx, "UI.Result"), World.module(ctx, "UI.Modal"), bot.Menu, World.module(ctx, "UI.Kit"), World.module(ctx, "Store")
local camera = Engine.game:GetService("Workspace"):FindFirstChildOfClass("Camera")
local gui = p.PlayerGui
local failed = 0
local function check(name, ok, extra)
	failed += if ok then 0 else 1
	print(if ok then "ok  " else "FAIL", name, extra or "")
end
local function whole()
	local why
	World.within(ctx, function()
		why = Menu.wrong(true)
	end)
	return Run.State == "Hub" and Menu.free() and why == nil, tostring(why) .. " " .. Run.State
end
local function ride(until_)
	World.run(8, 30, function()
		return Store.Offers == nil or Run.State ~= "Hub"
	end)
	World.within(ctx, function()
		Run.begin(1, true)
	end)
	World.run(60, 30, function()
		Bot.step(bot, 1 / 30)
		local sim = Run.now()
		if sim and Run.State == "Run" and sim.Phase ~= "Over" then
			sim.Grip = 0
		end
		return not Result.shown()
	end)
end
check("a new player starts with little", not gui:FindFirstChild("Events", true).Visible)
ride()
check("result card up", Result.shown())
World.run(1)
World.snapshot("card", p)
World.write("build/card.json")
World.within(ctx, function()
	World.button(ctx, "Tails.Outside")
end)
World.run(1.5)
local ok, why = whole()
check("a tap beside the card goes home", ok, why)
check("events stay away after the first ride", not gui:FindFirstChild("Events", true).Visible)
World.run(20)
ride()
World.run(22)
ok, why = whole()
check("left alone the card goes home", ok, why)
World.within(ctx, function()
	World.module(ctx, "UI.Shop").open("Gloves")
	Modal.Current.Root.Visible = false
end)
World.run(2)
ok, why = whole()
check("a lost window is cleared", ok, why)
camera.ViewportSize = roblox.Vector2.new(60, 60)
World.run(1.5)
camera.ViewportSize = roblox.Vector2.new(844, 390)
World.run(1.5)
ok, why = whole()
check("size follows the screen without a signal", ok and Kit.size("Hud") > 0.34, Kit.size("Hud"))
for _, name in { "Options", "Stats", "Places", "Side", "Events" } do
	local item = gui:FindFirstChild(name, true)
	if item then
		item.Visible = false
	end
end
Kit.Gui.Enabled = false
World.run(1.5)
ok, why = whole()
check("hidden groups come back", ok and Kit.Gui.Enabled, why)
print("failed", failed, "faults", World.module(ctx, "Guard").Count)
