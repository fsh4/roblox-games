local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local phone, skill = process.args[1] == "phone", tonumber(process.args[2]) or 0.9
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(6)
local ctx = World.client(p)
local bot = Bot.new(ctx, skill, phone)
local Run, profile = bot.Run, World.server("Data").get(p)
local Runs = World.server("Runs")
profile.Runs, profile.Best, profile.Trained = 9, 9000, 3000
local workspace = World.game:GetService("Workspace")
local now = workspace:GetServerTimeNow()
workspace:SetAttribute("EventCalls", string.format("0,0,%.2f,0,1|11,0,%.2f,%d,0", now + 1000, now + 1000, now // 1))
World.run(1)
Runs.offer(p)
World.run(2)
local failed = 0
local function check(name, ok, note)
	print(if ok then "ok  " else "FAIL", name, note or "")
	failed += if ok then 0 else 1
end
World.snapshot("chub", p)
local seen, worst, step, tamed = {}, 0, 0, nil
local function shot(name)
	if not seen[name] then
		seen[name] = true
		World.snapshot(name, p)
	end
end
for ride = 1, 4 do
	World.within(ctx, function()
		Run.begin(1, true)
	end)
	local after = nil
	local stop = false
	local function each(dt)
		dt = dt or 1 / 30
		local sim = Run.now()
		if not sim or sim.Phase == "Over" then
			return
		end
		Bot.step(bot, dt)
		if ride <= 2 then
			sim.Grip = sim.Max
		end
		local live = Runs.Live[p]
		if not seen.party and live then
			check("ride one knows the party", sim.Conga == true)
			seen.party = true
		end
		if live and sim.Phase == "Drag" then
			step += 1
			worst = math.max(worst, math.abs(live.Line - sim.Line))
			if sim.K >= 5 then
				shot("cline")
			end
			if sim.Line >= 3 then
				shot("cmid")
			end
			if sim.Line >= 7 and not sim.Danced then
				shot("cseven")
			end
			if sim.Danced and not after then
				after, tamed = sim.Clock, sim.K
				check("server gave the pet too", live.Danced)
			end
			for _, at in { 0.1, 0.7, 1.6 } do
				if after and sim.Clock > after + at then
					shot("cwin" .. at * 10)
				end
			end
		elseif sim.Phase == "Leap" and sim.Line >= 4 and sim.T and sim.T > 0.2 then
			shot("cair")
		end
		if after and sim.Clock > after + 6 then
			stop = true
		end
	end
	for _ = 1, 150 do
		if not stop then
			World.run(1, 30, each)
		end
	end
	if tamed then
		break
	end
	World.run(4)
end
check("someone finished the line", tamed ~= nil, step)
check("line counts stay together", worst <= 2, worst)
local kinds = 0
for _ in seen do
	kinds += 1
end
print("shots", kinds, "failed", failed)
World.write(if phone then "build/mconga.json" else "build/conga.json")
print("problems", World.problems())
