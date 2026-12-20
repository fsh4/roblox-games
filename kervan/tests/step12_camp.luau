-- v17 cloud test: camp and night. The cold night and the warmth it takes, fires (lighting, feeding, burning down,
-- warming who stands near), the tent (pitching, room checks, a roof from the cold, beds, sleep only after dark, the
-- night running faster while you sleep, dawn waking you, packing it up) and where wood and tents come from.
-- Run: python3 tools/cloud.py run tests/step12_camp.luau <version>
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
local Camp = require(Shared.Camp)
local CampModels = require(Shared.CampModels)
local Needs = require(Shared.Needs)
local Cargo = require(Shared.Cargo)
local Trade = require(Shared.Trade)
local Services = ServerScriptService.Server.Services
local JS = require(Services.JourneyService)
local CS = require(Services.CamelService)
local CG = require(Services.CargoService)
local RS = require(Services.RoadService)
local Camps = require(Services.CampService)

Workspace:SetAttribute("Mode", "Journey")
for _, name in { "WorldService", "DataService", "JourneyService", "CamelService", "CargoService", "CampService" } do
	local ok, err = pcall(require(Services[name]).start)
	check(name .. " starts", ok, err)
end
CS.manual = true

-- the cold night ---------------------------------------------------------------------------------------------------
check("noon is 44 C, the small hours fall below zero", math.abs(Needs.sunTemp(14) - 44) < 0.5 and Needs.sunTemp(2) < 0, string.format("%.1f", Needs.sunTemp(2)))
check("evening is still warm, the cold comes near midnight", Needs.sunTemp(19) > Camp.WARM and Needs.sunTemp(0) < Camp.COLD, string.format("%.1f / %.1f", Needs.sunTemp(19), Needs.sunTemp(0)))
check("in the open at 2:00 you lose warmth", Camp.warmthRate(Needs.temperature(2, nil, 0, false)) < 0)
check("under a roof at 2:00 you do not", Camp.warmthRate(Needs.temperature(2, nil, 0, true)) >= 0, string.format("%.1f", Needs.temperature(2, nil, 0, true)))
check("a fire 4 studs away warms you back up at 2:00", Camp.warmthRate(Needs.temperature(2) + Camp.heat(4, 100)) > 0)
-- how long the cold lasts in real seconds (a night is RS.NIGHT for 12 hours) against how long warmth lasts out there
local coldHours = 0
for h = 18, 30, 0.25 do
	if Needs.sunTemp(h % 24) < Camp.COLD then
		coldHours += 0.25
	end
end
local coldSeconds = coldHours / 12 * RS.NIGHT
local freezeSeconds = 100 / -Camp.warmthRate(Needs.sunTemp(1))
check("the cold lasts longer than your warmth: without fire or roof it hurts", freezeSeconds < coldSeconds, string.format("freeze %.0f s, cold %.0f s", freezeSeconds, coldSeconds))
check("but not at once: over a minute to freeze", freezeSeconds > 60, freezeSeconds)
check("fire heat falls off with distance and is gone at the edge", Camp.heat(0, 100) == Camp.FIRE_HEAT and Camp.heat(9, 100) < Camp.FIRE_HEAT and Camp.heat(Camp.FIRE_RADIUS, 100) == 0)
check("embers give half", math.abs(Camp.heat(4, 5) - Camp.heat(4, 100) / 2) < 0.01)
check("the night runs 6x with everyone asleep, 3.5x with half", Camp.timeScale(2, 2) == 6 and Camp.timeScale(1, 2) == 3.5 and Camp.timeScale(0, 2) == 1)
check("sleep from 19:00 to 5:00", Camp.canSleep(23) and Camp.canSleep(2) and not Camp.canSleep(12) and not Camp.canSleep(6))
check("times read as minutes", Camp.clock(150) == "2:30" and Camp.clock(45) == "0:45")
check("the HUD calls the deep cold FREEZING", Needs.feel(-3) == "FREEZING" and Needs.feel(4) == "COLD")

-- wood, tents and where they come from --------------------------------------------------------------------------------
local fuelOk = true
for id, sec in Camp.FUEL do
	local u = Cargo.USE[id]
	fuelOk = fuelOk and u ~= nil and u.stat == "Fire" and u.amount == sec
end
check("every fuel burns: firewood, brushwood, dry grass", fuelOk)
check("a tent can be pitched", Cargo.USE.Tent ~= nil and Cargo.USE.Tent.stat == "Tent")
check("a water barrel is one big drink now, not endless", Cargo.USE.WaterBarrel.keep == nil and Cargo.USE.WaterBarrel.amount == 100)
check("houses and hamlets hold firewood, camps hold tents", (CG.LOOT.House.Firewood or 0) > 0 and (CG.LOOT.Hamlet.Firewood or 0) > 0 and (CG.LOOT.Tent.Tent or 0) >= 1)
check("every camel leaves with firewood for one fire", table.find(CG.START_PACK, "Firewood") ~= nil)
check("traders sell firewood and tents", Trade.buyPrice("Firewood", "WellOasis") ~= nil and Trade.buyPrice("Tent", "MarketOasis") ~= nil)

-- the models -----------------------------------------------------------------------------------------------------------
local fm = CampModels.fire(CFrame.new(0, -500, 0), 3)
check("a fire: ash bed, glow, flame point, ring of stones", fm.PrimaryPart and fm.PrimaryPart.Name == "Ash" and fm:FindFirstChild("Glow") and fm.PrimaryPart:FindFirstChild("Flame") and #fm:GetChildren() > 12)
fm:Destroy()
local tm = CampModels.tent(CFrame.new(0, -500, 0))
check("a tent: two beds, a door, a floor", tm:FindFirstChild("Bed1") and tm:FindFirstChild("Bed2") and tm.PrimaryPart and tm.PrimaryPart:FindFirstChild("Door"))
tm:Destroy()

-- a player on open ground -------------------------------------------------------------------------------------------------
local start = JS.startCF(1)
local base = start * CFrame.new(-400, 0, 260)
local floor = Instance.new("Part")
floor.Name = "CampTestFloor"
floor.Anchored = true
floor.Size = Vector3.new(160, 2, 160)
floor.CFrame = base * CFrame.new(0, -1, 0)
floor.Parent = Workspace

local char = Instance.new("Model")
char.Name = "Camp Tester"
local hrp = Instance.new("Part")
hrp.Name = "HumanoidRootPart"
hrp.Size = Vector3.new(2, 2, 1)
hrp.Anchored = true
hrp.Parent = char
local hum = Instance.new("Humanoid")
hum.Parent = char
char.PrimaryPart = hrp
char.Parent = Workspace
local attrs = { Silver = 0, Thirst = 100 }
local fake = {
	Name = "CampTester",
	DisplayName = "CampTester",
	UserId = 7,
	Character = char,
	Parent = Players,
	SetAttribute = function(_, k, v)
		attrs[k] = v
	end,
	GetAttribute = function(_, k)
		return attrs[k]
	end,
}
local ride = CS.spawn("Ride", base * CFrame.new(-30, 3, 30), fake).model
CG.registerCamel(ride, "Camel")
local ownedBy = CS.ownedBy
CS.ownedBy = function(pl)
	if pl == fake then
		return ride
	end
	return ownedBy(pl)
end
local function at(cf)
	char:PivotTo(cf)
end
local here = base * CFrame.new(0, 3, 0)
at(here)

-- fire ---------------------------------------------------------------------------------------------------------------------
local campFolder = Workspace:FindFirstChild("Camp")
CG.add(fake, "Bag", "Firewood")
CG.equip(fake, 1)
local lit = CG.use(fake)
local fire = next(Camps.fires)
check("hold firewood and USE: a fire at your feet, the wood gone", lit and fire ~= nil and attrs.Bag == "" and fire.Parent == campFolder, attrs.Bag)
-- v49 night guide: one bundle of firewood for a traveller who has none, once a run
do
	local camelCargo = ride:GetAttribute("Cargo") or ""
	local hadOnCamel = string.find(camelCargo, "Firewood", 1, true) ~= nil
	local where = RS.nightWood(fake)
	if hadOnCamel then
		check("v49: firewood already on the camel: none given", where == nil)
	else
		check("v49: no firewood: the night guide puts a bundle in your bag", where == "Bag" and attrs.Bag == "Firewood", where)
		check("v49: only once a run", RS.nightWood(fake) == nil)
		CG.takeAt(fake, "Bag", 1)
	end
	RS.woodGiven[fake] = nil
end
if fire then
	local d = (fire.PrimaryPart.Position - hrp.Position) * Vector3.new(1, 0, 1)
	check("it burns 2:30 and sits just in front of you", fire:GetAttribute("Fuel") == 150 and d.Magnitude < 4 and d:Dot(hrp.CFrame.LookVector) > 0, d.Magnitude)
	local light = fire.PrimaryPart.Flame:FindFirstChildOfClass("PointLight")
	check("it lights the dark", light ~= nil and light.Enabled and light.Range >= 20)
	CG.add(fake, "Bag", "Brushwood")
	CG.equip(fake, 1)
	local fed = CG.use(fake)
	check("brushwood by the fire goes on it: +45 s, no second fire", fed and Camps.fires[fire].fuel == 195 and attrs.Bag == "", Camps.fires[fire].fuel)
	local n = 0
	for _ in Camps.fires do
		n += 1
	end
	check("still one fire", n == 1, n)
	Camps.fires[fire].fuel = Camp.FIRE_MAX
	CG.add(fake, "Bag", "DryGrass")
	CG.equip(fake, 1)
	check("a fire burning high takes no more: the grass stays with you", not CG.use(fake) and attrs.Bag == "DryGrass")
	CG.add(fake, "Bag", "Torch")
	-- warmth
	local close = Camps.heatFor(fake, hrp, hum)
	at(here * CFrame.new(0, 0, 40))
	local far = Camps.heatFor(fake, hrp, hum)
	check("standing by the fire warms you a lot, far away not at all", close > 15 and far == 0, string.format("%.1f / %.1f", close, far))
	CG.equip(fake, 2)
	check("a torch in your hand warms a little", Camps.heatFor(fake, hrp, hum) == Camp.CARRY_HEAT.Torch, Camps.heatFor(fake, hrp, hum))
	CG.equip(fake, 0)
	at(here)
	-- burning down
	Camps.stepFires(Camp.FIRE_MAX + 1)
	check("left alone it burns out and gives no more warmth", fire:GetAttribute("Fuel") == 0 and not light.Enabled and Camps.heatFor(fake, hrp, hum) == 0)
	Camps.stepFires(Camps.ASH_TIME + 1)
	check("the cold stones clear away after a while", fire.Parent == nil and Camps.fires[fire] == nil)
end
check("no wood in hand, nothing to burn", not CG.use(fake))

-- tent ---------------------------------------------------------------------------------------------------------------------
at(here * CFrame.new(30, 0, 0))
local spotCF = hrp.CFrame
CG.add(fake, "Carry", "Tent")
local pitched = CG.use(fake)
local tent = next(Camps.tents)
check("hold the tent and USE: it stands in front of you, packed away from your arms", pitched and tent ~= nil and attrs.Carry == "" and tent:GetAttribute("Owner") == 7, attrs.Carry)
if tent then
	local floorPart = tent.PrimaryPart
	local toMe = (spotCF.Position - floorPart.Position) * Vector3.new(1, 0, 1)
	check("its door faces you", floorPart.CFrame.LookVector:Dot(toMe.Unit) > 0.95)
	check("it has Sleep and Pack up", tent:FindFirstChild("Sleep", true) ~= nil and tent:FindFirstChild("Pack", true) ~= nil)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { tent }
	local up = Workspace:Raycast(floorPart.Position + Vector3.new(0, 2, 0), Vector3.new(0, 40, 0), params)
	check("inside, there is a roof over you (shelter)", up ~= nil and up.Instance.Name == "Roof", up and up.Instance.Name)
	-- a second tent right beside it
	CG.add(fake, "Carry", "Tent")
	check("a second tent too close is refused and stays in your arms", not CG.use(fake) and attrs.Carry == "Tent")
	CG.drop(fake, "Carry", 1)
	-- sleep
	Workspace:SetAttribute("Hour", 12)
	local okDay, whyDay = Camps.sleep(fake, tent)
	check("no sleeping in daylight", not okDay and string.find(whyDay or "", "dark") ~= nil, whyDay)
	Workspace:SetAttribute("Hour", 23)
	ride:PivotTo(spotCF * CFrame.new(10, 3, 10))
	local okNight = Camps.sleep(fake, tent)
	check("after dark: you lie down in a bed", okNight and attrs.Sleeping == true and hrp.Anchored and Camps.tents[tent].beds[1] == fake)
	check("your camel near you lies down to rest too", ride:GetAttribute("Gait") == "Kneel" or ride:GetAttribute("Gait") == "Rest", ride:GetAttribute("Gait"))
	Camps.stepSleep()
	check("the night runs faster while you sleep", RS.state.scale == Camp.SLEEP_SPEED and Workspace:GetAttribute("NightSpeed") == Camp.SLEEP_SPEED, RS.state.scale)
	local c0 = RS.state.clock
	pcall(RS.step, 1)
	check("the road clock moves with it", math.abs(RS.state.clock - c0 - Camp.SLEEP_SPEED) < 0.01, RS.state.clock - c0)
	Workspace:SetAttribute("Hour", 23) -- the road step set the hour from its own clock
	-- someone else takes the other bed; a third finds none
	local function stranger(uid)
		local ch = char:Clone()
		ch.Parent = Workspace
		local a = {}
		return {
			Name = "S" .. uid,
			DisplayName = "S" .. uid,
			UserId = uid,
			Character = ch,
			Parent = Players,
			SetAttribute = function(_, k, v)
				a[k] = v
			end,
			GetAttribute = function(_, k)
				return a[k]
			end,
		}, a, ch
	end
	local s2, a2, ch2 = stranger(8)
	ch2.HumanoidRootPart.Anchored = false
	local s3, _, ch3 = stranger(9)
	local ok2 = Camps.sleep(s2, tent)
	local ok3, why3 = Camps.sleep(s3, tent)
	check("two beds: a friend sleeps too, a third does not fit", ok2 and a2.Sleeping == true and not ok3 and string.find(why3 or "", "taken") ~= nil, why3)
	check("only the owner packs it up", not Camps.pack(s2, tent))
	Camps.wake(s2)
	check("waking gets you up outside the door", a2.Sleeping == false and not ch2.HumanoidRootPart.Anchored)
	ch2:Destroy()
	ch3:Destroy()
	-- dawn
	Workspace:SetAttribute("Hour", 6)
	Camps.stepSleep()
	check("dawn wakes you and the night runs at its own pace again", attrs.Sleeping == false and not hrp.Anchored and RS.state.scale == 1)
	-- pack
	hrp.Anchored = true
	at(spotCF)
	local okPack = Camps.pack(fake, tent)
	check("pack it up: the tent is gone and back in your arms", okPack and tent.Parent == nil and Camps.tents[tent] == nil and attrs.Carry == "Tent", attrs.Carry)
end
-- no room
local wall = Instance.new("Part")
wall.Name = "CampTestWall"
wall.Anchored = true
wall.Size = Vector3.new(4, 8, 4)
at(here * CFrame.new(-40, 0, 0))
wall.CFrame = hrp.CFrame * CFrame.new(0, 1, -8)
wall.Parent = Workspace
local okWall = CG.use(fake)
check("something in the way: no tent", not okWall and attrs.Carry == "Tent")
wall:Destroy()

-- cleanup
Workspace:SetAttribute("Hour", nil)
CS.ownedBy = ownedBy
CS.manual = false
for m in Camps.fires do
	m:Destroy()
end
for m in Camps.tents do
	m:Destroy()
end
char:Destroy()
floor:Destroy()
for _, r in results do
	print(r)
end
print(string.format("STEP12 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
