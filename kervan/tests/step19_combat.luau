-- Combat pass cloud test: our own weapon and raider clips load (with their contact markers), the combos point at
-- real clips, a flintlock is held low and ready, and the server honours the enemy the reticle locked: a hit a little
-- out of the swing cone or slightly past reach (lag), never one far away or behind a wall for a shot.
-- Run: python3 tools/cloud.py run tests/step19_combat.luau <version>
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Enemies)
local Trade = require(Shared.Trade)
local HoldPose = require(Shared.Creatures.HoldPose)
local Services = ServerScriptService.Server.Services
local CG = require(Services.CargoService)
local ES = require(Services.EnemyService)

Workspace:SetAttribute("Mode", "Journey")
ES.manual = true
for _, name in { "WorldService", "DataService", "JourneyService", "CamelService", "CargoService", "RoadService", "CampService", "LifeService", "EnemyService" } do
	pcall(require(Services[name]).start)
end
require(Services.CamelService).manual = true

-- clips -------------------------------------------------------------------------------------------------------------------
local MARK = { bladeSlash1 = "Hit", bladeSlash2 = "Hit", bladeThrust = "Hit", clubSmash = "Hit", gunFire = "Fire", slash = "Hit" }
for _, name in { "bladeSlash1", "bladeSlash2", "bladeThrust", "clubSmash", "gunFire", "gunReload", "idle", "walk", "run", "slash", "flinch" } do
	local ok, ks = pcall(function()
		return KeyframeSequenceProvider:GetKeyframeSequenceAsync("rbxassetid://" .. Enemies.ANIMS[name])
	end)
	local frames = ok and ks and #ks:GetKeyframes() or 0
	local marked = MARK[name] == nil
	if ok and ks and MARK[name] then
		for _, d in ks:GetDescendants() do
			marked = marked or (d:IsA("KeyframeMarker") and d.Name == MARK[name])
		end
	end
	check(name .. ": our own clip loads" .. (if MARK[name] then " with its " .. MARK[name] .. " marker" else ""), ok and frames >= 3 and marked, if ok then frames else ks)
	if ok and ks and (name == "walk" or name == "run" or name == "idle") then
		check(name .. " loops", ks.Loop == true)
	end
end
for id, list in Enemies.COMBO do
	local ok = Enemies.WEAPONS[id] ~= nil and #list >= 1
	for _, n in list do
		ok = ok and type(Enemies.ANIMS[n]) == "number"
	end
	check("the " .. id .. " combo plays real clips", ok)
end
check("strides match the raiders' speeds", Enemies.STRIDE.walk <= Enemies.RAIDER.walk and Enemies.STRIDE.run == Enemies.RAIDER.run)
check("a blade is quicker than before", Enemies.WEAPONS.Scimitar.cooldown <= 0.55 and Enemies.WEAPONS.Club.cooldown <= 0.6)
check("a flintlock is held low and ready", HoldPose.pick(nil, nil, 1, false, "HoldGun") == "HoldGun" and HoldPose.pick(nil, nil, 1, false, nil) == "Hold")

-- the server honours the locked enemy ----------------------------------------------------------------------------------
local base = CFrame.new(-2600, 300, 2600)
local floor = Instance.new("Part")
floor.Name = "CombatTestFloor"
floor.Anchored = true
floor.Size = Vector3.new(200, 2, 200)
floor.CFrame = base * CFrame.new(0, -1, 0)
floor.Parent = Workspace

local dummy = Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
dummy.Name = "Fighter"
dummy:PivotTo(base * CFrame.new(0, 3, 0))
dummy.HumanoidRootPart.Anchored = true
dummy.Parent = Workspace
local function fighter(rounds: number?)
	local attrs = { Rounds = rounds or 5 }
	return {
		Character = dummy,
		UserId = -7,
		Name = "Fighter",
		SetAttribute = function(_, k, v)
			attrs[k] = v
		end,
		GetAttribute = function(_, k)
			return attrs[k]
		end,
	}
end

local heldWas = CG.heldId
local holding = "Scimitar"
CG.heldId = function()
	return holding
end

local me = dummy.HumanoidRootPart.Position
local function raiderAt(offset: Vector3)
	local model, rec = ES.spawnRaider(me + offset, { gear = 71037076, target = me })
	if rec then
		rec.root.Anchored = true
		rec.root.CFrame = CFrame.new(me + offset)
		rec.mode = "leave"
	end
	return model, rec
end
local ahead = Vector3.new(0, 0, -1)
local reach = Enemies.WEAPONS.Scimitar.reach

local m1, r1 = raiderAt(Vector3.new(0, 0, reach + 1.6))
if r1 then
	local h0 = r1.hum.Health
	ES.attack(fighter(), ahead, false, nil)
	check("a swing the other way misses a raider just behind", r1.hum.Health == h0)
	ES.attack(fighter(), ahead, false, m1)
	check("but the locked raider is hit (lag slack)", r1.hum.Health < h0, h0 - r1.hum.Health)
end
local m2, r2 = raiderAt(Vector3.new(0, 0, -(reach + Enemies.LAG_SLACK + 4)))
if r2 then
	local h0 = r2.hum.Health
	ES.attack(fighter(), ahead, false, m2)
	check("a locked raider too far away is not hit", r2.hum.Health == h0)
end

holding = "Flintlock"
local m3, r3 = raiderAt(Vector3.new(30, 0, 0))
if r3 then
	local h0 = r3.hum.Health
	ES.attack(fighter(), ahead, false, m3)
	check("a locked raider in clear sight is shot even off the barrel line", r3.hum.Health < h0, h0 - r3.hum.Health)
end
local m4, r4 = raiderAt(Vector3.new(-30, 0, 0))
if r4 then
	local wall = Instance.new("Part")
	wall.Anchored = true
	wall.Size = Vector3.new(1, 14, 14)
	wall.CFrame = CFrame.new(me + Vector3.new(-15, 2, 0))
	wall.Parent = Workspace
	local h0 = r4.hum.Health
	ES.attack(fighter(), Vector3.new(-1, 0, 0), false, m4)
	check("a locked raider behind a wall is not shot", r4.hum.Health == h0)
	wall:Destroy()
end
check("a fake lock (not an enemy) is ignored", pcall(ES.attack, fighter(), ahead, false, floor))
local m5, r5 = raiderAt(Vector3.new(30, 0, 0))
if r5 then
	local h0 = r5.hum.Health
	local dry = fighter(0)
	ES.attack(dry, ahead, false, m5)
	check("no rounds: the flintlock only clicks", r5.hum.Health == h0 and dry:GetAttribute("Rounds") == 0)
	local wet = fighter(2)
	ES.attack(wet, ahead, false, m5)
	check("a shot costs one round", wet:GetAttribute("Rounds") == 1 and r5.hum.Health < h0)
	m5:Destroy()
end
check("ammo: traders sell it, raiders and gunmen drop it, chests hold it", Trade.buyPrice("Ammo", "WellOasis") ~= nil and (Enemies.DROPS.Raider.Ammo or 0) > 0 and (Enemies.DROPS.Gunman.Ammo or 0) > 0 and (CG.CHEST.Ammo or 0) > 0)

-- scorpions come from where nobody looks; jackals scale with the party ---------------------------------------------------
local eye = { pos = me + Vector3.new(0, 6, 0), look = Vector3.new(0, 0, -1) }
-- v27 gunmen, riders, harder nights -----------------------------------------------------------------------------------------
ES.paused = true -- nobody stands in a cloud test: stepping would send them all home before the checks
local gm, grec = ES.spawnRaider(me + Vector3.new(0, 0, -12), { gun = true, target = me })
if grec then
	grec.root.Anchored = true
	check("a gunman holds a flintlock and fights from range", grec.gun == true and grec.mode == "fight" and gm:GetAttribute("Gun") == true)
	local chance = Enemies.hitChance
	Enemies.hitChance = function()
		return 1
	end
	local dh = dummy.Humanoid
	dh.Health = dh.MaxHealth
	grec.nextHit = 0
	ES.gunStep(grec, fighter(), 12)
	check("a gunman aims before he fires (time to react)", dh.Health == dh.MaxHealth and grec.aiming == true)
	task.wait(Enemies.GUNMAN.aim + 0.4)
	check("then the shot lands", dh.Health < dh.MaxHealth, tostring(dh.MaxHealth - dh.Health))
	dh.Health = dh.MaxHealth
	local cover = Instance.new("Part")
	cover.Anchored = true
	cover.Size = Vector3.new(14, 14, 1)
	cover.CFrame = CFrame.new(me + Vector3.new(0, 2, -6))
	cover.Parent = Workspace
	grec.nextHit = 0
	ES.gunStep(grec, fighter(), 12)
	task.wait(Enemies.GUNMAN.aim + 0.4)
	check("a wall between stops a gunman's shot", dh.Health == dh.MaxHealth)
	cover:Destroy()
	Enemies.hitChance = chance
	ES.died(grec)
	ES.remove(grec)
end
check("shots miss more far off, at speed and from a running camel", Enemies.hitChance(10, 0, false) > Enemies.hitChance(60, 0, false) and Enemies.hitChance(20, 0, false) > Enemies.hitChance(20, 30, false) and Enemies.hitChance(20, 0, false) > Enemies.hitChance(20, 0, true) and Enemies.hitChance(200, 40, true) >= 0.12)
local rm, rrec = ES.spawnRider(me, false, me + Vector3.new(40, 0, 0))
if rrec then
	local st = rrec.mount
	local seat = st and st.model:FindFirstChild("Saddle")
	task.wait(0.3)
	local weld = rrec.root:FindFirstChild("RiderWeld")
	check("a rider sits a camel of its own", st ~= nil and rm:GetAttribute("Mounted") == true and st.model:GetAttribute("Raider") == true and weld ~= nil and weld.Part0 == seat and (rrec.root.Position - seat.Position).Magnitude < 4, weld and (rrec.root.Position - seat.Position).Magnitude)
	check("the rider's camel is no one's (no prompts, not a raid target)", st and st.model:GetAttribute("Ambient") == true and st.model:FindFirstChild("RidePrompt", true) == nil)
	check("a rider is driven toward its target", st and st.drive ~= nil and st.drive.speed == Enemies.RIDER.speed)
	local dp = Enemies.riderPoint(me + Vector3.new(40, 0, 0), me, Vector3.zero, 1)
	check("it circles at gun range around the target", math.abs((dp - me).Magnitude - Enemies.RIDER.gap) < 0.5 and (dp - (me + Vector3.new(Enemies.RIDER.gap, 0, 0))).Magnitude > 3, (dp - me).Magnitude)
	local was = string.format("mount=%s dead=%s hp=%s", tostring(rrec.mount ~= nil), tostring(rrec.dead), tostring(rrec.hum.Health))
	ES.stepRider(rrec, 0.2)
	check("with no one left around, it rides off", rrec.mode == "leave" or rrec.gone == true, was)
	local camel = st and st.model
	ES.remove(rrec)
	check("when the rider goes, its camel goes too", camel ~= nil and camel.Parent == nil)
	-- v36: a rider that dies leaves a camel that bolts, then is gone
	local _, r2 = ES.spawnRider(me, false, me + Vector3.new(-40, 0, 0))
	if r2 then
		check("a rider takes 200 whatever the night", r2.hum.MaxHealth == Enemies.RIDER.health, r2.hum.MaxHealth)
		local c2 = r2.mount and r2.mount.model
		ES.hurt(r2, 9999, nil)
		task.wait(0.6)
		check("its camel bolts instead of vanishing", c2 ~= nil and c2.Parent ~= nil and c2:GetAttribute("Riderless") == true, c2 and c2.Parent)
		ES.remove(r2)
		if c2 and c2.Parent then
			require(ServerScriptService.Server.Services.CamelService).despawn(c2)
		end
	end
	local _, r3 = ES.spawnRider(me, false, me + Vector3.new(0, 0, 40))
	if r3 then
		ES.hurtCamel(r3, Enemies.RIDER.camelHealth + 1)
		check("a shot-down camel throws its rider", r3.mount == nil and r3.root:FindFirstChild("RiderWeld") == nil)
		ES.remove(r3)
	end
else
	check("a rider spawns", false, rm)
end
local n1 = Enemies.nightScale(1)
local n3 = Enemies.nightScale(3)
check("night 3 is harder than night 1: faster jackals, tougher raiders, more guns", n3.speed > n1.speed and n3.health > n1.health and n3.guns > n1.guns and n1.speed == 1 and n1.count == 1)
check("difficulty stops growing (no impossible nights)", Enemies.nightScale(30).speed <= 1.4 and Enemies.nightScale(30).count <= 2)
local bj1, br1 = Enemies.budget(0.7, 0.5, 1, 300, 1)
local bj3, br3 = Enemies.budget(0.7, 0.5, 1, 300, 3)
check("more enemies come each night", bj3 > bj1 and br3 >= br1, bj1 .. "/" .. br1 .. " -> " .. bj3 .. "/" .. br3)
ES.nightfall()
ES.nightfall()
check("each nightfall counts up", Workspace:GetAttribute("Threat") >= 2, Workspace:GetAttribute("Threat"))

local wall = Instance.new("Part")
wall.Anchored = true
wall.Size = Vector3.new(16, 12, 1)
wall.CFrame = CFrame.new(me + Vector3.new(0, 3, -20))
wall.Parent = Workspace
check("behind a house wall counts as cover", ES.hidden(me + Vector3.new(0, -1, -30), { eye }) == "cover")
check("in the open right ahead is in plain sight", ES.hidden(me + Vector3.new(14, -1, -25), { eye }) == nil)
check("far off behind you is out of view", ES.hidden(me + Vector3.new(0, -1, 90), { eye }) == "far")
check("close behind you is not hidden enough", ES.hidden(me + Vector3.new(0, -1, 20), { eye }) == nil)
check("hidden only if hidden from everyone", ES.hidden(me + Vector3.new(0, -1, -30), { eye, { pos = me + Vector3.new(0, 6, -40), look = Vector3.new(0, 0, 1) } }) == nil)
wall:Destroy()
local j1 = Enemies.budget(0.13, 0.5, 1, 0)
local j2 = Enemies.budget(0.13, 0.5, 2, 0)
check("2 people meet about 5 jackals from the first night", j2 >= 5 and j2 > j1, j1 .. " -> " .. j2)
check("packs grow with the party", Enemies.packSize(1, 0) == 2 and Enemies.packSize(2, 0) == 3 and Enemies.packSize(2, 0.99) == 5 and Enemies.packSize(6, 0.99) <= 6)

CG.heldId = heldWas
for _, m in { m1, m2, m3, m4 } do
	if m then
		m:Destroy()
	end
end
dummy:Destroy()
floor:Destroy()

for _, r in results do
	print(r)
end
print(string.format("STEP19 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
