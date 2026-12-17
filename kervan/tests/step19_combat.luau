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
check("a flintlock is held low and ready", HoldPose.pick(nil, nil, 1, false, true) == "HoldGun" and HoldPose.pick(nil, nil, 1, false, false) == "Hold")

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
local function fighter()
	local attrs = {}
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

-- scorpions come from where nobody looks; jackals scale with the party ---------------------------------------------------
local eye = { pos = me + Vector3.new(0, 6, 0), look = Vector3.new(0, 0, -1) }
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
