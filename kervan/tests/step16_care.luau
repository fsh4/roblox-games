-- 8d2 cloud test: camel care (wounds from thorn scrub and scorpions, Camel Medicine), the Robux Self Revive (once a
-- caravan, a grace before a wipe, receipts granted once), badges for achievements and our own punch clips.
-- Run: python3 tools/cloud.py run tests/step16_care.luau <version>
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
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
local Config = require(Shared.Config)
local Cargo = require(Shared.Cargo)
local Needs = require(Shared.Needs)
local Items = require(Shared.Items)
local Trade = require(Shared.Trade)
local Journey = require(Shared.Journey)
local Enemies = require(Shared.Enemies)
local Progress = require(Shared.Progress)
local ScorpionRig = require(Shared.ScorpionRig)
local Services = ServerScriptService.Server.Services
local JS = require(Services.JourneyService)
local CS = require(Services.CamelService)
local CG = require(Services.CargoService)
local ES = require(Services.EnemyService)
local LS = require(Services.LifeService)
local DS = require(Services.DataService)
local HZ = require(Services.HazardService)
local Store = require(Services.StoreService)
local PS = require(Services.ProgressService)

Workspace:SetAttribute("Mode", "Journey")
ES.manual = true
for _, name in { "WorldService", "DataService", "JourneyService", "CamelService", "CargoService", "RoadService", "CampService", "LifeService", "EnemyService", "ProgressService", "HazardService", "StoreService" } do
	local ok, err = pcall(require(Services[name]).start)
	check(name .. " starts", ok, err)
end
CS.manual = true

-- medicine and the wound rules -------------------------------------------------------------------------------------
local med = Cargo.CAMEL_FOOD.Medicine
check("Camel Medicine treats wounds (TREAT)", med ~= nil and med.stat == "Wound" and med.word == "TREAT" and med.amount >= 50)
check("Medicine is a light bag item", Items.get("Medicine") ~= nil and Cargo.onYou("Medicine") == "Bag")
check("traders sell it, fallen caravans and chests hold some", Trade.buyPrice("Medicine", "WellOasis") ~= nil and (CG.LOOT.Fallen.Medicine or 0) > 0 and (CG.CHEST.Medicine or 0) > 0)
check("the camel wants medicine only when hurt", Cargo.camelWants(100, 20, "Wound") and not Cargo.camelWants(100, 0, "Wound") and Cargo.camelWants(50, 0, "Feed") and not Cargo.camelWants(99, 50, "Feed"))
check("wounds: no gallop from 50, down at 100", Needs.woundCap("gallop", 49) == "gallop" and Needs.woundCap("gallop", 50) == "trot" and Needs.woundCap("crawl", 60) == "crawl" and Needs.woundCap("gallop", 100) == "down")
check("wounds make the camel tire faster", Needs.woundDrain(0) == 1 and Needs.woundDrain(100) > 1.4)

-- a stand-in owner and camel ------------------------------------------------------------------------------------------
local start = JS.startCF(1)
local base = start * CFrame.new(-600, 0, 700)
local floor = Instance.new("Part")
floor.Name = "CareTestFloor"
floor.Anchored = true
floor.Size = Vector3.new(200, 2, 200)
floor.CFrame = base * CFrame.new(0, -1, 0)
floor.Parent = Workspace
local char = Instance.new("Model")
char.Name = "Carer"
local hrp = Instance.new("Part")
hrp.Name = "HumanoidRootPart"
hrp.Size = Vector3.new(2, 2, 1)
hrp.Anchored = true
hrp.Parent = char
Instance.new("Humanoid").Parent = char
char.PrimaryPart = hrp
char.Parent = Workspace
local attrs = { Thirst = 100 }
local fake = {
	Name = "Carer",
	DisplayName = "Carer",
	UserId = 7,
	Character = char,
	Store = true,
	SetAttribute = function(_, k, v)
		attrs[k] = v
	end,
	GetAttribute = function(_, k)
		return attrs[k]
	end,
}
local ride = CS.spawn("Ride", base * CFrame.new(10, 0, 0), nil).model
CG.registerCamel(ride, "Camel")
local ownedBy = CS.ownedBy
CS.ownedBy = function(pl)
	if pl == fake then
		return ride
	end
	return ownedBy(pl)
end
char:PivotTo(ride.Root.CFrame * CFrame.new(5, 0, 0))
CS.setNeeds(ride, 100)

check("a fresh camel has no wounds", (ride:GetAttribute("Wound") or 0) == 0)
CS.hurt(ride, 30, "Thorns")
check("a cut: wounded, still gallops", ride:GetAttribute("Wound") == 30 and ride:GetAttribute("NeedSpeed") == Config.CAMEL.GALLOP and ride:GetAttribute("Hurt") == 1)
CS.hurt(ride, 25, "Scorpion")
check("badly hurt: it cannot gallop", ride:GetAttribute("Wound") == 55 and ride:GetAttribute("NeedSpeed") == Config.CAMEL.TROT, ride:GetAttribute("NeedSpeed"))
CS.hurt(ride, 60, "Scorpion")
check("at 100 it lies down, for its wounds", ride:GetAttribute("Wound") == 100 and ride:GetAttribute("Down") == true and ride:GetAttribute("DownWhy") == "Wound")
CS.setNeeds(ride, 100)
check("food does not get a wounded camel up", ride:GetAttribute("Down") == true)
CG.add(fake, "Bag", "Medicine")
local treated = CG.feedCamel(fake, "Bag", 1)
check("medicine from the bag treats it and it gets up", treated and ride:GetAttribute("Wound") == 40 and ride:GetAttribute("Down") == false and (attrs.Bag or "") == "", ride:GetAttribute("Wound"))
CS.setWound(ride, 0)
CG.add(fake, "Bag", "Medicine")
check("an unhurt camel refuses medicine", not CG.feedCamel(fake, "Bag", 1) and attrs.Bag == "Medicine")
attrs.Bag = ""

-- thorn scrub ---------------------------------------------------------------------------------------------------------
check("thorn scrub grows by the road (2 looks)", Journey.VARIANTS.Thorns == 2 and Journey.THORN_RADIUS[1] ~= nil)
local plan = JS.state.plan
local thorns = plan and HZ.thornsOf(plan) or {}
check("the plan places thorn bushes", #thorns >= 10, #thorns)
local kit = game:GetService("ServerStorage"):FindFirstChild("JourneyKit")
local anyKit = kit and kit:FindFirstChild("Region1") and kit.Region1:FindFirstChild("Thorns_1")
check("the thorn bush model is in the place", anyKit ~= nil)
local where = ride.Root.Position
local list = { { pos = Vector3.new(where.X + 1, 0, where.Z), r = 2.6 } }
ride:SetAttribute("ForceMoving", true)
local cut = HZ.checkCamel(ride, list, os.clock())
check("a moving camel in the scrub is cut", cut == 1 and ride:GetAttribute("Wound") == HZ.THORN_WOUND, ride:GetAttribute("Wound"))
check("not again from the same bush at once", HZ.checkCamel(ride, list, os.clock()) == 0)
check("a bush further off does nothing", HZ.checkCamel(ride, { { pos = Vector3.new(where.X + 9, 0, where.Z), r = 2.6 } }, os.clock() + 10) == 0)
ride:SetAttribute("ForceMoving", nil)
check("a standing camel is not cut", HZ.checkCamel(ride, list, os.clock() + 10) == 0)
CS.setWound(ride, 0)

-- scorpions -----------------------------------------------------------------------------------------------------------
local rig = ScorpionRig.build(CFrame.new(0, -400 + ScorpionRig.FEET, 0))
local motors, parts = 0, 0
local lowest = math.huge
for _, d in rig:GetDescendants() do
	if d:IsA("Motor6D") then
		motors += 1
	elseif d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
		parts += 1
		lowest = math.min(lowest, d.Position.Y - d.Size.Y / 2)
	end
end
check("a scorpion: body, 6 legs, 2 claws with jaws, a 5-part tail", motors == 1 + 6 + 2 + 2 + ScorpionRig.TAIL and parts >= 30, motors .. " joints, " .. parts .. " parts")
check("its feet are on the ground", math.abs(lowest - -400) < 0.35, lowest + 400)
rig:Destroy()
local rec = ES.spawnScorpion(ride.Root.Position + Vector3.new(30, 0, 0), ride.Root.Position)
check("one comes at once, it never just waits in the sand", rec ~= nil and rec.mode == "come" and rec.model:GetAttribute("State") == "Come" and rec.model:GetAttribute("Enemy") == "Scorpion" and rec.model.Parent == Workspace.Enemies)
check("it is weak: two punches kill it", Enemies.FIST.damage * 2 >= ScorpionRig.HEALTH)
check("by day, a few at most, now and then", Enemies.SCORPION.max <= 3 and Enemies.SCORPION.every[1] >= 45)
if rec then
	rec.model:PivotTo(CFrame.new(ride.Root.Position + Vector3.new(8, 0, 0)))
	ES.stepScorpion(rec, 0.2)
	check("a camel close by: it scuttles at it", rec.mode == "chase" and rec.model:GetAttribute("State") == "Chase" and (rec.hum.WalkToPoint - ride.Root.Position).Magnitude < 3)
	rec.model:PivotTo(CFrame.new(ride.Root.Position + Vector3.new(2, 0, 0)))
	ES.stepScorpion(rec, 0.2)
	check("in reach it stings the camel", rec.stings == 1 and ride:GetAttribute("Wound") == Enemies.SCORPION.wound and rec.model:GetAttribute("Sting") == 1, ride:GetAttribute("Wound"))
	local near = ES.nearest(rec.root.Position)
	check("fists and weapons can find it", near == rec)
	ES.hurt(rec, 999, fake)
	task.wait(0.2)
	check("killed, it lies dead", rec.dead == true and rec.model:GetAttribute("State") == "Dead")
end
CS.setWound(ride, 0)

-- Robux Self Revive -------------------------------------------------------------------------------------------------
check("the Self Revive product is set (19 Robux, made through Open Cloud)", Config.PRODUCTS.SelfRevive == 3746878221)
DS.attach(fake)
check("profiles keep saved revives and receipts", DS.get(fake).ReviveCredits == 0 and type(DS.get(fake).Receipts) == "table" and attrs.ReviveCredits == 0)
local roster = LS.roster
LS.roster = function()
	return { fake }
end
LS.GRACE = 1
check("Carer falls", LS.down(fake, "Scorpion") and LS.isDead(fake))
check("alone and down: the caravan waits instead of ending", not LS.state.ended and Workspace:GetAttribute("WipeAt") ~= nil)
check("can get up alone, once", LS.canSelf(fake))
Store.playerOf = function(id)
	return if id == fake.UserId then fake else nil
end
local GRANTED, LATER = Enum.ProductPurchaseDecision.PurchaseGranted, Enum.ProductPurchaseDecision.NotProcessedYet
local r1 = Store.processReceipt({ PlayerId = 7, ProductId = Config.PRODUCTS.SelfRevive, PurchaseId = "test-1" })
check("buying it: up at once, full of life", r1 == GRANTED and not LS.isDead(fake) and attrs.SelfRevived == true and attrs.Dead == false)
check("the wait is over", Workspace:GetAttribute("WipeAt") == nil)
check("the receipt is kept", table.find(DS.get(fake).Receipts, "test-1") ~= nil)
check("the same receipt again grants nothing new", Store.processReceipt({ PlayerId = 7, ProductId = Config.PRODUCTS.SelfRevive, PurchaseId = "test-1" }) == GRANTED and DS.get(fake).ReviveCredits == 0)
check("an unknown product is not granted", Store.processReceipt({ PlayerId = 7, ProductId = 1, PurchaseId = "test-x" }) == LATER)
check("a missing player is not granted yet", Store.processReceipt({ PlayerId = 99, ProductId = Config.PRODUCTS.SelfRevive, PurchaseId = "test-y" }) == LATER)
LS.down(fake, "Jackal")
check("used this caravan: no second self revive", not LS.canSelf(fake))
local r2 = Store.processReceipt({ PlayerId = 7, ProductId = Config.PRODUCTS.SelfRevive, PurchaseId = "test-2" })
check("bought again anyway: saved for later, not lost", r2 == GRANTED and DS.get(fake).ReviveCredits == 1 and LS.isDead(fake))
check("nobody left who can get up: the caravan is lost", LS.state.ended == true)
LS.state.ended = false
Workspace:SetAttribute("CaravanLost", nil)
LS.dead[fake] = nil
attrs.Dead = false
attrs.SelfRevived = nil
attrs.ReviveCredits = DS.get(fake).ReviveCredits
LS.GRACE = 20
LS.down(fake, "Thirst")
check("a new caravan: the saved revive gets you up for free", LS.requestSelf(fake) and not LS.isDead(fake) and DS.get(fake).ReviveCredits == 0)
LS.roster = roster
LS.dead[fake] = nil

-- ragdoll -----------------------------------------------------------------------------------------------------------
local dummy = game:GetService("Players"):CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
dummy:PivotTo(base * CFrame.new(-20, 4, 0))
dummy.Parent = Workspace
LS.ragdoll(dummy)
local sockets, live = 0, 0
for _, d in dummy:GetDescendants() do
	if d:IsA("BallSocketConstraint") then
		sockets += 1
	elseif d:IsA("Motor6D") and d.Enabled and d.Name ~= "Root" then
		live += 1
	end
end
check("a body goes limp: ball sockets for every limb joint", sockets >= 14 and live == 0, sockets .. " sockets, " .. live .. " motors left")
local kept = LS.keepBody(dummy)
local anchoredAll = kept ~= nil
for _, d in (kept and kept:GetDescendants() or {}) do
	if d:IsA("BasePart") and not d.Anchored then
		anchoredAll = false
	end
end
check("v49: a dead player who leaves keeps a body on the road", kept ~= nil and kept.Parent and kept.Parent.Name == "Bodies" and anchoredAll and kept:FindFirstChildOfClass("Humanoid") ~= nil)
if kept then
	kept:Destroy()
end
dummy:Destroy()
-- a rider who dies comes off the saddle
local rider = game:GetService("Players"):CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
local seat = Instance.new("Seat")
seat.Anchored = true
seat.CFrame = base * CFrame.new(-30, 4, 0)
seat.Parent = Workspace
rider:PivotTo(base * CFrame.new(-30, 6, 0))
rider.Parent = Workspace
seat:Sit(rider:FindFirstChildOfClass("Humanoid"))
task.wait(0.2)
local wasSeated = seat:FindFirstChild("SeatWeld") ~= nil
LS.unseat(rider)
task.wait(0.1)
check("v49: a rider who dies falls off the camel (no seat weld left)", seat:FindFirstChild("SeatWeld") == nil, wasSeated)
rider:Destroy()
seat:Destroy()

-- badges --------------------------------------------------------------------------------------------------------------
local nB = 0
for id, badge in PS.BADGES do
	nB += 1
	check("badge for " .. id .. " is an achievement", Progress.ACH_BY[id] ~= nil and type(badge) == "number" and badge > 0)
end
check("five achievements carry a Roblox badge so far", nB >= 5, nB)
local okInfo, info = pcall(function()
	return game:GetService("BadgeService"):GetBadgeInfoAsync(PS.BADGES.FirstSteps)
end)
check("the First Steps badge exists and is on", okInfo and info and info.IsEnabled == true, okInfo and (info and info.Name) or info)

-- our punch clips -------------------------------------------------------------------------------------------------------
for _, name in { "punch1", "punch2" } do
	local ok, ks = pcall(function()
		return KeyframeSequenceProvider:GetKeyframeSequenceAsync("rbxassetid://" .. Enemies.ANIMS[name])
	end)
	local frames = ok and ks and #ks:GetKeyframes() or 0
	local arm = false
	if ok and ks then
		for _, d in ks:GetDescendants() do
			arm = arm or (d:IsA("Pose") and (d.Name == "RightUpperArm" or d.Name == "LeftUpperArm"))
		end
	end
	check(name .. ": our own clip loads, keyframes move the arms", ok and frames >= 5 and arm and ks.Priority == Enum.AnimationPriority.Action, ok and frames or ks)
end

ES.clear()
CS.ownedBy = ownedBy
CS.despawn(ride)
char:Destroy()
floor:Destroy()
for _, r in results do
	print(r)
end
print(string.format("STEP16 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
