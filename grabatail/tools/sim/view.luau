local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local Engine = World.Engine
local CFrame = require("@lune/roblox").CFrame
local zone, phone = process.args[1] or "Savanna", process.args[2] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else nil, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.8)
local Shared = World.game:GetService("ReplicatedStorage").Shared
local Worlds = World.within(World.serverContext, function() return Engine.require(Shared.Worlds) end)
local start = Worlds.Index[zone]
local profile = World.server("Data").get(p)
profile.Runs, profile.Best, profile.Trained = 5, Worlds.List[start].From + 10, 9e12
profile.Gift.Day, profile.Glove, profile.Gloves.Rainbow = World.server("Runs").day(), "Rainbow", true
local ctx = World.client(p)
World.run(1)
local bot = Bot.new(ctx, 0.8)
World.within(ctx, function() bot.Run.begin(start, true) end)
local seen, held, shots, most = {}, 0, 0, 0
local CLASS = { { 0, 5.5 }, { 6.5, 9 }, { 10, 15 }, { 17, 99 } }
World.run(75, 30, function()
	Bot.step(bot, 1 / 30)
	local sim = bot.Run.now()
	if not sim or sim.Phase ~= "Drag" or not sim.Mount then held = 0 return true end
	held += 1 / 30
	if held < 1.3 then return true end
	local mount, camera = sim.Mount, Engine.camera(ctx)
	for index, class in CLASS do
		if mount.Tall >= class[1] and mount.Tall < class[2] and not seen[index] then
			seen[index] = true
			shots += 1
			local look = camera.CFrame.LookVector
			print(string.format("%s tall %.1f scale %.1f gap %.1f pitch %.1f back %.1f fov %.0f", mount.Name, mount.Tall, mount.Scale, mount.S - sim.S, math.deg(math.asin(-look.Y)), (camera.CFrame.Position - sim.Road:point(sim.S, sim.U, 0)).Magnitude, camera.FieldOfView))
			local r, tall, giant = sim.Road, mount.Tall, math.max(mount.Tall * (1 - 1 / mount.Scale), math.min(mount.Tall - 10, 16) * 0.75)
			local gap, u = mount.S - sim.S, sim.U * 0.45 + mount.U * 0.4
			local name = zone .. (if phone then "m" else "") .. index
			World.snapshot(name .. "new", p)
			local eye = r:point(sim.S - 18.5 - gap * 0.2 - giant * 0.5, u * 0.86, 11.6 + tall * 0.42 + gap * 0.1 + giant * 0.85)
			local old = CFrame.lookAt(eye, r:point(mount.S + 5.5 + giant * 0.6, u * 0.74, 0.2 + tall * 0.2))
			print(string.format("   old pitch %.1f", math.deg(math.asin(-old.LookVector.Y))))
			World.snapshot(name .. "old", p, { cf = old, fov = camera.FieldOfView })
		end
	end
	return shots < 4
end)
World.write("build/view" .. zone .. ".json")
print("problems", World.problems())
