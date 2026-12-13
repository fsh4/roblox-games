-- Plan step 6 cloud test: journey core. Region 1 kit, seeded order, road spine, streaming, katar, the caravan waits
-- rule, rest stops, km counter, and a full 20 km walk (kinematic: cloud tasks do not step physics).
-- Run: python3 tools/cloud.py run tests/step8_journey.luau <version>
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
local function info(s)
	table.insert(results, "INFO " .. s)
end

local t0 = os.clock()

local Shared = ReplicatedStorage.Shared
local Journey = require(Shared.Journey)
local Config = require(Shared.Config)
local Camel = require(Shared.Creatures.Camel)
local Hud = require(Shared.Ui.Hud)
local Services = ServerScriptService.Server.Services
local JS = require(Services.JourneyService)
local CS = require(Services.CamelService)
local C = Config.CAMEL

-- cloud tasks do not run the game's server scripts: boot the journey services here (as Boot does on a reserved server)
Workspace:SetAttribute("Mode", "Journey")
for _, name in { "WorldService", "JourneyService", "CamelService" } do
	local ok, err = pcall(require(Services[name]).start)
	check(name .. " starts", ok, err)
end
check("cloud server boots as a journey", Workspace:GetAttribute("Mode") == "Journey" and Workspace:FindFirstChild("Lobby") == nil, Workspace:GetAttribute("Mode"))
check("journey world is laid out at boot", Workspace:FindFirstChild("Journey") ~= nil and Workspace:FindFirstChild("JourneySpawn") ~= nil)

-- the kit ------------------------------------------------------------------------------------------------
local kit = ServerStorage.JourneyKit.Region1
local list, total, firstFixed, lastFixed, stops, maxParts = {}, 0, 0, 0, 0, 0
for _, m in kit:GetChildren() do
	local n = 0
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	maxParts = math.max(maxParts, n)
	total += m:GetAttribute("Length")
	stops += m:GetAttribute("Stops") or 0
	firstFixed += m:GetAttribute("Fixed") == "first" and 1 or 0
	lastFixed += m:GetAttribute("Fixed") == "last" and 1 or 0
	table.insert(list, { id = m:GetAttribute("ChunkId"), length = m:GetAttribute("Length"), fixed = m:GetAttribute("Fixed") })
end
check("Region 1 has 12-15 chunks", #list >= 12 and #list <= 15, #list)
check("Region 1 is 20 km (5500 studs)", total == 20 * Journey.KM, total)
check("one fixed first and one fixed last chunk", firstFixed == 1 and lastFixed == 1)
check("5-6 stops in the region", stops >= 5 and stops <= 6, stops)
check("every chunk stays under 2600 parts", maxParts < 2600, maxParts)

-- order and layout -----------------------------------------------------------------------------------------
local function ids(o)
	local t = {}
	for _, x in o do
		table.insert(t, x.id)
	end
	return table.concat(t, ",")
end
check("same seed, same order", ids(Journey.order(list, 777)) == ids(Journey.order(list, 777)))
local distinct, firstOk, maxYaw, maxTurn, gapMax = {}, true, 0, 0, 0
for seed = 1, 40 do
	local o = Journey.order(list, seed)
	distinct[ids(o)] = true
	firstOk = firstOk and o[1].fixed == "first" and o[#o].fixed == "last"
	local chunks = Journey.layout(o, seed)
	for i, c in chunks do
		maxYaw = math.max(maxYaw, math.abs(c.yaw))
		maxTurn = math.max(maxTurn, math.abs(c.turn))
		if i > 1 then
			local prev = chunks[i - 1]
			local exit = (prev.cf * CFrame.new(0, 0, -prev.length)).Position
			gapMax = math.max(gapMax, (exit - c.cf.Position).Magnitude)
		end
	end
end
local nd = 0
for _ in distinct do
	nd += 1
end
check("seeds shuffle the middle chunks", nd >= 30, nd .. " orders of 40")
check("Oasis Gate always first, Caravanserai Road always last", firstOk)
check("road is continuous at every joint", gapMax < 0.01, string.format("%.4f", gapMax))
check("turns stay within 8 degrees", maxTurn <= 8.001, string.format("%.2f", maxTurn))
check("the road never doubles back", maxYaw < 35, string.format("%.1f deg", maxYaw))
do
	local chunks = Journey.layout(Journey.order(list, 5), 5)
	local worst = 0
	for s = 0, 5500, 137 do
		local p = Journey.pointAt(chunks, s)
		local s2, lat = Journey.project(chunks, p)
		worst = math.max(worst, math.abs(s2 - s) + math.abs(lat))
	end
	check("project(pointAt(s)) = s", worst < 0.01, string.format("%.4f", worst))
end

-- rules -----------------------------------------------------------------------------------------------------
check("wait rule: full speed within 120", Journey.waitFactor(100) == 1 and Journey.waitFactor(120) == 1)
check("wait rule: half speed at 160, stopped at 200", math.abs(Journey.waitFactor(160) - 0.5) < 1e-6 and Journey.waitFactor(200) == 0 and Journey.waitFactor(300) == 0)
check("1 km = 275 studs", Journey.KM == 275 and Journey.km(275 * 3.4) == 3.4)
do
	local dir = Vector3.new(0, 0, -1)
	local behind = Camel.katarDrive(Vector3.new(0, 0, 20), Vector3.zero, dir, 14, false)
	local at = Camel.katarDrive(Vector3.new(0, 0, 0.5), Vector3.zero, dir, 0, false)
	local ahead = Camel.katarDrive(Vector3.new(0, 0, -6), Vector3.zero, dir, 14, false)
	local tired = Camel.katarDrive(Vector3.new(0, 0, 60), Vector3.zero, dir, 14, true)
	check("katar: behind its slot it catches up", behind > 14 and behind <= C.TROT, behind)
	check("katar: at its slot with the caravan stopped it stands", at == 0)
	check("katar: ahead of its slot it eases off", ahead < 14 and ahead > 0, ahead)
	check("katar: a tired camel only walks", tired == C.WALK)
end
check("HUD status lines are English", Hud.caravanStatus("Waiting", 0, "", "Ali") == "Waiting for Ali" and Hud.caravanStatus("Depart", 12, "", "") == "Sets out in 12")

-- live journey: take over the clock -------------------------------------------------------------------------
JS.stop()
CS.manual = true
local S = JS.begin({ seed = 424242, manual = true })
check("spawn sits on the Oasis Gate plaza", (function()
	local sp = Workspace.JourneySpawn
	local hit = Workspace:Raycast(sp.Position + Vector3.new(0, 5, 0), Vector3.new(0, -20, 0))
	return hit ~= nil and hit.Instance.Name == "Plaza"
end)())
check("stops are on the route", #S.stops == stops, #S.stops)
check("chunk 1 loaded at the start", S.loaded[1] ~= nil)

local katar = S.katar
check("katar formed (pack camel at the back)", #katar >= 1 and katar[#katar].kind == "Pack", #katar)
for _, st in katar do
	st.gait = "Idle"
	st.model:SetAttribute("Gait", "Idle")
	st.hold = 0
	st.fat.fatigue, st.fat.tired = 0, false
end

-- a second (pack) camel so the line has a gap to keep
local extra = CS.spawn("Pack", JS.slotCF(#katar + 1), nil)
JS.join(extra)
extra.gait = "Idle"
extra.model:SetAttribute("Gait", "Idle")
CS.lineUp()
check("camels line up on their slots", (function()
	for _, st in katar do
		local slot = JS.slot(st)
		if (Vector3.new(slot.X, 0, slot.Z) - Vector3.new(st.model.Root.Position.X, 0, st.model.Root.Position.Z)).Magnitude > 1 then
			return false
		end
	end
	return true
end)())

-- the walker: a player who follows the caravan on foot, 16 stud/s, a little beside the last camel
local walker = Vector3.new(0, 3, 0)
local walkerMode = "follow"
local walkerFixed
do
	local p = JS.slot(katar[#katar])
	walker = p + Vector3.new(6, 3, 0)
end
JS.setTracker("Walker", function()
	return walker
end)

local function moveCamels(dt)
	for _, st in katar do
		local ok, err = pcall(CS.stepCamel, st, dt)
		if not ok then
			error(err)
		end
		local root = st.model.Root
		local pv = root.Move.PlaneVelocity
		local v = Vector3.new(pv.X, 0, pv.Y)
		root.AssemblyLinearVelocity = v
		local yaw = select(2, root.Face.CFrame:ToEulerAnglesYXZ())
		st.model:PivotTo(CFrame.new(root.Position + v * dt) * CFrame.Angles(0, yaw, 0))
	end
end

local function moveWalker(dt)
	if walkerMode == "fixed" then
		walker = walkerFixed
		return
	elseif walkerMode == "trail" then
		walker = walkerFixed()
		return
	end
	local last = katar[#katar].model.Root.Position
	local goal = last + Vector3.new(6, 0, 0)
	local to = Vector3.new(goal.X - walker.X, 0, goal.Z - walker.Z)
	if to.Magnitude > 4 then
		walker += to.Unit * math.min(16 * dt, to.Magnitude - 4)
	end
end

local DT = 0.2
local stats = { maxLoaded = 0, maxTiles = 0, roadMiss = 0, groundMiss = 0, gapMin = math.huge, gapMax = 0, maxSpeed = 0, rests = {}, kms = {}, iters = 0, simT = 0 }
local missAt
local function countTiles()
	local n = 0
	for _ in S.tiles do
		n += 1
	end
	return n
end

local ROAD_NAMES = { Road = true, Joint = true, Plaza = true, Trail = true, MarketSquare = true }
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.FilterDescendantsInstances = { Workspace:FindFirstChild("Camels") }

local function tick()
	JS.step(DT)
	moveCamels(DT)
	moveWalker(DT)
	stats.iters += 1
	stats.simT += DT
	if stats.iters % 5 == 0 then
		local n = 0
		for _ in S.loaded do
			n += 1
		end
		stats.maxLoaded = math.max(stats.maxLoaded, n)
		stats.maxTiles = math.max(stats.maxTiles, countTiles())
		local head = Journey.pointAt(S.chunks, S.headS)
		local hit = Workspace:Raycast(head + Vector3.new(0, 8, 0), Vector3.new(0, -20, 0), rayParams)
		if not (hit and ROAD_NAMES[hit.Instance.Name] and hit.Position.Y > 0.1 and hit.Position.Y < 0.5) then
			stats.roadMiss += 1
			missAt = missAt or string.format("s=%.0f %s y=%.2f", S.headS, hit and hit.Instance:GetFullName() or "nothing", hit and hit.Position.Y or -1)
		end
		for _, st in katar do
			local g = Workspace:Raycast(st.model.Root.Position + Vector3.new(0, 2, 0), Vector3.new(0, -20, 0), rayParams)
			if not g then
				stats.groundMiss += 1
			end
		end
		if S.mode == "Moving" and S.speed > 10 then
			for i = 2, #katar do
				local a, b = katar[i - 1].model.Root.Position, katar[i].model.Root.Position
				local d = (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
				stats.gapMin, stats.gapMax = math.min(stats.gapMin, d), math.max(stats.gapMax, d)
			end
			for _, st in katar do
				stats.maxSpeed = math.max(stats.maxSpeed, st.model.Root.AssemblyLinearVelocity.Magnitude)
			end
		end
		stats.kms[math.floor(Workspace:GetAttribute("JourneyKm") or 0)] = true
		if S.mode == "Resting" and S.restAt then
			stats.rests[S.restAt] = true
		end
	end
	if stats.iters % 60 == 0 then
		task.wait()
	end
end

-- depart: nothing moves during the countdown
for _ = 1, 25 do
	tick()
end
check("caravan waits at the start before setting out", S.mode == "Depart" and S.speed == 0 and Workspace:GetAttribute("CaravanState") == "Depart")
check("leader can set out at once (GO)", JS.command(true, "go") and S.mode == "Moving")
for _ = 1, 150 do
	tick()
end
check("caravan reaches camel walking pace (14)", math.abs(S.speed - C.WALK) < 0.3, string.format("%.2f", S.speed))

-- D4 wait rule while moving, around km 2
while S.headS < 2 * Journey.KM do
	tick()
	if S.mode == "Resting" then
		JS.command(true, "go")
	end
end
local function behindLast(d)
	local last = katar[#katar].model.Root.Position
	local _, dir = Journey.pointAt(S.chunks, Journey.slotS(S.headS, #katar))
	return Vector3.new(last.X, 3, last.Z) - dir * d
end
walkerMode, walkerFixed = "trail", function()
	return behindLast(160)
end
for _ = 1, 30 do
	tick()
end
check("player 160 studs behind: caravan slows to about half", S.speed > 5 and S.speed < 9 and Workspace:GetAttribute("CaravanState") == "Slowing", string.format("%.2f %s", S.speed, tostring(Workspace:GetAttribute("CaravanState"))))
walkerMode, walkerFixed = "fixed", behindLast(240)
for _ = 1, 40 do
	tick()
end
check("player past 200 studs: caravan stops and says who it waits for", S.speed < 0.05 and Workspace:GetAttribute("CaravanState") == "Waiting" and Workspace:GetAttribute("WaitingFor") == "Walker", string.format("%.2f %s %s", S.speed, tostring(Workspace:GetAttribute("CaravanState")), tostring(Workspace:GetAttribute("WaitingFor"))))
local holdS = S.headS
for _ = 1, 20 do
	tick()
end
check("a stopped caravan stays put", math.abs(S.headS - holdS) < 0.5)
check("camels stand while the caravan waits", (function()
	for _, st in katar do
		if st.model.Root.AssemblyLinearVelocity.Magnitude > 1 then
			return false
		end
	end
	return true
end)())
JS.command(true, "nowait")
for _ = 1, 40 do
	tick()
end
check("leader's DON'T WAIT sets it moving again", S.speed > 10 and Workspace:GetAttribute("NoWait") == true, string.format("%.2f", S.speed))
S.nowaitUntil = 0
local ahead = Journey.pointAt(S.chunks, S.headS + 150)
walkerFixed = ahead + Vector3.new(0, 3, 0)
for _ = 1, 30 do
	tick()
end
check("a player ahead of the caravan does not hold it up", S.speed > 13.5, string.format("%.2f", S.speed))
JS.command(true, "halt")
for _ = 1, 30 do
	tick()
end
check("leader HALT stops the caravan", S.speed < 0.05 and Workspace:GetAttribute("CaravanState") == "Halted")
JS.command(true, "go")
walkerMode = "follow"
walker = behindLast(10)

-- the 20 km walk
local guard = 0
while S.mode ~= "Arrived" and guard < 20000 do
	tick()
	guard += 1
end
info(string.format("simulated %.0f s (%.1f min) in %d steps, %.1f s real", stats.simT, stats.simT / 60, stats.iters, os.clock() - t0))
check("the caravan arrives at the end of Region 1", S.mode == "Arrived" and Workspace:GetAttribute("CaravanState") == "Arrived")
check("km counter reads 20.0", Workspace:GetAttribute("JourneyKm") == 20, Workspace:GetAttribute("JourneyKm"))
local kmSeen = 0
for k = 0, 19 do
	kmSeen += stats.kms[k] and 1 or 0
end
check("km counter passed every km 0-19", kmSeen == 20, kmSeen)
local restN = 0
for _ in stats.rests do
	restN += 1
end
check("caravan rested at the stops (D4)", restN >= #S.stops - 1, restN .. " of " .. #S.stops)
check("road under the head the whole way", stats.roadMiss == 0, stats.roadMiss .. " misses " .. tostring(missAt))
check("ground under every camel the whole way", stats.groundMiss == 0, stats.groundMiss)
check("streaming keeps at most 5 chunks loaded", stats.maxLoaded <= 5 and stats.maxLoaded >= 2, stats.maxLoaded)
check("ground tiles stay bounded", stats.maxTiles <= 60, stats.maxTiles)
check("chunks behind are unloaded", S.loaded[1] == nil and S.loaded[#S.chunks] ~= nil)
check("katar keeps its line (gaps 6-16 while walking)", stats.gapMin > 6 and stats.gapMax < 16, string.format("%.1f-%.1f", stats.gapMin, stats.gapMax))
check("katar camels never run off (<= trot)", stats.maxSpeed <= C.TROT + 0.5, string.format("%.1f", stats.maxSpeed))
check("walk time near D2 (~6.5 min of walking)", stats.simT / 60 > 6 and stats.simT / 60 < 12, string.format("%.1f min incl. rests", stats.simT / 60))
local endHit = false
for _, m in S.loaded[#S.chunks]:GetDescendants() do
	if m:IsA("BasePart") and m:GetAttribute("RegionEnd") then
		endHit = (Journey.project(S.chunks, m.Position)) < S.headS
	end
end
check("caravan stands past the caravanserai gate", endHit)

-- milestones in the last chunks
local ms = 0
for _, m in Workspace.Journey.Chunks:GetDescendants() do
	if m.Name == "Milestone" and m:GetAttribute("Km") then
		ms += 1
	end
end
check("milestones stand along the loaded road", ms >= 1, ms)

-- leave things running again
CS.manual = false
info("order: " .. tostring(Workspace:GetAttribute("JourneyOrder")))
for _, r in results do
	print(r)
end
print(string.format("STEP8 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
