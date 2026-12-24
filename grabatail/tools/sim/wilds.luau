local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(2)
local ctx = World.client(p)
local bot = Bot.new(ctx, 0.9)
local Run = bot.Run
local profile = World.server("Data").get(p)
profile.Runs, profile.Best, profile.Trained = 9, 42000, 3000
World.server("Runs").offer(p)
World.run(1)
local index = tonumber(process.args[2] or process.args[1]) or 1
World.within(ctx, function()
	World.module(ctx, "Store").Profile.Runs = 9
	Run.begin(index)
end)
World.run(1)
Run.now().Luck.Boost = 60
local shots, seen = 0, {}
local roblox = require("@lune/roblox")
local held, was = 0, nil
local function shot(name, mount)
	if not seen[name] then
		seen[name] = true
		local options
		if mount then
			local r = Run.road()
			local at = r:point(mount.S, mount.U, 3)
			options = { cf = roblox.CFrame.lookAt(r:point(mount.S - 26, mount.U * 0.2, 11), at), fov = 55 }
		end
		World.snapshot(name .. index, p, options)
		print(name, string.format("%.0f", Run.now().S), World.problems())
	end
end
local after = {}
local woke
World.run(70, 30, function()
	Bot.step(bot, 1 / 30)
	local sim = Run.now()
	if not sim or Run.State ~= "Run" then
		return false
	end
	sim.Grip = sim.Max
	for _, mount in sim.Herd do
		if mount.Wait == 0 and mount.S - sim.S < 118 then
			shot("rest", mount)
		elseif mount.Wait and mount.Wait > 0.16 and mount.Wait < 0.3 then
			shot("startle", mount)
		elseif mount.Wait and mount.Wait > 0.8 then
			shot("run", mount)
		elseif mount.Chase and mount.S > sim.S + 3 and mount.S < sim.S + 12 then
			shot("chase")
		end
	end
	held = if sim.Lock and sim.Lock == was then held + 1 else 0
	was = sim.Lock
	if sim.Phase == "Drag" and sim.Lock and sim.Cool == 0 and held > 4 then
		shot(if sim.Sweet then "sweet" else "hop")
	end
	if sim.Phase == "Leap" and sim.LeapT > 0.6 and sim.Lock then
		shot("air")
	end
end)
World.write(if phone then "build/mwilds" .. index .. ".json" else "build/wilds" .. index .. ".json")
print("problems", World.problems(), "S", Run.now() and Run.now().S)
