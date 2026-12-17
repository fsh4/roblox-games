-- Server load probe (cloud): boots the journey services, measures an empty baseline, then spawns 5 bots with
-- camels, 3 mounted riders, 3 gunmen and a jackal pack around a dummy player and measures again: server frame
-- time, physics, and the time each game system takes per second.
-- Run: python3 tools/cloud.py run tools/perf/stress.luau <version>
local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")

local Services = ServerScriptService.Server.Services
Workspace:SetAttribute("Mode", "Journey")
local ES = require(Services.EnemyService)
ES.manual = true
for _, name in { "WorldService", "DataService", "JourneyService", "CamelService", "CargoService", "RoadService", "WeatherService", "CampService", "LifeService", "EnemyService", "HazardService", "BotService", "AdminService" } do
	pcall(require(Services[name]).start)
end
local CS = require(Services.CamelService)
local BS = require(Services.BotService)

local spent = {}
local function wrap(mod, name, key)
	local f = mod[name]
	mod[name] = function(...)
		local t = os.clock()
		local a, b = f(...)
		spent[key] = (spent[key] or 0) + os.clock() - t
		return a, b
	end
end
wrap(CS, "stepCamel", "camels")
wrap(ES, "step", "enemies")
wrap(BS, "step", "bots")
wrap(ES, "stepRaider", "raiders")
wrap(ES, "stepPack", "jackals")

local function measure(secs)
	table.clear(spent)
	local frames, worst, total = 0, 0, 0
	local phys, hb = 0, 0
	local conn = RunService.Heartbeat:Connect(function(dt)
		frames += 1
		total += dt
		worst = math.max(worst, dt)
		phys += Workspace:GetRealPhysicsFPS()
		hb += Stats.HeartbeatTimeMs
	end)
	task.wait(secs)
	conn:Disconnect()
	local out = { string.format("fps %.1f, worst frame %.0f ms, physics fps %.1f, heartbeat %.2f ms", frames / total, worst * 1000, phys / frames, hb / frames) }
	for k, v in spent do
		table.insert(out, string.format("  %s: %.2f ms per second", k, v * 1000 / secs))
	end
	return table.concat(out, "\n")
end

local lines = {}
local base = CFrame.new(3000, 300, 3000)
local floor = Instance.new("Part")
floor.Anchored = true
floor.Size = Vector3.new(600, 2, 600)
floor.CFrame = base * CFrame.new(0, -1, 0)
floor.Parent = Workspace
table.insert(lines, "empty: " .. measure(4))

local me = Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
me:PivotTo(base * CFrame.new(0, 3, 0))
me.Parent = Workspace
local owner = { Character = me, UserId = 999, DisplayName = "Tester" } :: any
ES.extra = function()
	local l = BS.list()
	table.insert(l, owner)
	return l
end
for _ = 1, 5 do
	BS.spawn(owner)
end
BS.mode = "Auto"
for i = 1, 3 do
	task.spawn(function()
		local _, r = ES.spawnRider(me.HumanoidRootPart.Position, false, me.HumanoidRootPart.Position + Vector3.new(60, 0, i * 15))
		if r then
			r.forced = true
		end
	end)
	task.spawn(function()
		local _, r = ES.spawnRaider(me.HumanoidRootPart.Position + Vector3.new(-40, 2, i * 10), { gun = true, target = me.HumanoidRootPart.Position })
		if r then
			r.forced = true
		end
	end)
end
task.wait(3)
local pack = ES.spawnPack(me.HumanoidRootPart.Position, 4, owner)
if pack then
	pack.forced = true
end
local camels = 0
for _ in CS.camels do
	camels += 1
end
table.insert(lines, string.format("spawned: %d bots, %d camels", #BS.list(), camels))
-- the admin walks in a circle so everyone moves
local walking = true
task.spawn(function()
	local a = 0
	while walking do
		a += 0.05
		me.Humanoid:MoveTo((base * CFrame.new(math.cos(a) * 60, 0, math.sin(a) * 60)).Position)
		task.wait(0.1)
	end
end)
local manualWas = ES.manual
table.insert(lines, "loaded: " .. measure(10))
walking = false
ES.manual = manualWas
print(table.concat(lines, "\n"))
return table.concat(lines, "\n")
