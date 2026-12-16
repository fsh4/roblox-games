-- v18 cloud test: death, revive and progression. Ranks from merit, the classes / camel breeds / gear Yusuf sells
-- (rank and silver checks, buying, picking, bad profiles cleaned), what a loadout puts on the player and the camel,
-- camel capacity from its own attributes, falling and being revived (Healer and bandage), the caravan lost when
-- nobody stands, and the run summary with merit and achievements.
-- Run: python3 tools/cloud.py run tests/step13_progress.luau <version>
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
local Progress = require(Shared.Progress)
local Cargo = require(Shared.Cargo)
local Services = ServerScriptService.Server.Services
local DS = require(Services.DataService)
local CS = require(Services.CamelService)
local CG = require(Services.CargoService)
local LS = require(Services.LifeService)
local PS = require(Services.ProgressService)
local TS = require(Services.TallyService)

Workspace:SetAttribute("Mode", "Journey")
for _, name in { "WorldService", "DataService", "JourneyService", "CamelService", "CargoService", "LifeService", "ProgressService", "TallyService" } do
	local ok, err = pcall(require(Services[name]).start)
	check(name .. " starts", ok, err)
end
CS.manual = true
PS.COOLDOWN = 0

-- ranks ------------------------------------------------------------------------------------------------------------
check("rank 1 at 0 merit, rank 2 at 100", Progress.rank(0) == 1 and Progress.rank(99) == 1 and Progress.rank(100) == 2)
local r, into, span = Progress.rank(150)
check("progress inside a rank", r == 2 and into == 50 and span == Progress.need(3) - 100, string.format("%d %d %d", r, into, span))
check("each rank costs more than the last", Progress.need(5) - Progress.need(4) > Progress.need(4) - Progress.need(3))
check("rank stops at the top", Progress.rank(1e9) == Progress.MAX_RANK)
local firstRun = Progress.meritFor({ km = 36, oases = 3, nights = 1, revives = 0, arrived = true })
check("a whole first road is worth about a rank", firstRun >= Progress.need(2) and firstRun < Progress.need(3), firstRun)

-- what Yusuf sells ------------------------------------------------------------------------------------------------
local everyKind = true
for kind, list in Progress.KINDS do
	for _, e in list do
		everyKind = everyKind and Progress.BY[kind][e.id] == e and type(e.name) == "string" and type(e.perks) == "table" and e.rank >= 1
	end
end
check("every class, breed and gear has a name, perks and a rank", everyKind)
check("five classes, four breeds, three gear", #Progress.CLASSES == 5 and #Progress.CAMELS == 4 and #Progress.GEAR == 3)
local p0 = Progress.defaults()
p0.Merit, p0.Silver = 0, 1000
check("a new profile owns the Traveler and the Desert camel", p0.Owned.Classes.Traveler and p0.Owned.Camels.Desert and p0.Class == "Traveler")
check("rank too low", select(2, Progress.canBuy(p0, "Classes", "Healer")) == "rank")
p0.Merit = Progress.need(6)
check("rank high enough: can buy", (Progress.canBuy(p0, "Classes", "Healer")))
p0.Silver = 10
check("not enough silver", select(2, Progress.canBuy(p0, "Classes", "Healer")) == "poor")
check("already owned", select(2, Progress.canBuy(p0, "Classes", "Traveler")) == "owned")
check("unknown things are refused", select(2, Progress.canBuy(p0, "Classes", "Wizard")) == "item" and select(2, Progress.canBuy(p0, "Hats", "Fez")) == "item" and select(2, Progress.canBuy(p0, "Classes", 5)) == "item")
check("gear cannot be picked like a class", not Progress.canPick(p0, "Gear", "Bell") and Progress.canPick(p0, "Classes", "Traveler"))

-- loadouts ---------------------------------------------------------------------------------------------------------
local lo = Progress.loadout(p0)
check("Traveler: plain 100 health, an extra Waterskin", lo.health == 100 and lo.speed == 1 and lo.start[1] == "Waterskin")
check("Desert camel: 18 slots, 220 kg", lo.camel.slots == 18 and lo.camel.kg == 220 and lo.camel.speed == 1 and not lo.camel.cover)
p0.Owned.Classes.Guard, p0.Class = true, "Guard"
lo = Progress.loadout(p0)
check("Guard: 150 health and slower chill", lo.health == 150 and lo.chill < 1)
p0.Owned.Classes.Cameleer, p0.Class = true, "Cameleer"
p0.Owned.Camels.Royal, p0.Camel = true, "Royal"
lo = Progress.loadout(p0)
check("Cameleer on a White Royal: the camel needs less twice over", math.abs(lo.camel.need - 0.75 * 0.8) < 1e-6 and lo.camel.call == 2, lo.camel.need)
p0.Owned.Gear.Saddlebags, p0.Owned.Gear.Bell, p0.Owned.Gear.Cover = true, true, true
lo = Progress.loadout(p0)
check("Royal + saddlebags: 25 slots, 300 kg", lo.camel.slots == 25 and lo.camel.kg == 300, lo.camel.slots .. " / " .. lo.camel.kg)
check("the bell stacks with the Cameleer's call", lo.camel.call == 3 and lo.camel.cover)
p0.Camel = "Hejin"
p0.Owned.Camels.Hejin = true
check("the racing Hejin is faster but carries less", Progress.loadout(p0).camel.speed > 1 and Progress.loadout(p0).camel.slots < 25)
local biggest = 0
for _, b in Progress.CAMELS do
	biggest = math.max(biggest, Progress.BASE_SLOTS + (b.slots or 0) + 4)
end
check("the biggest camel with saddlebags still fits the slot map", biggest <= Cargo.MAX_CAMEL_SLOTS, biggest)

-- a camel's own capacity -------------------------------------------------------------------------------------------
local m = Instance.new("Model")
m:SetAttribute("CamelSlots", 24)
m:SetAttribute("CamelKg", 320)
local h = Cargo.holder("Camel", m)
check("capacity comes from the camel", h.slots == 24 and h.limit == 320 and Cargo.holder("Camel").slots == 18)
local full = {}
for i = 1, 18 do
	full[i] = "Salt"
end
check("a big camel takes a 19th thing, a plain one does not", Cargo.canAdd("Camel", full, "Salt", m) and not Cargo.canAdd("Camel", full, "Salt"))
local plain, covered = Cargo.speedFactor(300, 220), Cargo.speedFactor(300, 220, true)
check("the saddle cover halves the overload slowdown", math.abs((1 - covered) - (1 - plain) / 2) < 1e-6, string.format("%.3f / %.3f", plain, covered))
check("the BagPanel lays out 28 places", #Cargo.SLOTS.Camel >= Cargo.MAX_CAMEL_SLOTS and #Cargo.layout("Camel", full, m) >= 0)

-- profiles ---------------------------------------------------------------------------------------------------------
local function fake(name, id)
	local attrs = {}
	return {
		Name = name,
		DisplayName = name,
		UserId = id,
		Parent = Players,
		SetAttribute = function(_, k, v)
			attrs[k] = v
		end,
		GetAttribute = function(_, k)
			return attrs[k]
		end,
	}
end
local function body(at)
	local char = Instance.new("Model")
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Anchored = true
	hrp.CFrame = CFrame.new(at)
	hrp.Parent = char
	local hum = Instance.new("Humanoid")
	hum.Parent = char
	char.PrimaryPart = hrp
	char.Parent = Workspace
	return char, hum
end
local A, B = fake("Asel", 901), fake("Baran", 902)
local junk = DS.attach(B, { Merit = 5, Silver = 40, Owned = { Classes = { Wizard = true, Scout = "yes" } }, Class = "Scout", Camel = 7, Achieved = { FirstSteps = 123, Fake = 1 } })
check("a broken profile is cleaned", junk.Class == "Traveler" and junk.Camel == "Desert" and junk.Owned.Classes.Wizard == nil and junk.Owned.Classes.Scout == nil and junk.Owned.Classes.Traveler and junk.Achieved.FirstSteps == 123 and junk.Achieved.Fake == nil)
check("old stats get the new counters", junk.Stats ~= nil and junk.Stats.Arrivals == 0 and junk.Stats.Revives == 0)
local da = DS.attach(A, { Merit = 0, Silver = 1000 })
check("attributes show rank and class", A:GetAttribute("Rank") == 1 and A:GetAttribute("Class") == "Traveler" and A:GetAttribute("CamelBreed") == "Desert")

local ok, why = PS.buy(A, "Classes", "Scout")
check("buying above your rank fails", not ok and why == "rank", why)
DS.change(A, function(d)
	d.Merit = Progress.need(6)
end)
ok, why = PS.buy(A, "Classes", "Healer")
check("buying the Healer at rank 6", ok and da.Silver == 600 and da.Class == "Healer" and A:GetAttribute("Class") == "Healer", why)
check("owned list on the player", string.find(A:GetAttribute("OwnedClasses") or "", "Healer") ~= nil)
ok, why = PS.buy(A, "Classes", "Healer")
check("cannot buy it twice", not ok and why == "owned")
ok = PS.buy(A, "Gear", "Bell")
check("gear is owned, not picked", ok and da.Owned.Gear.Bell and da.Class == "Healer" and da.Silver == 480)
ok, why = PS.buy(A, "Camels", "Royal")
check("the White Royal waits for rank 7", not ok and why == "rank", why)
DS.change(A, function(d)
	d.Silver = 100
end)
ok, why = PS.buy(A, "Camels", "Hejin")
check("a Racing Hejin costs more than you have", not ok and why == "poor", why)
check("pick back the Traveler, then the Healer", PS.pick(A, "Classes", "Traveler") and da.Class == "Traveler" and PS.pick(A, "Classes", "Healer") and da.Class == "Healer")
check("cannot pick what you do not own", not PS.pick(A, "Classes", "Guard") and not PS.pick(A, "Camels", "Royal"))
local fitted = PS.fitPlayer(A)
check("the Healer's revive and bandage bonus go on the player", fitted ~= nil and A:GetAttribute("FreeRevive") == true and A:GetAttribute("BandageMul") == 2 and A:GetAttribute("MaxHealth") == 100)

-- the camel wears its breed ----------------------------------------------------------------------------------------
local base = CFrame.new(0, 400, 0)
local floor = Instance.new("Part")
floor.Anchored = true
floor.Size = Vector3.new(200, 2, 200)
floor.CFrame = base * CFrame.new(0, -1, 0)
floor.Parent = Workspace
local camel = CS.spawn("Ride", base * CFrame.new(-30, 3, 30), A).model
local camelFit = Progress.loadout({ Owned = { Gear = { Saddlebags = true } }, Class = "Cameleer", Camel = "Hauler" }).camel
CS.fit(camel, camelFit)
check("breed attributes on the camel", camel:GetAttribute("Breed") == "Hauler" and camel:GetAttribute("CamelSlots") == 28 and camel:GetAttribute("CamelKg") == 360 and camel:GetAttribute("RideHeat") == 4 and camel:GetAttribute("CallMul") == 2)
check("the bags follow the camel", Cargo.holder("Camel", camel).slots == 28)
CS.despawn(camel)

-- falling and getting up ---------------------------------------------------------------------------------------------
local roster = LS.roster
LS.roster = function()
	return { A, B }
end
local charA, humA = body(base.Position + Vector3.new(0, 3, 0))
A.Character = charA
DS.attach(B, { Merit = 0, Silver = 0 })
check("both travellers stand", #LS.alive() == 2 and not LS.isDead(B))
check("Baran falls of thirst", LS.down(B, "Thirst") and LS.isDead(B) and B:GetAttribute("Dead") == true and B:GetAttribute("DeathCause") == "Died of thirst")
check("you cannot fall twice", not LS.down(B, "Hunger"))
check("one still stands: the caravan goes on", not LS.state.ended and #LS.alive() == 1)
local merit0 = TS.of(A).meritBefore
ok, why = LS.revive(A, B)
task.wait(0.1)
check("the Healer revives without a bandage, paying 40% health", ok and math.abs(humA.Health - 60) < 0.5 and not LS.isDead(B) and B:GetAttribute("Dead") == false, why)
check("Baran gets up with water and food", (B:GetAttribute("Thirst") or 0) >= 40 and (B:GetAttribute("Hunger") or 0) >= 40)
check("the revive is counted", TS.of(A).revives == 1 and TS.of(B).deaths == 1)
LS.down(B, "Warmth")
LS.dead[B].cf = CFrame.new(base.Position + Vector3.new(500, 0, 0))
ok, why = LS.revive(A, B)
check("too far from the body", not ok and why == "Get closer to the body", why)
LS.dead[B].cf = nil
humA.Health = 20
ok, why = LS.revive(A, B)
check("a weak Healer needs a bandage", not ok and why == "Too weak to heal - use a bandage", why)
CG.add(A, "Bag", "Bandage")
ok, why = LS.revive(A, B)
check("the bandage is used", ok and not LS.isDead(B) and not CG.takeItem(A, "Bandage"), why)
check("the dead cannot revive", select(1, LS.revive(B, A)) == false)

local wiped = false
local onWipe = LS.onWipe
LS.onWipe = function()
	wiped = true
end
LS.down(A, "Hunger")
LS.down(B, "Thirst")
task.wait(0.1)
check("nobody stands: the caravan is lost", LS.state.ended and wiped and Workspace:GetAttribute("CaravanLost") == true)
check("after the end nobody can be revived", select(2, LS.revive(A, B)) == "The caravan has ended")
LS.onWipe = onWipe

-- the summary --------------------------------------------------------------------------------------------------------
local t = TS.of(A)
t.km, t.oases, t.nights, t.silver, t.sold = 12.6, 2, 1, 140, 3
local s = TS.finish(A, "arrived")
check("the summary is filled", s.how == "arrived" and s.km == 12.6 and s.nights == 1 and s.revives == 2 and s.party == 2 and s.silver == 140)
local have = {}
for _, id in s.achieved do
	have[id] = true
end
check("earned: First Steps, Night Owl, Good Friend, Blue Dome", have.FirstSteps and have.NightOwl and have.GoodFriend and have.BlueDome, table.concat(s.achieved, ","))
check("not earned: Lone Rider (there were two), No One Left Behind (both fell)", not have.LoneRider and not have.NoOneBehind)
local d = DS.get(A)
check("merit is paid once and adds up", s.meritAfter - s.meritBefore == s.merit and d.Merit == s.meritAfter and s.meritBefore == merit0, string.format("%d -> %d (+%d)", s.meritBefore, s.meritAfter, s.merit))
check("achievements are saved with a time", d.Achieved.BlueDome ~= nil and d.Achieved.FirstSteps ~= nil)
check("lifetime stats grow", d.Stats.Arrivals == 1 and d.Stats.Runs == 1 and d.Stats.Revives == 2 and d.Stats.BestKm == 12.6)
check("finishing twice pays nothing more", TS.finish(A, "arrived") == s and d.Merit == s.meritAfter)
check("the same achievement is never paid twice", PS.award(A, { "BlueDome" }) == 0)
local sb = TS.finish(B, "lost")
check("Baran's road ends lost, with no arrival", sb.how == "lost" and DS.get(B).Stats.Arrivals == 0 and DS.get(B).Stats.Deaths == 3)

LS.roster = roster
LS.state.ended = false
table.clear(LS.dead)
Workspace:SetAttribute("CaravanLost", nil)
charA:Destroy()
floor:Destroy()
for _, line in results do
	print(line)
end
print(string.format("STEP13 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
