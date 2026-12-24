local process = require("@lune/process")
local World = require("./world")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.Watch = true
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(2)
local ctx = World.client(p)
local Run, Crate = World.module(ctx, "Run"), World.module(ctx, "Crate")
local Guard = World.module(ctx, "Guard")
local bad = 0
local function check(name, ok, got)
	if not ok then
		bad += 1
		print("FAIL", name, got)
	end
end
local profile = World.server("Data").get(p)
profile.Runs, profile.Best, profile.Trained = 9, 42000, 9e8
World.run(1)
local name, step, mode = process.args[2] or "TRex", tonumber(process.args[3] or "0.2"), process.args[4]
local variant = tonumber(process.args[5] or "1")
if mode == "short" then
	profile.Set.Scenes = { [name] = 5 }
	World.server("Shop")
	World.within(ctx, function()
		World.module(ctx, "Store").Profile.Set.Scenes = { [name] = 5 }
	end)
end
local out = "build/film_" .. name .. ".json"
local tag = string.sub(name, 1, 3) .. (if mode == "short" then "s" else "c")
World.within(ctx, function()
	Run.State = "Result"
	World.module(ctx, "UI.Menu").show(false)
	Crate.play({ { Pet = { Id = 1, Name = name, Variant = variant, Size = 1, Odds = 9000 }, How = "Pen", Sold = 0, New = mode ~= "short" } }, function() end)
end)
check("crate on", Crate.On)
World.run(tonumber(process.args[7] or "0"), 30)
for n = 1, tonumber(process.args[6] or "60") do
	World.run(step, 30)
	World.snapshot(string.format("%s%02d", tag, n), p)
end
World.write(out)
print(Guard.Last or "no faults")
print(name, "failed", bad, "problems", World.problems())
