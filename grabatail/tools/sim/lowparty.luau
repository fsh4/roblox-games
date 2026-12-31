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
World.run(6)
local ctx = World.client(p)
local bot = Bot.new(ctx, 0.9)
local Run = bot.Run
local profile = World.server("Data").get(p)
profile.Runs, profile.Best, profile.Trained, profile.Bar = 9, 42000, 3000, 3
World.server("Runs").offer(p)
World.run(2)
local space = World.game:GetService("Workspace")
local fails = 0
local function check(name, good, extra)
	print((if good then "ok   " else "FAIL ") .. name, extra or "")
	fails += if good then 0 else 1
end
local function call(kind)
	local now = space:GetServerTimeNow()
	space:SetAttribute("EventCalls", string.format("0,0,9999999999,0,1|%d,0,%.2f,%d,0", kind, now + 900, math.floor(now)))
end
call(15)
World.run(4)
local Gym, Low, Settings = World.module(ctx, "Gym"), World.module(ctx, "Low"), World.module(ctx, "UI.Settings")
World.within(ctx, Gym.begin)
World.run(7)
World.snapshot("party", p, { keep = true })
check("the client knows the bonus", Gym.Party == 2, Gym.Party)
space:SetAttribute("PartyFull", true)
World.run(1.2)
World.snapshot("full", p, { keep = true })
World.within(ctx, Gym.stop)
call(16)
World.run(2)
local function lively()
	local count = 0
	for _, item in space:GetDescendants() do
		if (item.ClassName == "ParticleEmitter" or item.ClassName == "Beam" or item.ClassName == "PointLight") and item.Enabled then
			count += 1
		end
	end
	return count
end
local told = {}
local function ride(tag, time)
	World.within(ctx, function()
		Run.begin(1, true)
	end)
	local t, shot = 0, false
	World.run(time, 30, function(dt)
		Bot.step(bot, 1 / 30)
		t += 1 / 30
		local sim = Run.now()
		if sim then
			sim.Grip = sim.Max
			for _, mount in sim.Herd do
				if mount.K > 5 and mount.K % 3 == 0 and not told[mount.K] then
					told[mount.K] = true
					print("k", mount.K, mount.Name, mount.Wait, mount.V, mount.Lane, mount.U)
				end
			end
			if not shot and t > 6 then
				for _, mount in sim.Herd do
					if mount.Wait == 0 and mount.K > 5 and mount.S - sim.S > 50 and mount.S - sim.S < 95 then
						shot = true
						local spot = sim.Road:point(mount.S, mount.U, 3)
						World.snapshot(tag .. "sleep", p)
						World.snapshot(tag .. "near", p, { cf = CFrame.lookAt(spot + Vector3.new(-math.sign(mount.U) * 17, 5, 15), spot) })
						break
					end
				end
			end
		end
	end)
	World.snapshot(tag .. "ride", p)
	print("luck", Run.now() and Run.now().Luck.Wild, "phase", Run.State)
	return shot
end
local full = lively()
World.within(ctx, function()
	Settings.apply({ Music = true, Sound = true, Low = true })
end)
World.run(1.5)
World.snapshot("lowhub", p)
check("fewer moving effects in the lobby", Low.On and lively() < full * 0.5, full .. " -> " .. lively())
check("bloom is off", World.game:GetService("Lighting").Bloom.Enabled == false)
World.within(ctx, function()
	Settings.apply({ Music = true, Sound = true, Low = false })
end)
World.run(0.5)
check("turning it off brings everything back", lively() >= full - 6 and World.game:GetService("Lighting").Bloom.Enabled, lively())
if process.args[2] == "low" then
	World.within(ctx, function()
		Settings.apply({ Music = true, Sound = true, Low = true })
	end)
end
print("a sleeper was seen", ride("r", 22))
print("alive on the road", lively(), "low", Low.On)
World.write(if phone then "build/mlowparty.json" else "build/lowparty.json")
print("problems", World.problems(), "failed", fails)
