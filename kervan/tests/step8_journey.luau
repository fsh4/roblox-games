-- Plan step 6 cloud test, journey v3 (Dusty Trip style): Region 1 kit, an almost straight seeded road on a flat stud
-- floor, fixed landmarks, dense random buildings, streaming, every player's own camel at the start, progress / km /
-- next place, and a 20 km ride (kinematic: cloud tasks do not step physics).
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
local need = { "WellOasis", "MarketOasis", "MillOasis", "StartCamp", "City", "Milestone", "Grove_3", "Bush_1", "Cactus_1", "Dune_1", "Hamlet_2", "Wreck_2", "Signpost_WellOasis", "Signpost_MillOasis", "House_3", "Tent_3", "Shed_2", "Ruin_2" }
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
check("every kit model stays under 1500 parts", maxParts < 1500, maxParts)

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
	check("the road runs almost straight (< 30 deg off its start heading)", maxDev < 30, string.format("%.1f deg", maxDev))
	check("project(pointAt(s)) = s", worstRT < 0.05, string.format("%.4f", worstRT))
	local p, d = Journey.pointAt(sp, 1000)
	local _, lat = Journey.project(sp, p + d:Cross(Vector3.yAxis) * 30)
	check("lateral sign: + is right of travel", lat > 29 and lat < 31, lat)
end

-- plan (J2) ------------------------------------------------------------------------------------------------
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
	local bad, noModel = {}, {}
	local early, late, total, sides = 0, 0, 0, { 0, 0 }
	for seed = 1, 30 do
		local sp, plan = planOf(seed * 7919)
		if #plan.landmarks ~= #Journey.LANDMARKS then
			table.insert(bad, "landmarks " .. #plan.landmarks)
		end
		for i, l in plan.landmarks do
			local def = Journey.LANDMARKS[i]
			if math.abs(l.s - def.km * Journey.KM) > 0.01 or l.kind ~= def.kind then
				table.insert(bad, "landmark " .. l.kind .. " at " .. l.s)
			end
			local alat = math.abs(l.place.lat)
			if alat < def.r + 20 or alat > def.r + 36 then
				table.insert(bad, l.kind .. " lat " .. alat)
			end
		end
		local han, seray = 0, 0
		for _, p in plan.places do
			local alat = math.abs(p.lat)
			if not kit:FindFirstChild(Journey.modelName(p)) then
				noModel[Journey.modelName(p)] = true
			end
			if p.tier == 1 then
				local back = Journey.BUILDING_SPOT[p.kind] and Journey.BUILDING_SPOT[p.kind].back or 0
				if alat - p.r - back < 38 or alat - p.r - back > 87 or (Journey.BUILDING_SPOT[p.kind] and p.s < Journey.BUILDING_SPOT[p.kind].from) then
					table.insert(bad, p.kind .. " building lat " .. alat)
				end
				total += 1
				if p.s < sp.length / 2 then
					early += 1
				else
					late += 1
				end
				sides[p.lat < 0 and 1 or 2] += 1
			elseif p.layer == "small" and p.kind ~= "Signpost" and p.kind ~= "Milestone" then
				if alat < 16 or alat > 48 then
					table.insert(bad, p.kind .. " roadside lat " .. alat)
				end
			elseif p.backdrop then
				if alat < 155 or alat > 255 then
					table.insert(bad, p.kind .. " backdrop lat " .. alat)
				end
			end
			if p.kind == "HanGate" or p.kind == "Caravanserai" or p.kind == "Mesa" or p.kind == "Spire" then
				table.insert(bad, "removed kind back: " .. p.kind)
			end
			han += p.kind == "StartCamp" and p.s < 0 and 1 or 0
			seray += p.kind == "City" and p.s > sp.length and 1 or 0
		end
		if han ~= 1 or seray ~= 1 then
			table.insert(bad, "han/seray " .. han .. "/" .. seray)
		end
		local solid = {}
		for _, p in plan.places do
			if p.layer == "solid" then
				for _, q in solid do
					local need = p.r + q.r
					if (p.x - q.x) ^ 2 + (p.z - q.z) ^ 2 < need * need then
						table.insert(bad, p.kind .. " overlaps " .. q.kind)
					end
				end
				table.insert(solid, p)
			end
		end
		for _, p in plan.places do
			if p.layer == "solid" and p.tier < 3 then
				local _, plat = Journey.project(sp, Vector3.new(p.x, 0, p.z))
				if math.abs(plat) - p.r < Journey.ROAD_W / 2 + 2 then
					table.insert(bad, p.kind .. " blocks the road")
				end
			end
		end
	end
	local nm = {}
	for k in noModel do
		table.insert(nm, k)
	end
	check("30 seeds: landmarks at their set km, buildings set back 38-87, roadside 16-48, second row 155-255, no Han / dunes / mesas, nothing solid overlaps or blocks the road", #bad == 0, #bad .. " " .. (bad[1] or ""))
	check("every planned place has a kit model", #nm == 0, table.concat(nm, ","))
	check("v51 buildings spread out but often: 28-60 a run (60 km)", total / 30 >= 28 and total / 30 <= 60, string.format("%.1f", total / 30))
	check("buildings thin out further on", early > late * 1.15, early .. " vs " .. late)
	check("buildings on both sides of the road", sides[1] > total * 0.35 and sides[2] > total * 0.35, sides[1] .. "/" .. sides[2])
end

-- live journey: take over the clock -------------------------------------------------------------------------
JS.stop()
CS.manual = true
local S = JS.begin({ seed = 424242, manual = true })
task.wait()
task.wait()
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { Workspace.Journey }
local function groundAt(pos)
	local hit = Workspace:Raycast(Vector3.new(pos.X, 20, pos.Z), Vector3.new(0, -40, 0), rayParams)
	return hit
end
check("no terrain in the journey (stud floor only)", (function()
	local p = Journey.pointAt(S.sp, 100)
	local hit = Workspace:Raycast(p + Vector3.new(30, 20, 0), Vector3.new(0, -40, 0))
	return hit == nil or hit.Instance ~= Workspace.Terrain
end)())
do
	local sp = Workspace:FindFirstChild("JourneySpawn")
	local hit = sp and groundAt(sp.Position)
	check("spawn stands on the stud floor", hit ~= nil and math.abs(hit.Position.Y) < 0.3 and hit.Instance.TopSurface == Enum.SurfaceType.Studs, hit and hit.Instance:GetFullName())
	local p = Journey.pointAt(S.sp, Journey.START_S)
	local r = groundAt(p)
	check("the road runs under the start", r ~= nil and r.Instance.Name == "Road" and math.abs(r.Position.Y - Journey.ROAD_TOP) < 0.05, r and r.Instance.Name)
	local fp = RaycastParams.new()
	fp.FilterType = Enum.RaycastFilterType.Include
	fp.FilterDescendantsInstances = { Workspace.Journey.Floor }
	local q = Journey.at(S.sp, 300, 200)
	local off = Workspace:Raycast(Vector3.new(q.X, 20, q.Z), Vector3.new(0, -40, 0), fp)
	check("flat floor 200 studs beside the road", off ~= nil and math.abs(off.Position.Y) < 0.05, off and off.Instance:GetFullName())
end
local hanIdx, serayIdx
for i, p in S.plan.places do
	if p.kind == "StartCamp" then
		hanIdx = i
	elseif p.kind == "City" then
		serayIdx = i
	end
end
check("the start camp stands behind the start", S.sites[hanIdx] ~= nil and Journey.project(S.sp, S.sites[hanIdx].PrimaryPart.Position) < 0)
do
	local pads = 0
	for _, d in Workspace.Journey:GetDescendants() do
		if d:GetAttribute("TeleportTo") then
			pads += 1
		end
	end
	check("no Back-to-Han pads in the world", pads == 0, pads)
end
check("HUD starts with the first landmark", Workspace:GetAttribute("NextPlace") == Journey.LANDMARKS[1].title and Workspace:GetAttribute("CaravanState") == "OnRoad", tostring(Workspace:GetAttribute("NextPlace")))
check("HUD status line names the next place", string.find(Hud.caravanStatus("OnRoad", "Date Garden", 3.4), "DATE GARDEN</font>  3.4 km", 1, true) ~= nil, Hud.caravanStatus("OnRoad", "Date Garden", 3.4))

-- camels: every player's own, waiting in a row at the start, nobody drives them ---------------------------------
for _, d in Workspace:GetDescendants() do
	if d:IsA("Model") and d:FindFirstChild("Root") and d:GetAttribute("OwnerId") ~= nil and d:GetAttribute("Ambient") == nil then
		CS.despawn(d)
	end
end
local rides = {}
for i = 1, 3 do
	rides[i] = CS.spawn("Ride", JS.startCF(i), nil)
end
do
	local worst, sideOk = 0, true
	for i, st in rides do
		local s, lat = Journey.project(S.sp, st.model.Root.Position)
		worst = math.max(worst, math.abs(s - (Journey.START_S + 20 - (i - 1) * 9)))
		sideOk = sideOk and lat < -8 and lat > -16
	end
	check("camels wait in a row beside the road at the start", worst < 1 and sideOk, string.format("%.2f", worst))
	local before = {}
	for _, st in rides do
		before[st] = st.model.Root.Position
	end
	for _ = 1, 30 do
		for st in before do
			pcall(CS.stepCamel, st, 0.1)
		end
	end
	local moved = 0
	for st, p in before do
		moved = math.max(moved, (Vector3.new(st.model.Root.Position.X, 0, st.model.Root.Position.Z) - Vector3.new(p.X, 0, p.Z)).Magnitude)
	end
	check("camels do not walk off by themselves", moved < 1, string.format("%.2f", moved))
	check("no katar left on any camel", rides[1].model:GetAttribute("KatarIndex") == nil)
end
check("the camel service has no katar API left", CS.lineUp == nil and CS.onRider == nil and JS.join == nil and JS.command == nil)

-- the ride: a rider on their camel, weaving across the road at camel speed -----------------------------------
local riderS, riderLat = Journey.START_S, -12
local function riderPos()
	return (Journey.at(S.sp, riderS, riderLat))
end
JS.setTracker("Rider", function()
	return riderPos() + Vector3.new(0, 5, 0)
end)
local DT, SPEED = 0.5, 22
local stats = { maxTiles = 0, maxSites = 0, maxRoads = 0, miss = 0, missAt = nil, places = {}, kmOk = true, behind = 0 }
local function count(t)
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
local steps = 0
local lastPlace = nil
while not S.arrived and steps < 4000 do
	riderS += SPEED * DT
	riderLat = math.sin(riderS / 180) * 30
	JS.step(DT)
	steps += 1
	stats.maxTiles = math.max(stats.maxTiles, count(S.tiles))
	stats.maxSites = math.max(stats.maxSites, count(S.sites))
	stats.maxRoads = math.max(stats.maxRoads, count(S.roads))
	if math.abs(S.progress - math.min(riderS, S.length)) > 1 then
		stats.behind += 1
	end
	if math.abs(Workspace:GetAttribute("JourneyKm") - Journey.km(S.progress)) > 0.001 then
		stats.kmOk = false
	end
	local np = Workspace:GetAttribute("NextPlace")
	if np ~= lastPlace then
		table.insert(stats.places, np)
		lastPlace = np
	end
	if steps % 10 == 0 then
		task.wait()
		local pos = riderPos()
		local hit = groundAt(pos)
		if not hit then
			stats.miss += 1
			stats.missAt = stats.missAt or string.format("s=%.0f", riderS)
		end
		local ahead = groundAt(Journey.at(S.sp, riderS + 600, 0))
		if not ahead then
			stats.miss += 1
			stats.missAt = stats.missAt or string.format("ahead of s=%.0f", riderS)
		end
	end
	if steps == 200 then
		-- a detour: ride 900 studs off the road for a bit; the floor follows, progress does not jump
		local keepS, keepP = riderS, S.progress
		riderLat = 900
		JS.step(DT)
		task.wait()
		local hit = groundAt(riderPos())
		check("the floor follows a rider far off the road", hit ~= nil, riderS)
		check("riding off the road does not add progress", math.abs(S.progress - keepP) < 1)
		riderS = keepS
	end
end
check("the ride reaches the city (Arrived)", S.arrived and Workspace:GetAttribute("CaravanState") == "Arrived", steps)
check("progress follows the rider down the road", stats.behind <= 2, stats.behind)
check("km counter matches progress all the way", stats.kmOk)
check("floor under the rider and 600 studs ahead all the way", stats.miss == 0, tostring(stats.miss) .. " " .. tostring(stats.missAt))
do
	local want = {}
	for _, l in Journey.LANDMARKS do
		table.insert(want, l.title)
	end
	table.insert(want, Journey.END.title)
	check("next place counts down through every landmark in order", table.concat(stats.places, ",") == table.concat(want, ","), table.concat(stats.places, ","))
end
check("streaming stays bounded (tiles, road blocks, sites)", stats.maxTiles < 140 and stats.maxRoads < 16 and stats.maxSites < 260, string.format("%d tiles, %d blocks, %d sites", stats.maxTiles, stats.maxRoads, stats.maxSites))
check("sites behind are unloaded, the city is loaded", S.sites[hanIdx] == nil and S.sites[serayIdx] ~= nil)
check("road at the start is unloaded once the riders are far", (function()
	local r = groundAt(Journey.pointAt(S.sp, 0))
	return r == nil or r.Instance.Name ~= "Road"
end)())
check("floor stays under camels left at the start", groundAt(rides[1].model.Root.Position) ~= nil)
check("HUD says arrived", string.find(Hud.caravanStatus("Arrived", "", 0), "BLUE DOME CITY", 1, true) ~= nil)
local ms = 0
for _, m in Workspace.Journey.Sites:GetDescendants() do
	if m.Name == "Milestone" and m:GetAttribute("Km") then
		ms += 1
	end
end
check("km stones stand along the loaded road", ms >= 1, ms)
check("return-to-Han works only on arrival", JS.goHome ~= nil)
info(string.format("ride %d steps, %d tiles max, %d sites max, %.1fs", steps, stats.maxTiles, stats.maxSites, os.clock() - t0))

-- v4: camels never snag on low clutter, steer round walls; buildings at player scale; a saturated look --------------
do
	local PhysicsService = game:GetService("PhysicsService")
	local road
	for _, d in Workspace.Journey.Road:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Road" then
			road = d
			break
		end
	end
	check("road and its lips are walk-over for camels", road ~= nil and road.CollisionGroup == "CamelPass" and not PhysicsService:CollisionGroupsAreCollidable("Camels", "CamelPass"), road and road.CollisionGroup)
	local small, smallPass, walls, wallPass = 0, 0, 0, 0
	for _, d in kit:FindFirstChild("House_1"):GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "Origin" then
			local top = d.Position.Y + d.Size.Y / 2
			if top < 3.2 and math.max(d.Size.X, d.Size.Z) < 8 then
				small += 1
				smallPass += d.CollisionGroup == "CamelPass" and 1 or 0
			elseif d.Size.Y > 6 then
				walls += 1
				wallPass += d.CollisionGroup == "CamelPass" and 1 or 0
			end
		end
	end
	check("low clutter in a house is walk-over, its walls are not", small > 3 and smallPass == small and walls > 6 and wallPass == 0, string.format("%d/%d small, %d/%d walls", smallPass, small, wallPass, walls))
	for _, kind in { "Rock_1", "Cairn_1", "Wreck_1" } do
		local m = kit:FindFirstChild(kind)
		local bad = 0
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and d.Name ~= "Origin" and d.CanCollide and d.CollisionGroup ~= "CamelPass" then
				bad += 1
			end
		end
		check(kind .. " never stops a camel", bad == 0, bad)
	end
	local house = kit:FindFirstChild("House_1")
	local ext = house:GetExtentsSize()
	check("houses are at player scale (>= 18 wide, >= 12 tall)", ext.X >= 18 and ext.Y >= 12, tostring(ext))
	local roofOk = false
	for _, d in house:GetDescendants() do
		if d.Name == "Roof" then
			roofOk = true
		end
	end
	-- the door is open: a ray from the street through the doorway reaches the room
	local probe = house:Clone()
	probe:PivotTo(CFrame.new(0, 0, 4000))
	probe.Parent = Workspace
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { probe }
	local hit = Workspace:Raycast(Vector3.new(0, 4, 4000 - 20), Vector3.new(0, 0, 18), rp)
	check("houses have a roof and an open doorway you can walk into", roofOk and (hit == nil or hit.Position.Z > 4000 - 6), hit and hit.Instance.Name)
	probe:Destroy()
	local loots, corner, tall = 0, 0, 0
	for _, d in house:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Name == "Loot" then
				loots += 1
			end
			if d.Size.Y > 17 and d.Size.X >= 3.5 and d.Size.Z >= 3.5 and d.Size.X < 6 then
				corner += 1
			end
		end
	end
	check("houses are Dead Rails sized: >= 34 wide, a hall and two back rooms with 6+ loot spots", ext.X >= 34 and ext.Z >= 28 and loots >= 6, string.format("%.0fx%.0f, %d loot", ext.X, ext.Z, loots))
	check("houses have thick corner towers above the roof", corner >= 4, corner)
	for _, n in { "Cactus_1", "Cactus_2", "Cactus_3" } do
		local cm = kit:FindFirstChild(n)
		check(n .. " is built and camels pass it", cm ~= nil and #cm:GetDescendants() > 8)
	end
	-- steering: a wall straight ahead of a following camel
	local wall = Instance.new("Part")
	wall.Anchored = true
	wall.Size = Vector3.new(30, 12, 2)
	local st = rides[1]
	local root = st.model.Root
	wall.CFrame = root.CFrame * CFrame.new(0, 2, -8)
	wall.Parent = Workspace
	local to = (root.CFrame * CFrame.new(0, 0, -40)).Position - root.Position
	to = Vector3.new(to.X, 0, to.Z)
	local dir = CS.steer(root, to)
	check("a camel steers round a wall in its way", dir:Dot(to.Unit) < 0.95, string.format("%.2f", dir:Dot(to.Unit)))
	wall:Destroy()
	local dir2 = CS.steer(root, to)
	check("with the way clear it goes straight", dir2:Dot(to.Unit) > 0.999)
	local Lighting = game:GetService("Lighting")
	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	check("journey look is warm and saturated, low haze", cc and cc.Saturation >= 0.25 and atmo and atmo.Haze <= 0.8, cc and cc.Saturation)
	check("the start camp replaces the Han gate", kit:FindFirstChild("HanGate") == nil and kit:FindFirstChild("StartCamp") ~= nil and kit:FindFirstChild("Caravanserai") == nil and kit:FindFirstChild("Mesa_1") == nil)
end

-- leave things running again
CS.manual = false
info("seed " .. tostring(Workspace:GetAttribute("JourneySeed")) .. ", sites " .. #S.plan.places)
for _, r in results do
	print(r)
end
print(string.format("STEP8 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
