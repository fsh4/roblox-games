-- v21 cloud test: the night's enemies (step 8e). Weapons (items, real Roblox gear, where they come from), how many
-- come at night, raiders dressed from the avatar shop with gear and R15 clips who steal from a camel and drop it when
-- killed, jackal packs built as a rig that stands on its paws, circles, bites, and keeps out of firelight.
-- Run: python3 tools/cloud.py run tests/step15_enemies.luau <version>
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Enemies)
local Items = require(Shared.Items)
local Cargo = require(Shared.Cargo)
local Trade = require(Shared.Trade)
local Progress = require(Shared.Progress)
local JackalRig = require(Shared.JackalRig)
local Services = ServerScriptService.Server.Services
local JS = require(Services.JourneyService)
local CS = require(Services.CamelService)
local CG = require(Services.CargoService)
local Camps = require(Services.CampService)
local ES = require(Services.EnemyService)

Workspace:SetAttribute("Mode", "Journey")
ES.manual = true
for _, name in { "WorldService", "DataService", "JourneyService", "CamelService", "CargoService", "RoadService", "CampService", "LifeService", "EnemyService" } do
	local ok, err = pcall(require(Services[name]).start)
	check(name .. " starts", ok, err)
end
CS.manual = true
local RS = require(Services.RoadService)
-- hold the clock: at 23:00 for the night, at noon for dawn
local function setHour(h)
	for t = 0, RS.DAY + RS.NIGHT, 0.5 do
		if math.abs(RS.hourAt(t) - h) < 0.1 then
			RS.state.clock = t
			break
		end
	end
	RS.state.scale = 0
	Workspace:SetAttribute("Hour", h)
	task.wait(0.4)
end
setHour(23)
check("the test night holds at 23:00", RS.isNight(Workspace:GetAttribute("Hour")), Workspace:GetAttribute("Hour"))

-- weapons -------------------------------------------------------------------------------------------------------------
local wOk = true
for id, w in Enemies.WEAPONS do
	local it = Items.get(id)
	wOk = wOk and it ~= nil and it.group == "Weapon" and Cargo.onYou(id) == "Bag" and w.damage > 0 and w.cooldown > 0
end
check("three weapons, each a light bag item", wOk)
check("a club is weak and quick, a flintlock strong and slow", Enemies.WEAPONS.Club.damage < Enemies.WEAPONS.Scimitar.damage and Enemies.WEAPONS.Flintlock.damage > Enemies.WEAPONS.Scimitar.damage and Enemies.WEAPONS.Flintlock.cooldown > Enemies.WEAPONS.Club.cooldown * 3)
check("a club kills a jackal in two blows, a flintlock a raider in two shots", Enemies.WEAPONS.Club.damage * 2 >= Enemies.JACKAL.health and Enemies.WEAPONS.Flintlock.damage * 2 >= Enemies.RAIDER.health)
-- v22: they hurt more and keep at it; bare hands are weaker than any weapon and cost breath; kills drop feed
check("v22: a jackal bite and a raider cut hurt (12+ / 18+)", Enemies.JACKAL.damage >= 12 and Enemies.RAIDER.damage >= 18, Enemies.JACKAL.damage .. "/" .. Enemies.RAIDER.damage)
local still = Vector3.new(0, 0, 0)
check("v46: a jackal bites only up close (about 3 studs, not 4.5)", Enemies.canBite(Vector3.new(0, 0, 0), Vector3.new(3, 0, 0), still) and not Enemies.canBite(Vector3.new(0, 0, 0), Vector3.new(4.5, 0, 0), still) and Enemies.JACKAL.reach <= 3.5)
check("v46: a jackal aims where a running player really is", not Enemies.canBite(Vector3.new(0, 0, 0), Vector3.new(3, 0, 0), Vector3.new(16, 0, 0)) and Enemies.canBite(Vector3.new(0, 0, 0), Vector3.new(4.2, 0, 0), Vector3.new(-12, 0, 0)))
check("v22: a jackal keeps biting more often than it backs off and chases for seconds", Enemies.JACKAL.stay >= 0.5 and Enemies.JACKAL.chase >= 5)
check("v22: a punch is weaker than a club and costs stamina", Enemies.FIST.damage < Enemies.WEAPONS.Club.damage and Enemies.FIST.kind == "melee" and Enemies.FIST_STAMINA > 0 and Enemies.FIST_SHOW >= 10 and Enemies.FIST_SHOW <= 16)
check("v22: dead jackals and raiders can drop camel feed", (Enemies.DROPS.Jackal.FeedSack or 0) > 0 and (Enemies.DROPS.Jackal.DryGrass or 0) > 0 and (Enemies.DROPS.Raider.FeedSack or 0) > 0)
local Journey = require(ReplicatedStorage.Shared.Journey)
local hasFallen = false
for _, b in Journey.BUILDINGS do
	hasFallen = hasFallen or b[1] == "Fallen"
end
check("v22: fallen caravans lie by the road, with loot", hasFallen and CG.LOOT.Fallen ~= nil)
check("traders sell all three", Trade.buyPrice("Club", "WellOasis") ~= nil and Trade.buyPrice("Scimitar", "MarketOasis") ~= nil and Trade.buyPrice("Flintlock", "MillOasis") ~= nil)
check("clubs in sheds, scimitars in ruins and chests", (CG.LOOT.Shed.Club or 0) > 0 and (CG.LOOT.Ruin.Scimitar or 0) > 0 and (CG.CHEST.Flintlock or 0) > 0)
check("the Guard starts with a scimitar", table.find(Progress.BY.Classes.Guard.start, "Scimitar") ~= nil)
local looksOk = true
for id in Enemies.WEAPONS do
	local ok, m = pcall(Items.build, id, { anchored = true })
	looksOk = looksOk and ok and m.PrimaryPart ~= nil and m:GetExtentsSize().Y < 3.4
end
check("each weapon has a look on the ground", looksOk)

local look = ES.loadGear()
local missing = {}
for id, w in Enemies.WEAPONS do
	local t = look:FindFirstChild(tostring(w.gear))
	if not (t and t:IsA("Tool") and t:FindFirstChild("Handle")) then
		table.insert(missing, id)
	end
end
check("the weapons' Roblox gear loads (club, scimitar, flintlock)", #missing == 0, table.concat(missing, ","))
local rg = 0
for _, id in Enemies.RAIDER_GEAR do
	if look:FindFirstChild(tostring(id)) then
		rg += 1
	end
end
check("the raiders' gear loads", rg == #Enemies.RAIDER_GEAR, rg)
local scriptsLeft = 0
for _, d in look:GetDescendants() do
	if d:IsA("BaseScript") then
		scriptsLeft += 1
	end
end
check("no gear scripts left in the loaded gear", scriptsLeft == 0, scriptsLeft)

-- how many come ---------------------------------------------------------------------------------------------------------
local j0, r0 = Enemies.budget(0.05, 0.5, 1, 0)
check("at the start of the road: a small pack of jackals, no raiders", j0 >= 2 and r0 == 0, j0 .. "/" .. r0)
local j1, r1 = Enemies.budget(0.2, 0.5, 1, 0)
check("a little way in: jackals, no raiders yet", j1 >= 2 and r1 == 0, j1 .. "/" .. r1)
local j2, r2 = Enemies.budget(0.6, 0.5, 1, 0)
local _, r3 = Enemies.budget(0.6, 0.5, 1, 1500)
check("further on: more jackals, raiders come", j2 > j1 and r2 >= 1, j2 .. "/" .. r2)
check("a rich caravan draws more raiders", r3 > r2, r2 .. " -> " .. r3)
local j4, r4 = Enemies.budget(0.6, 0.5, 4, 1500)
check("more people, more of both (within caps)", j4 > j2 and r4 >= r3 and j4 <= Enemies.jackalCap(4) and r4 <= 6, j4 .. "/" .. r4)
local jc = Enemies.budget(0.6, 1, 1, 0)
check("a colder night brings more jackals", jc >= j2, jc)

-- rules -----------------------------------------------------------------------------------------------------------------
local o = Vector3.zero
check("firelight scares a jackal, the dark does not", Enemies.afraid(Vector3.new(10, 0, 0), { o }, {}) ~= nil and Enemies.afraid(Vector3.new(40, 0, 0), { o }, {}) == nil)
check("a torch scares them closer in", Enemies.afraid(Vector3.new(8, 0, 0), {}, { o }) ~= nil and Enemies.afraid(Vector3.new(18, 0, 0), {}, { o }) == nil)
check("a swing hits in front, not behind, not far", Enemies.inSwing(o, Vector3.new(0, 0, -1), Vector3.new(0, 0, -5), 7) and not Enemies.inSwing(o, Vector3.new(0, 0, -1), Vector3.new(0, 0, 5), 7) and not Enemies.inSwing(o, Vector3.new(0, 0, -1), Vector3.new(0, 0, -12), 7))
check("drops: a weighted pick, sometimes nothing", Enemies.pick({ A = 1, [""] = 1 }, 0.1) ~= Enemies.pick({ A = 1, [""] = 1 }, 0.9))

-- the stage ---------------------------------------------------------------------------------------------------------------
local start = JS.startCF(1)
local base = start * CFrame.new(700, 0, -500)
local floor = Instance.new("Part")
floor.Name = "EnemyTestFloor"
floor.Anchored = true
floor.Size = Vector3.new(260, 2, 260)
floor.CFrame = base * CFrame.new(0, -1, 0)
floor.Color = Color3.fromRGB(214, 186, 140)
floor.Parent = Workspace

-- raiders -----------------------------------------------------------------------------------------------------------------
local model, rec = ES.spawnRaider(base.Position + Vector3.new(-30, 0, 0), { thief = true, gear = 71037076, target = base.Position })
check("a raider spawns", model ~= nil and rec ~= nil)
if model and rec then
	local acc, hat, faceAcc = 0, false, false
	for _, a in model:GetChildren() do
		if a:IsA("Accessory") then
			acc += 1
			hat = hat or a.AccessoryType == Enum.AccessoryType.Hat
			faceAcc = faceAcc or a.AccessoryType == Enum.AccessoryType.Face
		end
	end
	check("dressed from the avatar shop: head scarf and bandit mask", acc >= 2 and hat and faceAcc, acc)
	check("robe and trousers on", model:FindFirstChildOfClass("Shirt") ~= nil and model:FindFirstChildOfClass("Pants") ~= nil)
	local held = model:FindFirstChild("Held")
	local hand = model:FindFirstChild("RightHand")
	local h = held and held:FindFirstChild("Handle")
	check("holds the scimitar gear in the right hand", h ~= nil and hand ~= nil and (h.Position - hand.Position).Magnitude < 3, h and hand and (h.Position - hand.Position).Magnitude)
	local n = 0
	for _ in rec.tracks do
		n += 1
	end
	check("its own R15 clips loaded on its Animator (idle, walk, run, slash, lunge, flinch, gun, saddle)", n == 8, n)
	check("health and a quiet name", rec.hum.MaxHealth == Enemies.RAIDER.health and rec.hum.NameDisplayDistance == 0)
	check("no Animate script, the server drives it", model:FindFirstChild("Animate") == nil)
	check("passes through camels like players", rec.root.CollisionGroup == "Players")

	-- a camel with goods
	local camel = CS.spawn("Ride", base * CFrame.new(-8, 0, 0), nil).model
	CG.registerCamel(camel, "Camel")
	for _, id in { "Salt", "Silk", "Waterskin" } do
		CG.addToCamel(camel, id)
	end
	local value = CG.camelValue()
	check("the caravan's worth is counted", value >= Items.value("Silk") + Items.value("Salt"), value)
	-- (no physics runs in a cloud test: check where it walks, then put it there)
	task.wait(0.6)
	local goal = rec.hum.WalkToPoint
	check("runs for the camel", (goal - camel.Root.Position).Magnitude < 4 and rec.hum.WalkSpeed == Enemies.RAIDER.run, string.format("%.1f studs off", (goal - camel.Root.Position).Magnitude))
	check("its idle clip plays while it stands", rec.tracks.idle and rec.tracks.idle.IsPlaying)
	model:PivotTo(camel.Root.CFrame * CFrame.new(4, 0, 0))
	rec.lastPos = rec.root.Position
	local t0, stolen = os.clock(), nil
	while os.clock() - t0 < 8 and not rec.loot do
		task.wait()
	end
	stolen = rec.loot
	check("takes its time at the bags (about 1.6 s)", os.clock() - t0 > 1.2, string.format("%.1f s", os.clock() - t0))
	check("the thief takes the dearest thing", stolen == "Silk", stolen)
	local left = Cargo.decode(camel:GetAttribute("Cargo"))
	check("and it is gone from the camel", table.find(left, "Silk") == nil and #left == 2, camel:GetAttribute("Cargo"))
	check("carries it on its back", model:FindFirstChild("Loot") ~= nil and model:GetAttribute("Loot") == "Silk")
	ES.hurt(rec, 999, nil)
	task.wait(0.5)
	local dropped = false
	for _, m in Workspace.Loose:GetChildren() do
		if m.Name == "Loose_Silk" and (m:GetPivot().Position - rec.root.Position).Magnitude < 12 then
			dropped = true
		end
	end
	check("killed, it drops what it stole", dropped)
	check("a dead raider goes after a while", rec.dead == true)
	CS.despawn(camel)
end

-- jackals -----------------------------------------------------------------------------------------------------------------
local rig = JackalRig.build(CFrame.new(0, -400, 0))
local motors, parts = 0, 0
for _, d in rig:GetDescendants() do
	if d:IsA("Motor6D") then
		motors += 1
	elseif d:IsA("BasePart") then
		parts += 1
	end
end
check("a jackal: two dozen parts, 13 driven joints", parts >= 24 and motors == 13, parts .. " parts, " .. motors .. " joints")
local lowest = math.huge
for _, p in rig:GetChildren() do
	if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
		lowest = math.min(lowest, p.Position.Y - p.Size.Y / 2)
	end
end
check("its paws reach the ground the humanoid stands it on", math.abs((-400 - lowest) - Enemies.JACKAL_FEET) < 0.05, -400 - lowest)
rig:Destroy()

-- a stand-in person for the pack to hunt
local dummy = Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
dummy.Name = "Prey"
dummy:PivotTo(base * CFrame.new(0, 3, 0))
dummy.HumanoidRootPart.Anchored = true
dummy.Parent = Workspace
local attrs = {}
local fake = {
	Character = dummy,
	UserId = -1,
	Name = "Prey",
	SetAttribute = function(_, k, v)
		attrs[k] = v
	end,
	GetAttribute = function(_, k)
		return attrs[k]
	end,
}
local dhum = dummy:FindFirstChildOfClass("Humanoid")
local pack = ES.spawnPack(base.Position, 3, fake)
check("a pack of three comes out of the dark", pack ~= nil and #pack.members == 3)
if pack then
	local far = (pack.members[1].root.Position - base.Position).Magnitude
	check("it starts out of sight (55-80 studs off)", far > 45 and far < 95, math.floor(far))
	local m1 = pack.members[1]
	check("the humanoid holds it at paw height", math.abs(m1.hum.HipHeight + m1.root.Size.Y / 2 - Enemies.JACKAL_FEET) < 0.01)
	task.wait(2)
	local ring = true
	for _, r in pack.members do
		if r.mode == "circle" then
			local d = Vector3.new(r.hum.WalkToPoint.X - base.Position.X, 0, r.hum.WalkToPoint.Z - base.Position.Z).Magnitude
			ring = ring and math.abs(d - Enemies.JACKAL.ring) < 1
		end
	end
	check("they head for spots on a ring around the prey", ring)
	-- put them on the ring and wait for one to dart in
	for i, r in pack.members do
		local a = i * 2.1
		r.model:PivotTo(CFrame.new(base.Position + Vector3.new(math.cos(a) * 17, Enemies.JACKAL_FEET, math.sin(a) * 17)))
		r.lastPos = r.root.Position
	end
	local t0, lunger = os.clock(), nil
	while os.clock() - t0 < 12 and not lunger do
		for _, r in pack.members do
			if r.mode == "lunge" then
				lunger = r
			end
		end
		task.wait(0.05)
	end
	check("one at a time darts in", lunger ~= nil, string.format("%.1f s", os.clock() - t0))
	if lunger then
		check("straight at the prey", (lunger.hum.WalkToPoint - dummy.HumanoidRootPart.Position).Magnitude < 4 or lunger.mode ~= "lunge")
		lunger.model:PivotTo(CFrame.new(base.Position + Vector3.new(3, Enemies.JACKAL_FEET, 0)))
		local t2 = os.clock()
		while os.clock() - t2 < 2 and dhum.Health >= dhum.MaxHealth do
			task.wait(0.05)
		end
	end
	check("it bites", dhum.Health < dhum.MaxHealth and attrs.HurtBy == "Jackal", string.format("%.0f", dhum.Health))
	local bites = 0
	for _, r in pack.members do
		bites += r.model:GetAttribute("Bite") or 0
	end
	check("the bite shows (Bite counts up for the clients)", bites >= 1, bites)

	-- light a fire at the prey: whoever stands in its light runs, the rest circle outside it and nobody darts in
	local fire = Camps.makeFire(base.Position, 600)
	dhum.Health = dhum.MaxHealth
	local inLight = pack.members[2]
	inLight.model:PivotTo(CFrame.new(base.Position + Vector3.new(0, Enemies.JACKAL_FEET, 8)))
	task.wait(0.6)
	check("a jackal in the firelight turns and runs", inLight.mode == "flee" and inLight.model:GetAttribute("State") == "Fear", inLight.mode)
	local away = Vector3.new(inLight.hum.WalkToPoint.X - base.Position.X, 0, inLight.hum.WalkToPoint.Z - base.Position.Z).Magnitude
	check("away from the fire", away > 8 + 6, string.format("%.1f", away))
	for i, r in pack.members do
		local a = i * 2.1
		r.model:PivotTo(CFrame.new(base.Position + Vector3.new(math.cos(a) * 30, Enemies.JACKAL_FEET, math.sin(a) * 30)))
		r.lastPos = r.root.Position
	end
	local lunged, nearest = false, math.huge
	local t1 = os.clock()
	while os.clock() - t1 < 6 do
		for _, r in pack.members do
			if r.hum.Health > 0 then
				lunged = lunged or r.mode == "lunge"
				if r.mode == "circle" then
					nearest = math.min(nearest, Vector3.new(r.hum.WalkToPoint.X - base.Position.X, 0, r.hum.WalkToPoint.Z - base.Position.Z).Magnitude)
				end
			end
		end
		task.wait(0.1)
	end
	check("by a burning fire nobody darts in", not lunged and dhum.Health >= dhum.MaxHealth)
	check("and they circle outside its light", nearest >= Enemies.JACKAL.fire, string.format("%.1f studs", nearest))
	if fire then
		fire:Destroy()
	end

	local victim = pack.members[1]
	ES.hurt(victim, 10, nil)
	check("v22: a hurt jackal yelps and runs, or turns on you", victim.mode == "flee" or victim.mode == "lunge", victim.mode)
	ES.hurt(victim, 999, nil)
	task.wait(0.3)
	check("killed, it lies dead", victim.model:GetAttribute("State") == "Dead" and victim.dead == true)

	-- dawn: the rest go
	setHour(12)
	task.wait(1)
	local leaving = true
	for _, r in pack.members do
		if r.hum.Health > 0 and not r.gone then
			leaving = leaving and r.mode == "leave"
		end
	end
	check("at dawn the rest slink away", leaving)
end

ES.clear()
dummy:Destroy()
floor:Destroy()
for _, r in results do
	print(r)
end
print(string.format("STEP15 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
