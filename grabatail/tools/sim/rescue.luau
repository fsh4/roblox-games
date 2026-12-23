local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local roblox = require("@lune/roblox")
local Engine = World.Engine
local part, parts = tonumber(process.args[1] or 1), tonumber(process.args[2] or 1)
World.load("build/game.rbxl", { 844, 390 }, true)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(2)
local ctx = World.client(p)
local bot = Bot.new(ctx, 0.6)
local Run, Result, Modal, Store = bot.Run, World.module(ctx, "UI.Result"), World.module(ctx, "UI.Modal"), World.module(ctx, "Store")
World.server("Data").get(p).Runs = 5
local FAULTS = {
	{ "Lobby", "step" }, { "Pen", "step" }, { "Guide", "step" }, { "Others", "step" }, { "Crate", "play" }, { "Crate", "step" }, { "Crate", "clear" }, { "UI.Reveal", "show" },
	{ "UI.Result", "show" }, { "Camera", "release" }, { "Others", "best" }, { "Beast", "new", true }, { "Rider", "new", true }, { "UI.Hud", "start", true }, { "UI.Hud", "live" }, { "Sky", "set" },
	{ "UI.Hud", "stop" }, { "RoadView", "reset", true }, { "Mover", "flush" }, { "Avatar", "rest" }, { "Avatar", "set", true }, { "Stage", "show" }, { "Stage", "step" }, { "Stage", "hide" }, { "UI.Reveal", "open" }, { "UI.Reveal", "done" },
	{ "UI.Wipe", "close" }, { "Camera", "step" }, { "Pen", "refresh" }, { "Runs", "stats", server = true }, { "Tell", "to", server = true, only = "Result" }, { "Money", "add", server = true },
	{ "Character", "gone", act = function()
		p.Character:Destroy()
	end }, { "Clock", "spikes", act = function()
		for _ = 1, 4 do
			Engine.step(2.5)
		end
	end },
}
local box = p.PlayerGui:FindFirstChild("Result", true)
local bad, count = 0, 0
for index, fault in FAULTS do
	if index % parts ~= part % parts then
		continue
	end
	count += 1
	World.run(6, 30, function()
		return Store.Offers == nil or Run.State ~= "Hub"
	end)
	local module = if fault.act then {} elseif fault.server then World.server(fault[1]) else World.module(ctx, fault[1])
	local good = module[fault[2]]
	local function snap()
		if fault.act then
			return
		end
		module[fault[2]] = function(...)
			if fault.only and select(2, ...) ~= fault.only then
				return good(...)
			end
			error("broken on purpose")
		end
	end
	if fault[3] then
		snap()
	end
	World.within(ctx, function()
		Run.begin(1, true)
	end)
	World.run(2)
	if not fault[3] then
		snap()
	end
	local pressed = false
	World.run(40, 30, function()
		Bot.step(bot, 1 / 30)
		local sim = Run.now()
		if sim and Run.State == "Run" and sim.Phase ~= "Over" then
			sim.Grip = 0
		end
		return not box.Visible and Run.State ~= "Hub" and not (fault.act and Run.State == "Result")
	end)
	if fault.act then
		fault.act()
	end
	World.run(9, 30, function()
		return not box.Visible
	end)
	if box.Visible then
		pressed = true
		World.within(ctx, function()
			Result.hide()
			Result.Home()
		end)
	end
	World.run(12)
	if not p.Character or not p.Character:FindFirstChild("HumanoidRootPart") then
		bad += 1
		print("DEAD", fault[1], "no character")
		World.run(5)
		continue
	end
	local humanoid = p.Character:FindFirstChildOfClass("Humanoid")
	local root = p.Character.HumanoidRootPart
	World.within(ctx, Modal.shut)
	local ui, state, speed = bot.Menu.free(), Run.State, humanoid.WalkSpeed
	local loose = not root.Anchored
	Engine.data(humanoid).goal = roblox.Vector3.new(-56, 3, 50)
	World.run(10, 30, function()
		return Modal.Current == nil
	end)
	local shop = Modal.Current ~= nil
	local ok = state == "Hub" and ui and speed >= 20 and loose and shop
	bad += if ok then 0 else 1
	print(if ok then "ok  " else "DEAD", fault[1] .. "." .. fault[2], "button", pressed, "state", state, "ui", ui, "speed", speed, "free", loose, "shop", shop)
	module[fault[2]] = good
	World.within(ctx, Modal.shut)
	Engine.data(humanoid).goal = roblox.Vector3.new(0, 3, 62)
	if not ok then
		World.run(20)
		if Run.State ~= "Hub" then
			World.within(ctx, function()
				Run.State = "Result"
				Run.home()
			end)
		end
	end
	World.run(4)
end
print("faults", count, "dead", bad)
