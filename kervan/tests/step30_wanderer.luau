-- v39 cloud test: the rare things (lamp, hourglass, golden waterskin, goggles, whip, darbuka), tap-to-play, the
-- wandering merchant (one road in five, his cart and camels, stopping for travellers, trading only goods above the
-- city price) and the new achievements with their badges.
-- Run: python3 tools/cloud.py run tests/step30_wanderer.luau <version>
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local Shared = ReplicatedStorage.Shared
local Items = require(Shared.Items)
local Cargo = require(Shared.Cargo)
local Trade = require(Shared.Trade)
local Wanderer = require(Shared.Wanderer)
local Cart = require(Shared.WandererCart)
local Progress = require(Shared.Progress)
local HoldPose = require(Shared.Creatures.HoldPose)
local Services = ServerScriptService.Server.Services

-- the rare things ------------------------------------------------------------------------------------------------
local RARE = { "OilLamp", "Hourglass", "GoldSkin", "Goggles", "Whip", "Darbuka" }
local built = 0
for _, id in RARE do
	local it = Items.BY_ID[id]
	local m = it and Items.build(id)
	if it and it.group == "Rare" and m and m.PrimaryPart and #m:GetChildren() >= 8 then
		built += 1
	end
	if m then
		m:Destroy()
	end
end
check("six rare things, each a detailed model", built == 6, built)
local lamp = Items.build("OilLamp")
check("the oil lamp gives light", lamp:FindFirstChild("FlameLight", true) ~= nil and lamp:FindFirstChild("FlameLight", true):IsA("PointLight"))
lamp:Destroy()
local hand = Items.build("Whip", { hand = true })
check("the whip in hand is its handle, with a tip for the lash", hand:FindFirstChild("Tip") ~= nil and hand:FindFirstChild("Coil1_0") == nil)
hand:Destroy()
check("the darbuka and whip are played by tapping", Cargo.PLAY.Darbuka ~= nil and Cargo.PLAY.Whip ~= nil and Cargo.PLAY.Darbuka.gap < Cargo.PLAY.Whip.gap)
check("the golden waterskin fills again (kept, with a cooldown)", Cargo.USE.GoldSkin and Cargo.USE.GoldSkin.keep == true and (Cargo.USE.GoldSkin.cooldown or 0) > 0)
check("a held lamp keeps jackals off like a torch", Cargo.LIGHTS.OilLamp == true and Cargo.LIGHTS.Torch == true)
check("the drum has its pose and the strokes move the arms", HoldPose.pick(nil, nil, 1, false, "Drum") == "Drum" and HoldPose.strike("doum", "RightShoulder", 0.06) ~= nil and HoldPose.strike("doum", "RightShoulder", 0.5) == nil)
check("a whip crack winds up and throws the arm", HoldPose.strike("crack", "RightShoulder", 0.16) ~= nil and HoldPose.strike("crack", "RightElbow", 0.3) ~= nil)

-- the darbuka is a lucky find: in chests now and then
local CG = require(Services.CargoService)
local Sounds = require(Shared.Sounds)
local Admin = require(Shared.Admin)
check("v43 a whipped friend yelps: own recordings and a rest between takes", type(Sounds.SFX.yelp) == "table" and #Sounds.SFX.yelp == 3 and Cargo.YELP.rest >= Cargo.YELP.time - 0.2 and Cargo.YELP.delay < 0.5)
check("the admin can try the yelp", Admin.check("yelp", nil) == "yelp")
do
	local p = Instance.new("Part")
	p.Anchored = true
	p.CFrame = CFrame.new(0, 500, 0)
	p.Parent = Workspace
	check("a crack with nobody in reach makes nobody yelp", CG.yelps({}, p) == 0)
	p:Destroy()
end
local total = 0
for _, w in CG.CHEST do
	total += w
end
local share = (CG.CHEST.Darbuka or 0) / total
check("a darbuka in about one chest in twenty", share > 0.02 and share < 0.08, string.format("%.3f", share))

-- the wandering merchant's rules ---------------------------------------------------------------------------------
local rng, hits = Random.new(5), 0
for _ = 1, 2000 do
	if Wanderer.roll(rng:NextNumber(), rng:NextNumber()) then
		hits += 1
	end
end
check("he is on about one road in five", hits > 330 and hits < 470, hits)
local km = Wanderer.roll(0.01, 1)
check("he is met in the middle of the road", km ~= nil and km <= 60 and Wanderer.roll(0.01, 0) >= 10)
check("he pays more than the city for goods", Trade.sellPrice("Silk", "Wanderer", 0) > CG.price("Silk"), Trade.sellPrice("Silk", "Wanderer", 0))
check("he takes only goods", not Trade.takes("FeedSack", "Wanderer") and Trade.sellPrice("Waterskin", "Wanderer", 0) == 0 and Trade.takes("GoldCup", "Wanderer"))
local dear, cheapest = true, math.huge
for _, b in Trade.stock("Wanderer") do
	cheapest = math.min(cheapest, b.price)
	if b.price <= (Items.BY_ID[b.id].value :: number) then
		dear = false
	end
end
check("he sells the five rare things, all dear", #Trade.stock("Wanderer") == 5 and dear and cheapest >= 100, cheapest)
check("he sells no feed or water", Trade.buyPrice("FeedSack", "Wanderer") == nil and Trade.buyPrice("Whip", "Wanderer") == 200)

local Admin = require(Shared.Admin)
check("admins can call and send away the merchant", Admin.check("wanderer", nil) == "wanderer" and Admin.check("clearWanderer", nil) == "clearWanderer" and Admin.check("item", "Darbuka") == "item")

-- achievements and badges ------------------------------------------------------------------------------------------
local PS = require(Services.ProgressService)
local missing = {}
for _, a in Progress.ACHIEVEMENTS do
	if not PS.BADGES[a.id] then
		table.insert(missing, a.id)
	end
end
check("every achievement has its badge", #missing == 0, table.concat(missing, ","))
local run = Progress.newTally()
run.beats, run.wanderer, run.jackals, run.kingChest, run.snowman = 50, 1, 10, true, true
local got = Progress.newAchievements({}, run, {})
local want = { Drummer = true, LuckyMeeting = true, TombRaider = true, Mirage = true, JackalHunter = true }
local n = 0
for _, id in got do
	if want[id] then
		n += 1
	end
end
check("the five new achievements unlock", n == 5, n)
check("a fresh run earns none of them", #Progress.newAchievements({}, Progress.newTally(), {}) == 0)

-- in the world -----------------------------------------------------------------------------------------------------
Workspace:SetAttribute("Mode", "Journey")
for _, name in { "WorldService", "DataService", "JourneyService", "ShopService", "CamelService", "CargoService", "TradeService", "RoadService", "WandererService", "MoundService" } do
	local ok, err = pcall(require(Services[name]).start)
	check(name .. " starts", ok, err)
end
local JS = require(Services.JourneyService)
local CS = require(Services.CamelService)
local TS = require(Services.TradeService)
local WS = require(Services.WandererService)

local char = Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
char.Name = "Wander Tester"
local hrp = char.HumanoidRootPart
hrp.Anchored = true
char:PivotTo(JS.startCF(1) * CFrame.new(-80, 4, 0))
char.Parent = Workspace

local attrs = { Silver = 1000, Thirst = 50 }
local fake = {
	Name = "WanderTester",
	DisplayName = "WanderTester",
	UserId = 3,
	Character = char,
	Parent = Players,
	SetAttribute = function(_, k, v)
		attrs[k] = v
	end,
	GetAttribute = function(_, k)
		return attrs[k]
	end,
}

local function empty()
	while #Cargo.decode(attrs.Bag) > 0 do
		CG.takeAt(fake, "Bag", 1)
	end
end

-- tap to play: the whip cracks once per gap, the darbuka beats
CG.add(fake, "Bag", "Whip")
CG.equip(fake, 1)
check("the whip in hand is shown", char:FindFirstChild("Held_Whip") ~= nil)
check("a crack plays", CG.play(fake, "crack") == true)
check("a second crack at once is refused", CG.play(fake, "crack") == false)
empty()
CG.add(fake, "Bag", "Darbuka")
local slot = table.find(Cargo.decode(attrs.Bag), "Darbuka")
CG.equip(fake, slot)
check("the darbuka is held under the arm (on the torso)", char:FindFirstChild("Held_Darbuka") ~= nil)
do
	local drum = char:FindFirstChild("Held_Darbuka") :: Model
	local piv = drum and drum:FindFirstChild("Pivot") :: BasePart?
	local head, foot = drum and drum:FindFirstChild("Head") :: BasePart?, drum and drum:FindFirstChild("Foot") :: BasePart?
	local up = if piv and head and foot then piv.CFrame:VectorToObjectSpace(head.Position - foot.Position) else Vector3.zero
	check("the held darbuka is anchored, unwelded and lies along its Pivot's up", piv ~= nil and piv.Anchored and drum:FindFirstChildWhichIsA("WeldConstraint", true) == nil and up.Y > 1 and math.abs(up.X) < 0.01 and math.abs(up.Z) < 0.01, up)
end
task.wait(0.2)
check("a beat plays", CG.play(fake, "doum") == true)
empty()
CG.add(fake, "Bag", "OilLamp")
CG.equip(fake, table.find(Cargo.decode(attrs.Bag), "OilLamp"))
do
	local lamp = char:FindFirstChild("Held_OilLamp") :: Model
	local piv = lamp and lamp:FindFirstChild("Pivot") :: BasePart?
	local cap, foot = lamp and lamp:FindFirstChild("Cap") :: BasePart?, lamp and lamp:FindFirstChild("FootRim") :: BasePart?
	local up = if piv and cap and foot then piv.CFrame:VectorToObjectSpace(cap.Position - foot.Position) else Vector3.zero
	check("the lamp in hand stands upright on its Pivot, scaled down and in one piece", up.Y > 0.9 and up.Y < 1.0 and math.abs(up.X) < 0.01 and math.abs(up.Z) < 0.01, up)
	check("the lamp's grip is at its ring", lamp and math.abs((lamp:GetAttribute("GripY") :: number) - 1.38) < 0.15, lamp and lamp:GetAttribute("GripY"))
end
-- the golden waterskin
empty()
CG.add(fake, "Bag", "GoldSkin")
CG.equip(fake, table.find(Cargo.decode(attrs.Bag), "GoldSkin"))
local used = CG.use(fake)
check("the golden waterskin fills you up and stays", used and attrs.Thirst == 100 and string.find(attrs.Bag or "", "GoldSkin") ~= nil, attrs.Thirst)
attrs.Thirst = 40
check("it must fill again before the next drink", not CG.use(fake) and attrs.Thirst == 40)
-- goggles anywhere on you
empty()
CG.add(fake, "Bag", "Goggles")
check("goggles in the bag protect your eyes", attrs.Goggled == true)

-- v45 supplies: sand mounds dug with a shovel, a padlock and a bell fixed on the camel ------------------------------
local Mound = require(Shared.Mound)
local MS = require(Services.MoundService)
local planRng = Random.new(4)
local planned = Mound.plan(600, function()
	return planRng:NextNumber()
end)
check("v45 a mound about every five km of road", #planned >= 10 and #planned <= 12 and math.abs(planned[1].lat) >= Mound.LAT[1], #planned)
check("v45 the loot table runs from spice to an old sword", Mound.find(0) == "Spice" and Mound.find(0.9999) == "OldSword" and Items.BY_ID[Mound.find(0.5)] ~= nil)
check("v45 the shovel digs by tapping", Cargo.PLAY.Shovel ~= nil and Cargo.PLAY.Shovel.word == "DIG" and HoldPose.strike("dig", "Waist", 0.3) ~= nil)
local tw = os.clock()
while #MS.mounds == 0 and os.clock() - tw < 5 do
	task.wait(0.2)
end
check("v45 the road has its sand mounds", #MS.mounds >= 10 and MS.mounds[1].PrimaryPart ~= nil and MS.mounds[1]:FindFirstChild("Rag") ~= nil, #MS.mounds)
local MapPanel = require(Shared.Ui.MapPanel)
local mapped0 = MapPanel.parse(Workspace:GetAttribute("MoundMap"))
check("v46 the map knows every undug mound", #mapped0 == #MS.mounds and math.abs(mapped0[1][2]) >= Mound.LAT[1] - 1, #mapped0)
local Journey = require(Shared.Journey)
check("v46 the map is an item you find, held and tapped to open", Items.BY_ID.Map ~= nil and Items.BY_ID.Map.group == "Tool" and Cargo.PLAY.Map and Cargo.PLAY.Map.client == true and (CG.LOOT.Watchtower.Map or 0) > 0 and (CG.LOOT.House.Map or 0) > 0)
local msp = Journey.spine(4242)
local mplan = Journey.plan(msp, 4242)
local well = mplan.landmarks[1]
local wk = MapPanel.tileOf(msp, well.s)
local sheet = MapPanel.layout(msp, mplan, wk)
local wc, wr = sheet.cell(well.place.x, well.place.z)
check("v46 a sheet shows one square, the oasis in the middle of its own", wk == MapPanel.tileOf(msp, well.s + 200) and wk ~= MapPanel.tileOf(msp, well.s + MapPanel.SPAN) and math.abs(wr - MapPanel.N / 2) < 2 and (sheet.grid[math.floor(wr) * MapPanel.N + math.floor(wc)] == MapPanel.COLOR.waterLight or sheet.grid[math.floor(wr) * MapPanel.N + math.floor(wc)] == MapPanel.COLOR.water), wk)
local rc, rr = sheet.cellAt(well.s, 0)
local fc, fr = sheet.cellAt(well.s + MapPanel.SPAN, 0)
check("v46 the way ahead is up, and the next km are on the next sheet", sheet.inside(rc, rr) and not sheet.inside(fc, fr) and fr < 0)
empty()
local function digOne()
	local m = MS.build(hrp.Position + hrp.CFrame.LookVector * 5 - Vector3.new(0, 3, 0), 0)
	m.Parent = Workspace
	table.insert(MS.mounds, m)
	for _ = 1, Mound.STROKES do
		task.wait(Cargo.PLAY.Shovel.gap + 0.05)
		CG.play(fake, "dig")
	end
	return m
end
while #Cargo.decode(attrs.Carry) > 0 do
	CG.takeAt(fake, "Carry", 1)
end
local function takeShovel()
	CG.add(fake, "Bag", "Shovel")
	CG.equip(fake, table.find(Cargo.decode(attrs.Bag), "Shovel"))
end
takeShovel()
check("v45 a shovel in hand", CG.heldId(fake) == "Shovel", attrs.Bag)
CG.add(fake, "Bag", "Map")
CG.equip(fake, table.find(Cargo.decode(attrs.Bag), "Map"))
task.wait(0.4)
check("v46 tapping the map only opens it on your screen", CG.heldId(fake) == "Map" and CG.play(fake, "crack") == false, CG.heldId(fake))
CG.equip(fake, 0)
CG.takeAt(fake, "Bag", table.find(Cargo.decode(attrs.Bag), "Map"))
CG.equip(fake, table.find(Cargo.decode(attrs.Bag), "Shovel"))
local m1 = MS.build(hrp.Position + hrp.CFrame.LookVector * 5 - Vector3.new(0, 3, 0), 0)
m1.Parent = Workspace
table.insert(MS.mounds, m1)
task.wait(Cargo.PLAY.Shovel.gap + 0.05)
CG.play(fake, "dig")
check("v45 one stroke takes a layer off", m1:GetAttribute("Strokes") == Mound.STROKES - 1 and m1:FindFirstChild("Layer3") == nil)
for _ = 2, Mound.STROKES do
	task.wait(Cargo.PLAY.Shovel.gap + 0.05)
	CG.play(fake, "dig")
end
local found = 0
for _, d in Workspace:GetDescendants() do
	if d:IsA("Model") and string.sub(d.Name, 1, 6) == "Loose_" and d.PrimaryPart and (d.PrimaryPart.Position - hrp.Position).Magnitude < 12 then
		found += 1
	end
end
check("v45 the last stroke opens it and something lies in the sand", m1:GetAttribute("Opened") == true and found >= 1, found)
check("v46 a dug mound leaves no stake, rag or stones", #m1:GetChildren() == 0 and m1.PrimaryPart == nil, #m1:GetChildren())
local roadMound = MS.mounds[1]
local mapBefore = #MapPanel.parse(Workspace:GetAttribute("MoundMap"))
roadMound:SetAttribute("Opened", true)
MS.publish()
check("v46 a dug mound comes off the map", #MapPanel.parse(Workspace:GetAttribute("MoundMap")) == mapBefore - 1, mapBefore)
roadMound:SetAttribute("Opened", nil)
MS.publish()
for _ = 2, Mound.WEAR do
	digOne()
end
check("v45 the shovel breaks after a few mounds", string.find(attrs.Bag or "", "Shovel") == nil, attrs.Bag)

local camel = CS.spawn("Ride", CFrame.new(hrp.Position + Vector3.new(6, 0, 0)), fake).model
CG.registerCamel(camel, "Camel")
local ownedBy0 = CS.ownedBy
CS.ownedBy = function(pl)
	if pl == fake then
		return camel
	end
	return ownedBy0(pl)
end
local thief = CG.addToCamel(camel, "Silk")
CG.add(fake, "Bag", "Padlock")
local okLock = CG.feedCamel(fake, "Bag", table.find(Cargo.decode(attrs.Bag), "Padlock"))
local lockInfo = string.format("%s owned=%s bag=%s lock=%s", tostring(okLock), tostring(CS.ownedBy(fake) == camel), tostring(attrs.Bag), tostring(camel:GetAttribute("Locked")))
check("v45 a padlock goes on the camel, not in its bags", okLock and camel:GetAttribute("Locked") == true and string.find(attrs.Bag or "", "Padlock") == nil, lockInfo)
check("v45 a raider cannot rob a padlocked camel", thief and CG.stealFromCamel(camel) == nil and camel:GetAttribute("LockHits") == Cargo.CAMEL_FOOD.Padlock.amount - 1)
CG.stealFromCamel(camel)
CG.stealFromCamel(camel)
check("v45 the lock gives after a few tries", camel:GetAttribute("Locked") == false and CG.stealFromCamel(camel) == "Silk")
local call0 = camel:GetAttribute("CallMul") or 1
CG.add(fake, "Bag", "Bell")
local okBell = CG.feedCamel(fake, "Bag", table.find(Cargo.decode(attrs.Bag), "Bell"))
check("v45 a bell on the camel: it hears you from farther", okBell and camel:GetAttribute("Belled") == true and (camel:GetAttribute("CallMul") or 1) > call0 * 1.4)
CG.add(fake, "Bag", "Bell")
check("v45 one bell is enough", not CG.feedCamel(fake, "Bag", table.find(Cargo.decode(attrs.Bag), "Bell")))
empty()
CS.ownedBy = ownedBy0
camel:Destroy()
check("the admin can make a sand mound", Admin.check("mound", nil) == "mound")

-- the merchant on the road
local s0 = 900
local rig = WS.spawn(s0)
check("the wanderer appears with his cart, two camels and himself", rig ~= nil and rig.npc ~= nil and #rig.camels == 2 and rig.cart:FindFirstChild("WheelL") ~= nil)
if rig then
	check("his trade waits until he stops", rig.prompt and not rig.prompt.Enabled and TS.traders[rig.npc] == "Wanderer")
	check("he sits on the bench", rig.tracks.sit ~= nil and rig.tracks.sit.IsPlaying)
	local start = rig.last.Position
	-- cloud tasks do not step physics: move the camels by the velocity their AI commands
	local t1 = os.clock()
	while os.clock() - t1 < 4 do
		local dt = RunService.Heartbeat:Wait()
		for _, st in rig.camels do
			local root = st.model.Root
			local pv = root.Move.PlaneVelocity
			root.CFrame = CFrame.new(root.Position + Vector3.new(pv.X, 0, pv.Y) * dt) * root.Face.CFrame.Rotation
		end
	end
	local moved = (rig.last.Position - start).Magnitude
	check("he drives down the road toward the camp", moved > 6 and rig.s < s0, string.format("%.1f studs", moved))
	check("the wheels turn", rig.rolled / Cart.WHEEL_R > 2, string.format("%.2f rad", rig.rolled / Cart.WHEEL_R))
	hrp.CFrame = CFrame.new(rig.last.Position + rig.last.LookVector * 20 + Vector3.new(0, 3, 0))
	WS.extra = function()
		return { hrp }
	end
	local t0 = os.clock()
	while rig.mode ~= "open" and os.clock() - t0 < 8 do
		task.wait(0.2)
	end
	check("a traveller comes close: he stops and climbs down", rig.mode == "open" and rig.prompt.Enabled, rig.mode)
	local npcRoot = rig.npc.HumanoidRootPart
	local seat = rig.last * rig.seat
	check("he stands on the ground beside the cart", (npcRoot.Position - seat.Position).Magnitude > 3, string.format("%.1f", (npcRoot.Position - seat.Position).Magnitude))
	hrp.CFrame = CFrame.new(npcRoot.Position + Vector3.new(4, 0, 0))
	local st = TS.state(fake, "Wanderer", rig.npc)
	local onlyGoods = true
	for _, e in st.sell do
		if not Trade.isGoods(e.id) then
			onlyGoods = false
		end
	end
	check("the panel shows his name, his line and only goods", st.title == Trade.PLACES.Wanderer.title and st.line ~= nil and onlyGoods and #st.buy == 5)
	empty()
	CG.add(fake, "Bag", "Spice")
	local silver0 = attrs.Silver
	local ok, id, price = TS.sell(fake, rig.npc, "Bag", table.find(Cargo.decode(attrs.Bag), "Spice"))
	check("he buys spice above the city price", ok and id == "Spice" and price > CG.price("Spice") and attrs.Silver == silver0 + price, price)
	local bok = TS.buy(fake, rig.npc, "Hourglass")
	check("he sells an hourglass for silver", bok and string.find(attrs.Bag or "", "Hourglass") ~= nil)
	hrp.CFrame = CFrame.new(npcRoot.Position + Vector3.new(400, 0, 0))
	rig.quiet = Wanderer.WAIT + 1
	t0 = os.clock()
	while rig.mode ~= "travel" and os.clock() - t0 < 6 do
		task.wait(0.2)
	end
	check("everyone gone: he climbs back up and drives on", rig.mode == "travel" and not rig.prompt.Enabled, rig.mode)
	WS.despawn()
	check("he can leave the road", WS.state.rig == nil and not rig.folder.Parent)
end

print(table.concat(results, "\n"))
print(#results .. " checks, " .. failed .. " failed")
