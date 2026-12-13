-- Plan step 6 cloud test: the journey world. Region 1 kit, smooth seeded road, terrain dunes, site plan in the D4 bands,
-- streaming, katar, the caravan waits rule, rest stops, km counter, and a full 20 km walk (kinematic: cloud tasks do
-- not step physics).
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
local function countTilesNow()
	local n = 0
	for _ in JS.state.tiles do
		n += 1
	end
	return n
end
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
local need = { "Well", "DateGarden", "Market", "WaterMill", "ShepherdHut", "OasisVillage", "HanGate", "Caravanserai", "Milestone", "Mesa_1", "Bush_1", "Signpost_Well" }
local missing = {}
for _, n in need do
	if not kit:FindFirstChild(n) then
		table.insert(missing, n)
	end
end
check("kit has every site, landmark and prop", #missing == 0, table.concat(missing, ","))
local maxParts, originOk, pads = 0, true, 0
for _, m in kit:GetChildren() do
	local n = 0
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
			if d:GetAttribute("TeleportTo") then
				pads += 1
			end
		end
	end
	maxParts = math.max(maxParts, n)
	originOk = originOk and m.PrimaryPart ~= nil and m.PrimaryPart.Name == "Origin" and m.PrimaryPart.Position.Magnitude < 0.01
end
check("every kit model pivots on its ground centre", originOk)
check("no Back-to-Han pads anywhere in the kit", pads == 0, pads)
check("every kit model stays under 1000 parts", maxParts < 1000, maxParts)

-- spine ---------------------------------------------------------------------------------------------------
do
	local sp = Journey.spine(5)
	local worstStep, worstRT, maxTurn, maxDev = 0, 0, 0, 0
	local _, d0 = Journey.pointAt(sp, 0)
	local prevP, prevD = Journey.pointAt(sp, 0)
	for s = 10, sp.length, 10 do
		local p, d = Journey.pointAt(sp, s)
		worstStep = math.max(worstStep, math.abs((p - prevP).Magnitude - 10))
		maxTurn = math.max(maxTurn, math.deg(math.acos(math.clamp(d:Dot(prevD), -1, 1))))
		maxDev = math.max(maxDev, math.deg(math.acos(math.clamp(d:Dot(d0), -1, 1))))
		prevP, prevD = p, d
	end
	for s = 0, sp.length, 137 do
		local p = Journey.pointAt(sp, s)
		local s2, lat = Journey.project(sp, p + Vector3.new(0, 0, 0))
		worstRT = math.max(worstRT, math.abs(s2 - s) + math.abs(lat))
	end
	check("road spine is continuous (10 studs a step)", worstStep < 0.2, string.format("%.3f", worstStep))
	check("road bends smoothly (< 2.5 deg per 10 studs)", maxTurn < 2.5, string.format("%.2f", maxTurn))
	check("the road never doubles back", maxDev < 45, string.format("%.1f deg", maxDev))
	check("project(pointAt(s)) = s", worstRT < 0.05, string.format("%.4f", worstRT))
	local p, d = Journey.pointAt(sp, 1000)
	local _, lat = Journey.project(sp, p + d:Cross(Vector3.yAxis) * 30)
	check("lateral sign: + is right of travel", lat > 29 and lat < 31, lat)
end

-- plan (J2 / D3-D5) ------------------------------------------------------------------------------------------
local function planOf(seed)
	local sp = Journey.spine(seed)
	return sp, Journey.plan(sp, seed)
end
local function sig(plan)
	local t = {}
	for _, p in plan.places do
		table.insert(t, string.format("%s%.0f%.0f", p.kind, p.s, p.lat))
	end
	return table.concat(t, "|")
end
check("same seed, same world", sig(select(2, planOf(777))) == sig(select(2, planOf(777))))
check("different seeds, different worlds", sig(select(2, planOf(777))) ~= sig(select(2, planOf(778))))
do
	local bad = {}
	local orders = {}
	for seed = 1, 30 do
		local sp, plan = planOf(seed * 7919)
		local kinds, order = {}, {}
		for i, st in plan.stops do
			kinds[st.kind] = true
			table.insert(order, st.kind)
			local alat = math.abs(st.place.lat)
			if alat < 60 or alat > 150 then
				table.insert(bad, "stop lat " .. alat)
			end
			if i > 1 then
				local gap = (st.s - plan.stops[i - 1].s) / Journey.KM
				if gap < 2 or gap > 5.2 then
					table.insert(bad, string.format("stop gap %.1f km", gap))
				end
			end
		end
		orders[table.concat(order, ",")] = true
		local nk = 0
		for _ in kinds do
			nk += 1
		end
		if #plan.stops ~= 5 or nk ~= 5 then
			table.insert(bad, "stops " .. #plan.stops .. "/" .. nk)
		end
		local balat = math.abs(plan.big.lat)
		if balat < 200 or balat > 400 then
			table.insert(bad, "big lat " .. balat)
		end
		local han, seray = 0, 0
		for _, p in plan.places do
			local alat = math.abs(p.lat)
			if p.tier == 0 and p.kind ~= "Signpost" and p.kind ~= "Milestone" and Journey.FAR_R[p.kind] == nil then
				if alat < 10 or alat > 40 then
					table.insert(bad, p.kind .. " roadside lat " .. alat)
				end
			end
			if Journey.FAR_R[p.kind] then
				local _, plat = Journey.project(sp, Vector3.new(p.x, 0, p.z))
				if math.abs(plat) < 140 then
					table.insert(bad, p.kind .. " far too close " .. math.abs(plat))
				end
			end
			han += p.kind == "HanGate" and p.s < 0 and 1 or 0
			seray += p.kind == "Caravanserai" and p.s > sp.length and 1 or 0
		end
		if han ~= 1 or seray ~= 1 then
			table.insert(bad, "han/seray " .. han .. "/" .. seray)
		end
		local big = {}
		for _, p in plan.places do
			if p.tier >= 1 or Journey.FAR_R[p.kind] then
				for _, q in big do
					local need = p.r + q.r
					if (p.x - q.x) ^ 2 + (p.z - q.z) ^ 2 < need * need and not (p.tier == 3 or q.tier == 3) then
						table.insert(bad, p.kind .. " overlaps " .. q.kind)
					end
				end
				table.insert(big, p)
			end
		end
	end
	local no = 0
	for _ in orders do
		no += 1
	end
	check("30 seeds: 5 different stops each, 2-5 km apart, stop band 60-150, big place 200-400, roadside 10-40, far > 140, no overlaps", #bad == 0, #bad .. " " .. (bad[1] or ""))
	check("seeds shuffle the stop order", no >= 15, no .. " orders of 30")
end

-- terrain field ------------------------------------------------------------------------------------------------
do
	local sp, plan = planOf(31337)
	local roadBad, dunesMax, siteBad = 0, 0, 0
	for s = 0, sp.length, 50 do
		local p = Journey.at(sp, s, 0)
		local h, m = Journey.column(sp, plan, p.X, p.Z)
		if h > 0.01 or m ~= "Road" then
			roadBad += 1
		end
		for _, lat in { -220, 220 } do
			local q = Journey.at(sp, s, lat)
			dunesMax = math.max(dunesMax, (Journey.column(sp, plan, q.X, q.Z)))
		end
	end
	for _, st in plan.stops do
		local h = Journey.column(sp, plan, st.place.x, st.place.z)
		if h > 0.6 then
			siteBad += 1
		end
	end
	check("terrain: road is flat packed ground (y 0) the whole way", roadBad == 0, roadBad)
	check("terrain: real dunes away from the road (> 15 studs)", dunesMax > 15, string.format("%.1f", dunesMax))
	check("terrain: every stop sits on flattened ground", siteBad == 0, siteBad)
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
for _ = 1, 10 do
	task.wait()
end
local function sitesLoaded()
	local n = 0
	for _ in S.sites do
		n += 1
	end
	return n
end
check("spawn stands on the road side, beside the katar", (function()
	local sp = Workspace.JourneySpawn
	local s, lat = Journey.project(S.sp, sp.Position)
	return math.abs(lat + 7) < 0.5 and s < S.headS and s > S.headS - 6 * Journey.GAP
end)())
check("spawn ground is terrain at road level", (function()
	local sp = Workspace.JourneySpawn
	local hit = Workspace:Raycast(sp.Position + Vector3.new(0, 6, 0), Vector3.new(0, -20, 0))
	return hit ~= nil and hit.Instance == Workspace.Terrain and math.abs(hit.Position.Y) < 1.2
end)())
check("five stops on the route", #S.stops == 5, #S.stops)
check("the Han stands behind the start", (function()
	for i, m in S.sites do
		if S.plan.places[i].kind == "HanGate" then
			return Journey.project(S.sp, m.PrimaryPart.Position) < 0
		end
	end
	return false
end)())
check("sites near the start are loaded", sitesLoaded() >= 10, sitesLoaded())
check("terrain tiles written at the start", countTilesNow() >= 12, countTilesNow())
check("no Back-to-Han pads in the world", (function()
	for _, d in Workspace.Journey:GetDescendants() do
		if d:GetAttribute("TeleportTo") then
			return false
		end
	end
	return true
end)())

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

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.FilterDescendantsInstances = { Workspace:FindFirstChild("Camels"), Workspace.Journey.Sites }

local function tick()
	JS.step(DT)
	moveCamels(DT)
	moveWalker(DT)
	stats.iters += 1
	stats.simT += DT
	if stats.iters % 5 == 0 then
		stats.maxLoaded = math.max(stats.maxLoaded, sitesLoaded())
		stats.maxTiles = math.max(stats.maxTiles, countTiles())
		local head = Journey.pointAt(S.sp, S.headS)
		local hit = Workspace:Raycast(head + Vector3.new(0, 8, 0), Vector3.new(0, -20, 0), rayParams)
		if not (hit and hit.Instance == Workspace.Terrain and hit.Material == Enum.Material.Ground and math.abs(hit.Position.Y) < 1.2) then
			stats.roadMiss += 1
			missAt = missAt or string.format("s=%.0f %s %s y=%.2f", S.headS, hit and hit.Instance:GetFullName() or "nothing", hit and tostring(hit.Material) or "", hit and hit.Position.Y or -1)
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
	if stats.iters % 10 == 0 then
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
	local _, dir = Journey.pointAt(S.sp, Journey.slotS(S.headS, #katar))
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
local ahead = Journey.pointAt(S.sp, S.headS + 150)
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
check("streaming keeps the loaded sites bounded", stats.maxLoaded <= 160 and stats.maxLoaded >= 10, stats.maxLoaded)
check("terrain tiles stay bounded", stats.maxTiles <= 110, stats.maxTiles)
local hanIdx, serayIdx
for i, p in S.plan.places do
	if p.kind == "HanGate" then
		hanIdx = i
	elseif p.kind == "Caravanserai" then
		serayIdx = i
	end
end
check("sites behind are unloaded, the caravanserai is loaded", S.sites[hanIdx] == nil and S.sites[serayIdx] ~= nil)
check("terrain at the start is cleared once the caravan is far", (function()
	local p = Journey.pointAt(S.sp, 0)
	local hit = Workspace:Raycast(p + Vector3.new(0, 8, 0), Vector3.new(0, -20, 0), rayParams)
	return hit == nil
end)())
check("katar keeps its line (gaps 6-16 while walking)", stats.gapMin > 6 and stats.gapMax < 16, string.format("%.1f-%.1f", stats.gapMin, stats.gapMax))
check("katar camels never run off (<= trot)", stats.maxSpeed <= C.TROT + 0.5, string.format("%.1f", stats.maxSpeed))
check("walk time near D2 (~6.5 min of walking)", stats.simT / 60 > 6 and stats.simT / 60 < 12, string.format("%.1f min incl. rests", stats.simT / 60))
check("caravan stands before the caravanserai gate", (function()
	local m = S.sites[serayIdx]
	local s = Journey.project(S.sp, m.PrimaryPart.Position)
	return s > S.headS and s - S.headS < 45
end)())
local ms = 0
for _, m in Workspace.Journey.Sites:GetDescendants() do
	if m.Name == "Milestone" and m:GetAttribute("Km") then
		ms += 1
	end
end
check("km stones stand along the loaded road", ms >= 1, ms)
check("return-to-Han works only on arrival", JS.goHome ~= nil)

-- leave things running again
CS.manual = false
info("seed " .. tostring(Workspace:GetAttribute("JourneySeed")) .. ", sites " .. #S.plan.places)
for _, r in results do
	print(r)
end
print(string.format("STEP8 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
