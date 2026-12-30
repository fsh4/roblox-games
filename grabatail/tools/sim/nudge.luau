local process = require("@lune/process")
local World = require("./world")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.6)
local profile = World.server("Data").get(p)
profile.Coins, profile.Runs, profile.Best = 400, 12, 3120
World.server("Pens").changed(p)
local ctx = World.client(p)
World.run(4)
local Nudge = World.module(ctx, "UI.Nudge")
local ups, first, was = 0, nil, false
World.run(8, 30, function()
	return nil
end)
World.server("Money").tell(p, { Coins = 60000 })
profile.Coins = 60000
local t = 0
World.run(14, 30, function()
	t += 1 / 30
	local up = Nudge.up()
	if up and not was then
		ups += 1
		first = t
	elseif was and not up then
		print("gone after", t - first)
	end
	if up and t - first > 0.6 and t - first < 0.64 then
		World.snapshot("nudge", p)
	end
	was = up
end)
World.write(if phone then "build/mnudge.json" else "build/nudge.json")
print("shown", ups, "problems", World.problems())
