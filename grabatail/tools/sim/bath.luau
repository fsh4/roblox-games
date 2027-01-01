local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(1)
local profile = World.server("Data").get(p)
profile.Runs, profile.Best, profile.Trained, profile.Bar, profile.Rebirths, profile.Potions = 9, 42000, 3000, 3, 10, {}
profile.Set.Low = true
local ctx = World.client(p)
World.run(6)
local bot = Bot.new(ctx, 0.9)
local Run, Settings = bot.Run, World.module(ctx, "UI.Settings")
World.server("Runs").offer(p)
World.run(2)
local space = World.game:GetService("Workspace")
local fails = 0
local function check(name, good, extra)
	print((if good then "ok   " else "FAIL ") .. name, if extra == nil then "" else extra)
	fails += if good then 0 else 1
end
local function placed(item)
	local good, at = pcall(function()
		return item.CFrame.Position
	end)
	return not good or (at.Y == 0 and at.Z == 0)
end
local function near(name)
	local count = 0
	for _, item in space:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 1 and placed(item) and item.Size.Magnitude < 40 then
			count += 1
			print(name, item:GetFullName(), item.Size)
		end
	end
	return count
end
check("low performance is on", World.module(ctx, "Low").On)
check("nothing piles up on the start line", near("pile") == 0)
World.within(ctx, function()
	Settings.apply({ Music = true, Sound = true, Low = process.args[2] == "low" })
end)
local now = space:GetServerTimeNow()
space:SetAttribute("EventCalls", string.format("0,0,9999999999,0,1|17,0,%.2f,%d,0", now + 900, math.floor(now)))
World.run(6)
World.snapshot("hub", p)
World.snapshot("duck", p, { cf = CFrame.lookAt(Vector3.new(0, 14, 0), Vector3.new(0, 60, 150)) })
World.within(ctx, function()
	Run.begin(1, true)
end)
local shots, t, had = {}, 0, 0
local Bottles = World.module(ctx, "Bottles")
World.run(40, 30, function(dt)
	Bot.step(bot, 1 / 30)
	t += 1 / 30
	local sim = Run.now()
	if sim then
		sim.Grip = sim.Max
		local part = space:FindFirstChild("Bottle")
		local gui = part and part:FindFirstChildOfClass("BillboardGui")
		if gui and gui.Enabled then
			if not shots.far then
				shots.far = true
				World.snapshot("far", p)
			end
			if -part.CFrame.Position.Z - sim.S < 62 and not shots.near then
				shots.near = true
				World.snapshot("near", p)
			end
			if sim.Mount then
				sim.Mount.U = sim.Mount.U + (Bottles.Side() - sim.Mount.U) * 0.2
			end
		end
		if t > 7 and not shots.ride then
			shots.ride = true
			World.snapshot("ride", p)
		end
	end
end)
for _, count in profile.Potions do
	had += count
end
check("the bubble showed on the road", shots.far == true)
check("riding into it gives a potion", had >= 1, had)
World.write(if phone then "build/mbath.json" else "build/bath.json")
print("problems", World.problems(), "failed", fails)
