-- v28 cloud test: a sandstorm you feel, jackals that never let the night go quiet and chase a fleeing rider, and
-- stud-block oases whose ponds hold real Terrain water.
-- Run: python3 tools/cloud.py run tests/step21_storm.luau <version>
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local Shared = ReplicatedStorage.Shared
local Weather = require(Shared.Weather)
local Enemies = require(Shared.Enemies)
local Water = require(Shared.Water)
local Sounds = require(Shared.Sounds)
local Cargo = require(Shared.Cargo)

-- inventory and sounds
check("the bag holds 3", Cargo.HOLDERS.Bag.slots == 3)
check("the storm has its own recording", Sounds.WEATHER.storm[1].id == 140722422545813)
check("fear is a quiet heartbeat, no breathing", Sounds.PANIC.heart ~= nil and Sounds.PANIC.breath == nil and Sounds.PANIC.volume <= 0.2)
check("one low rumble under an enemy close by", #Sounds.DREAD == 1 and Sounds.DREAD[1].volume <= 0.25)

-- sandstorm
local storm = Weather.get("Sandstorm")
check("a sandstorm slows the camel more", storm.camel <= 0.6)
check("the wind is level and pushes", math.abs(Weather.WIND.Y) < 1e-6 and math.abs(Weather.WIND.Magnitude - 1) < 1e-6 and Weather.PUSH > 0 and Weather.GUST > 1)
local into = Weather.exposure(1, false, -Weather.WIND)
local away = Weather.exposure(1, false, Weather.WIND)
check("facing into the storm gets more sand in the eyes than turning away", into > away and into <= 1 and away > 0, into .. " / " .. away)
check("under a roof no sand reaches you", Weather.exposure(1, true, -Weather.WIND) == 0)
check("no storm, no sand", Weather.exposure(0, false, -Weather.WIND) == 0)

-- jackals: a fresh pair when the night's lot is gone early
check("night left: 2 hours at 03:30, 7.5 at 22:00, none by day", Enemies.nightLeft(3.5) == 2 and Enemies.nightLeft(22) == 7.5 and Enemies.nightLeft(12) == 0)
check("all dead, night young, everyone fine: a pair comes", Enemies.refill(0, 0, 0.9, 22))
check("not while some are still out there", not Enemies.refill(0, 1, 0.9, 22) and not Enemies.refill(2, 0, 0.9, 22))
check("not when someone is badly hurt", not Enemies.refill(0, 0, 0.15, 22))
check("not with dawn close", not Enemies.refill(0, 0, 0.9, 5))

local ES = require(ServerScriptService.Server.Services.EnemyService)
ES.paused = true
local S = ES.state
S.leftJackals, S.sentJackals, S.refillAt = 0, true, nil
local t0 = 1000
check("the refill waits a little first", ES.refillStep({}, 22, t0) == false and S.refillAt ~= nil and S.leftJackals == 0)
local due = S.refillAt
check("then two more are on their way", ES.refillStep({}, 22, due + 0.1) == true and S.leftJackals == Enemies.REFILL.count and S.nextJackals <= due + 8)
S.leftJackals, S.sentJackals, S.refillAt = 0, false, nil
check("no refill on a night that sent none", ES.refillStep({}, 22, t0) == false and S.refillAt == nil)

-- jackals chase a fast rider
local J = Enemies.JACKAL
check("a galloping camel is chased, a walking one is not", J.chaseFrom > 16 and J.chaseFrom < 34 and J.chaseUntil < J.chaseFrom)
check("they sprint faster than they trot but tire", J.sprint > J.speed and J.sprintFor > 0 and J.tired > 0)
local tpos, vel = Vector3.new(0, 0, 0), Vector3.new(0, 0, -30)
local a, b = Enemies.chasePoint(tpos, vel, 1), Enemies.chasePoint(tpos, vel, 2)
check("the pack runs ahead of the rider, on both flanks", a.Z < 0 and b.Z < 0 and a.X * b.X < 0, tostring(a) .. " | " .. tostring(b))
check("a standing target is run straight at", Enemies.chasePoint(tpos, Vector3.zero, 1) == tpos)

-- oases: stud blocks, terrain ponds
local kit = ServerStorage.JourneyKit.Region1
local function count(m)
	local studs, discs, markers = 0, 0, 0
	for _, d in m:GetDescendants() do
		if d:IsA("Part") then
			if d.Name == "Water" and d:GetAttribute("Terrain") then
				markers += 1
			elseif d.Shape == Enum.PartType.Block and d.TopSurface == Enum.SurfaceType.Studs and d.Size.Y <= 1.3 then
				studs += 1
			elseif d.Shape == Enum.PartType.Cylinder and d.Size.X <= 0.5 and d.Size.Y >= 6 then
				discs += 1
			end
		end
	end
	return studs, discs, markers
end
for _, name in { "WellOasis", "MarketOasis", "MillOasis" } do
	local studs, discs, markers = count(kit[name])
	check(name .. ": stud ground, a terrain pond, no flat discs", studs > 40 and markers > 0 and discs <= 2, studs .. " studs, " .. discs .. " discs, " .. markers .. " water")
end

local WS = require(ServerScriptService.Server.Services.WaterService)
local test = Instance.new("Folder")
test.Name = "PondTest"
test.Parent = Workspace
WS.watch(test)
local function marker(x, z, pond)
	local p = Instance.new("Part")
	p.Name = "Water"
	p.Anchored = true
	p.Transparency = 1
	p.Size = Vector3.new(8, 1, 2)
	p.CFrame = CFrame.new(x, 400.5, z)
	p:SetAttribute("Terrain", true)
	p:SetAttribute("Pond", pond)
	p.Parent = test
	return p
end
local m1 = marker(4000, 4000, 77)
local m2 = marker(4000, 4002, 77)
task.wait(0.2)
local function wetAt(pos: Vector3): boolean
	local reg = Region3.new(pos - Vector3.new(2, 2, 2), pos + Vector3.new(2, 2, 2)):ExpandToGrid(4)
	local mats, occ = Workspace.Terrain:ReadVoxels(reg, 4)
	for x = 1, mats.Size.X do
		for y = 1, mats.Size.Y do
			for z = 1, mats.Size.Z do
				if mats[x][y][z] == Enum.Material.Water and occ[x][y][z] > 0 then
					return true
				end
			end
		end
	end
	return false
end
check("a pond marker fills with Terrain water", wetAt(Vector3.new(4000, 400.5, 4000)))
check("the markers are one pond", Water.big(m1) and Water.pondOf(m1) == Water.pondOf(m2) and WS.parts[m1] and WS.parts[m2])
check("the water's top is the marker's", math.abs(Water.top(m1) - 401) < 1e-3)
check("the oasis water looks clear and rippled", Workspace.Terrain.WaterWaveSize >= 0 and Water.LOOK.transparency > 0)
m1:Destroy()
m2:Destroy()
task.wait(0.2)
check("the water drains when the pond goes", not wetAt(Vector3.new(4000, 400.5, 4000)))
test:Destroy()

print(table.concat(results, "\n"))
print(string.format("%d checks, %d failed", #results, failed))
return string.format("%d checks, %d failed", #results, failed)
