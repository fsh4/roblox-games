-- Plan step 7 cloud test, cargo (E3/E4): the item list and its looks, slot / weight / speed rules, where things lie
-- on the camels, loot in the sites, the start camp's first finds, the pack camel's water, and one traveler's
-- whole loop with a stand-in player (pick up, carry, auto-load, move, drop, drag, too far), the bag panel and the
-- camel look carrying cargo. Run: python3 tools/cloud.py run tests/step9_cargo.luau <version>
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
local function info(s)
	table.insert(results, "INFO " .. s)
end
local t0 = os.clock()

local Shared = ReplicatedStorage.Shared
local Items = require(Shared.Items)
local Cargo = require(Shared.Cargo)
local Camel = require(Shared.Creatures.Camel)
local Services = ServerScriptService.Server.Services
local JS = require(Services.JourneyService)
local CS = require(Services.CamelService)
local CG = require(Services.CargoService)

Workspace:SetAttribute("Mode", "Journey")
for _, name in { "WorldService", "JourneyService", "CamelService", "CargoService" } do
	local ok, err = pcall(require(Services[name]).start)
	check(name .. " starts", ok, err)
end
CS.manual = true -- no camel AI in the test: positions are set by hand

-- items --------------------------------------------------------------------------------------------------
check("E4 list: 50 things (36 + 3 weapons + ammo + 6 rare + map + 3 v49 items)", #Items.LIST == 50, #Items.LIST)
local badLook, maxParts, maxSize = {}, 0, 0
for _, it in Items.LIST do
	local ok, m = pcall(Items.build, it.id, { anchored = true })
	if not ok or not m.PrimaryPart or m.PrimaryPart.Name ~= "Main" then
		table.insert(badLook, it.id)
	else
		local n = #m:GetChildren()
		maxParts = math.max(maxParts, n)
		local lo, hi = Vector3.one * 1e9, -Vector3.one * 1e9
		for _, q in m:GetChildren() do
			local c = q.CFrame
			local h = Vector3.new(
				math.abs(c.RightVector.X) * q.Size.X + math.abs(c.UpVector.X) * q.Size.Y + math.abs(c.LookVector.X) * q.Size.Z,
				math.abs(c.RightVector.Y) * q.Size.X + math.abs(c.UpVector.Y) * q.Size.Y + math.abs(c.LookVector.Y) * q.Size.Z,
				math.abs(c.RightVector.Z) * q.Size.X + math.abs(c.UpVector.Z) * q.Size.Y + math.abs(c.LookVector.Z) * q.Size.Z
			) / 2
			lo = lo:Min(c.Position - h)
			hi = hi:Max(c.Position + h)
		end
		local size = hi - lo
		maxSize = math.max(maxSize, size.X, size.Y, size.Z)
		if lo.Y < -0.15 then
			table.insert(badLook, it.id .. " below ground")
		end
		m:Destroy()
	end
	if it.small and it.kg > 3 then
		table.insert(badLook, it.id .. " small but heavy")
	end
	if it.slots < 1 or it.slots > 2 then
		table.insert(badLook, it.id .. " slots")
	end
end
check("every item builds a look (Main part, bottom on the ground, small things light)", #badLook == 0, table.concat(badLook, ","))
check("item looks are cheap (<= 34 parts) and hand-sized (<= 3.2 studs)", maxParts <= 34 and maxSize <= 3.2, maxParts .. " parts, " .. string.format("%.2f", maxSize))
local shopOk = true
for sid, id in Items.FROM_SHOP do
	shopOk = shopOk and Items.BY_ID[id] ~= nil
end
check("all 8 lobby supplies become journey items", shopOk)
check("trade value shows a range", Items.valueText("Silk") == "40-90 silver" and Items.value("Silk") == 65)

-- rules --------------------------------------------------------------------------------------------------
local function fill(kind, list)
	local items = {}
	for _, id in list do
		local ok = Cargo.canAdd(kind, items, id)
		if not ok then
			return items, id
		end
		table.insert(items, id)
	end
	return items, nil
end
local twelve = {}
for k = 1, 19 do
	twelve[k] = "Rope"
end
local got, stop = fill("Camel", twelve)
check("one camel: 18 slots", stop == "Rope" and #got == 18, #got)
local r = fill("Camel", { "WaterBarrel", "WaterBarrel", "Salt", "Salt", "Salt", "Salt" })
check("the camel takes 140 kg (up to 120%)", #r == 6 and Cargo.kg(r) == 140, Cargo.kg(r))
local six = fill("Camel", { "WaterBarrel", "WaterBarrel", "WaterBarrel", "WaterBarrel", "WaterBarrel", "WaterBarrel" })
check("6 barrels: over the limit, 12% slower, a 7th is too heavy", #six == 6 and Cargo.speedFactor(Cargo.kg(six), 220) == 0.88 and select(2, Cargo.canAdd("Camel", six, "WaterBarrel")) == "heavy")
check("arms: one heavy thing only", Cargo.canAdd("Carry", {}, "WaterBarrel") and select(2, Cargo.canAdd("Carry", {}, "Rope")) == "light" and select(2, Cargo.canAdd("Carry", { "Salt" }, "Carpet")) == "room")
check("heavy hands slow you down", Cargo.carrySpeed({ "Rope" }) == nil and Cargo.carrySpeed({ "Salt" }) == 12 and Cargo.carrySpeed({ "WaterBarrel" }) == 9 and Cargo.dragging({ "WaterBarrel" }))
check("bag: 3 light things (a waterskin fits, salt does not)", Cargo.canAdd("Bag", {}, "Waterskin") and select(2, Cargo.canAdd("Bag", {}, "Salt")) == "heavy" and Cargo.canAdd("Bag", { "Rope", "Torch" }, "Needle") and select(2, Cargo.canAdd("Bag", { "Rope", "Torch", "Bandage" }, "Needle")) == "room")
check("every item is either light (bag) or heavy (arms)", (function()
	for _, it in Items.LIST do
		local w = Cargo.onYou(it.id)
		if not Cargo.canAdd(w, {}, it.id) then
			return false
		end
	end
	return true
end)())
check("use texts", Cargo.useText("Waterskin") == "Hold to drink  +40 water" and Cargo.useText("Rope") == nil)
check("no pack camel, no backpack", Cargo.HOLDERS.Pack == nil and Cargo.HOLDERS.Back == nil and Cargo.HOLDERS.Ride == nil)
check("E3 speed: <=75% full, <=100% -5%, more -12%", Cargo.speedFactor(45, 60) == 1 and Cargo.speedFactor(50, 60) == 0.95 and Cargo.speedFactor(66, 60) == 0.88)
check("speed text", Cargo.speedText(30, 60) == "Full speed" and Cargo.speedText(50, 60) == "5% slower")
check("encode / decode", table.concat(Cargo.decode(Cargo.encode({ "Rope", "Silk" })), ",") == "Rope,Silk" and #Cargo.decode("Rope,Nope,") == 1)

-- any load that fits by the rules also fits on the camel's back
local rng = Random.new(7)
local layoutBad = 0
for _ = 1, 3000 do
	local kind = "Camel"
	local items = {}
	for _ = 1, 10 do
		local id = Items.LIST[rng:NextInteger(1, #Items.LIST)].id
		if Cargo.canAdd(kind, items, id) then
			table.insert(items, id)
		end
	end
	local lay = Cargo.layout(kind, items)
	local used = {}
	for i, id in items do
		local s = lay[i]
		if not s then
			layoutBad += 1
			break
		end
		local size = Cargo.size(kind, id)
		if size == 2 and s % 2 == 0 then
			layoutBad += 1
		end
		for k = s, s + size - 1 do
			if used[k] then
				layoutBad += 1
			end
			used[k] = true
		end
	end
end
check("3000 random loads: every thing gets its own place on the back", layoutBad == 0, layoutBad)
local slotOk = true
for kind, list in Cargo.SLOTS do
	slotOk = slotOk and #list >= Cargo.HOLDERS[kind].slots and (kind ~= "Camel" or #list >= Cargo.MAX_CAMEL_SLOTS)
	for _, s in list do
		slotOk = slotOk and math.abs(s[1]) > 0.5 and s[2] > 4 and s[2] < 9.6 and s[3] > 0.5 and s[3] < 5
	end
end
check("slot places: one per slot (up to the biggest camel), on the back or flanks", slotOk)

-- the world: loot ----------------------------------------------------------------------
local loose = Workspace:FindFirstChild("Loose")
check("loose things folder", loose ~= nil)
local campLoose, promptsOk, n = 0, true, 0
local chests = 0
for _, m in loose:GetChildren() do
	if m.Name == "Chest" then
		chests += 1
		continue
	end
	n += 1
	local pr = m.PrimaryPart and m.PrimaryPart:FindFirstChild("Take")
	promptsOk = promptsOk and pr ~= nil and pr:IsA("ProximityPrompt") and m:GetAttribute("Item") ~= nil
	local site = m:GetAttribute("Site")
	local plc = site and JS.state.plan.places[site]
	if plc and plc.kind == "StartCamp" then
		campLoose += 1
	end
end
info("loose things at boot: " .. n .. ", chests " .. chests)
check("the start camp always has its 3 first finds", campLoose == #CG.CAMP and #CG.CAMP == 3, campLoose)
check("every loose thing has a Take prompt", n > 0 and promptsOk)

-- streaming a site out and in brings the same things back
local siteIdx, siteModel
for i, m in JS.state.sites do
	local pl = JS.state.plan.places[i]
	if CG.LOOT[pl.kind] and pl.kind ~= "Forage" then
		siteIdx, siteModel = i, m
		break
	end
end
local function siteItems(i)
	local out = {}
	for _, m in loose:GetChildren() do
		if m:GetAttribute("Site") == i then
			table.insert(out, if m.Name == "Chest" then "chest" .. tostring(m:GetAttribute("Key")) else tostring(m:GetAttribute("Anchor")) .. tostring(m:GetAttribute("Item")))
		end
	end
	table.sort(out)
	return table.concat(out, ",")
end
if siteIdx then
	local before = siteItems(siteIdx)
	CG.clearSite(siteIdx)
	local gone = siteItems(siteIdx) == ""
	CG.fillSite(siteIdx, siteModel, JS.state.plan.places[siteIdx])
	check("a site that streams back in has the same things", gone and siteItems(siteIdx) == before, before)
end

-- v49 variety: things found often this run come up less; an overdue tool is sure to turn up
do
	local saved = table.clone(CG.seen)
	table.clear(CG.seen)
	local base = CG.varied({ Pottery = 1, Waterskin = 1 })
	CG.seen.Pottery = 4
	CG.seen.Waterskin = 4
	local after = CG.varied({ Pottery = 1, Waterskin = 1 })
	check("v49: a trade good found 4 times is much rarer, water only a little", after.Pottery < base.Pottery * 0.45 and after.Waterskin > base.Waterskin * 0.6, string.format("%.2f %.2f", after.Pottery, after.Waterskin))
	table.clear(CG.seen)
	check("v49: no tool is overdue at the very start", CG.overdue(0.02) == nil)
	check("v49: the shovel is the first tool due down the road", CG.overdue(0.12) == "Shovel")
	CG.seen.Shovel = 1
	check("v49: once a shovel is found, the next tool is due", CG.overdue(0.12) == nil and CG.overdue(0.16) == "Rope")
	table.clear(CG.seen)
	for k, v in saved do
		CG.seen[k] = v
	end
	local shovelHomes = 0
	for _, kind in { "House", "Hamlet", "Tent", "Wreck", "Shed", "NomadCamp", "Ruin", "MillOasis" } do
		if (CG.LOOT[kind].Shovel or 0) > 0 then
			shovelHomes += 1
		end
	end
	check("v49: shovels lie in houses, hamlets, tents, wrecks, sheds and camps", shovelHomes == 8, shovelHomes)
	check("v49: water lies thick at the wells", CG.LOOT.WellOasis.Waterskin >= 6 and CG.EMPTY.WellOasis <= 0.1 and CG.LOOT.MillOasis.WaterBarrel >= 4)
	check("v49: binoculars and paintings are goods, the tap is a tool", Items.BY_ID.Binoculars.group == "Trade" and Items.BY_ID.Painting.group == "Trade" and Items.BY_ID.CactusTap.group == "Tool")
	check("v49: watchtowers hold binoculars, tombs paintings, sheds taps", (CG.LOOT.Watchtower.Binoculars or 0) > 1 and (CG.LOOT.Tomb.Painting or 0) > 0 and (CG.LOOT.Shed.CactusTap or 0) > 0)
	if siteIdx then
		local memo = CG.rolled[siteIdx]
		check("v49: a site's roll is kept for the run", memo ~= nil)
	end
end

check("the journey has no pack camel", CS.packCamel == nil)
local camels = Workspace:FindFirstChild("Camels")
local tethered = 0
for _, m in camels and camels:GetChildren() or {} do
	if m:GetAttribute("Tether") then
		tethered += 1
	end
end
check("no tethered camel in the world", tethered == 0, tethered)

-- one traveler's loop with a stand-in player ---------------------------------------------------------------
local start = JS.startCF(1)
local char = Instance.new("Model")
char.Name = "Tester"
local hrp = Instance.new("Part")
hrp.Name = "HumanoidRootPart"
hrp.Size = Vector3.new(2, 2, 1)
hrp.Anchored = true
hrp.Parent = char
for _, nm in { "UpperTorso", "RightHand", "LeftHand" } do
	local q = Instance.new("Part")
	q.Name = nm
	q.Size = Vector3.new(1, 1, 1)
	q.Anchored = true
	q.CanCollide = false
	q.Parent = char
end
Instance.new("Humanoid").Parent = char
char.PrimaryPart = hrp
char.Parent = Workspace
local attrs = {}
local fake = {
	Name = "Tester",
	DisplayName = "Tester",
	Character = char,
	Parent = Players,
	SetAttribute = function(_, k, v)
		attrs[k] = v
	end,
	GetAttribute = function(_, k)
		return attrs[k]
	end,
}
local function at(cf)
	char:PivotTo(cf)
end
local ride = CS.spawn("Ride", start * CFrame.new(40, 0, 0), nil).model
CG.registerCamel(ride, "Camel")
local ownedBy = CS.ownedBy
CS.ownedBy = function(pl)
	if pl == fake then
		return ride
	end
	return ownedBy(pl)
end

local thing = CG.spawnLoose("Carpet", (start * CFrame.new(40, 0, -30)).Position)
check("loose things use the small custom prompt", thing.PrimaryPart.Take.Style == Enum.ProximityPromptStyle.Custom and thing.PrimaryPart.Take:GetAttribute("Short") == "Take Carpet")
at(CFrame.new(thing.PrimaryPart.Position + Vector3.new(0, 3, 3)))
check("pick up a heavy thing: into your arms", CG.pickUp(fake, thing) and attrs.Carry == "Carpet" and attrs.Bag == "" and thing.Parent == nil, attrs.Carry)
check("it shows in your arms and slows you", char:FindFirstChild("Held_Carpet") ~= nil and attrs.DragSpeed == 12, attrs.DragSpeed)
check("pick up writes a log line", CG.log[#CG.log] == "Tester found Carpet", CG.log[#CG.log])
local farThing = CG.spawnLoose("Rope", (start * CFrame.new(40, 0, -80)).Position)
check("no picking up from afar", not CG.pickUp(fake, farThing) and farThing.Parent ~= nil)
local second = CG.spawnLoose("Salt", (start * CFrame.new(40, 0, -30)).Position)
check("full arms refuse a second heavy thing", not CG.pickUp(fake, second) and second.Parent ~= nil)
second:Destroy()
local skin = CG.spawnLoose("Waterskin", (start * CFrame.new(40, 0, -30)).Position)
check("a light thing still goes in the bag while carrying", CG.pickUp(fake, skin) and attrs.Bag == "Waterskin")
check("holding a bag thing is refused while your arms are full", not CG.equip(fake, 1))
-- walk to your camel: the heavy thing loads by itself, the bag stays
at(ride.Root.CFrame * CFrame.new(3, 0, 0))
CG.autoLoad(fake)
check("walking up to your camel loads what you carry", ride:GetAttribute("Cargo") == "Carpet" and attrs.Carry == "" and attrs.Bag == "Waterskin", ride:GetAttribute("Cargo"))
check("...with a log line", CG.log[#CG.log] == "Tester put Carpet on their camel", CG.log[#CG.log])
check("your arms are free again", char:FindFirstChild("Held_Carpet") == nil and attrs.DragSpeed == nil)
-- hold and use
check("1 holds the waterskin", CG.equip(fake, 1) and attrs.Held == 1 and char:FindFirstChild("Held_Waterskin") ~= nil)
check("again puts it away", CG.equip(fake, 1) and attrs.Held == 0 and char:FindFirstChild("Held_Waterskin") == nil)
CG.equip(fake, 1)
attrs.Thirst = 100
check("not thirsty: no drinking", not CG.use(fake) and attrs.Bag == "Waterskin")
attrs.Thirst = 30
check("hold to drink: +40 water, the waterskin is used up", CG.use(fake) and attrs.Thirst == 70 and attrs.Bag == "" and attrs.Held == 0, attrs.Thirst)
-- the camel window: tap to move
CG.addToCamel(ride, "Dates")
check("camel -> bag", CG.move(fake, "Camel", 2, "Bag") and ride:GetAttribute("Cargo") == "Carpet" and attrs.Bag == "Dates")
check("camel -> arms for a heavy thing", CG.move(fake, "Camel", 1, "Carry") and ride:GetAttribute("Cargo") == "" and attrs.Carry == "Carpet")
CG.autoLoad(fake)
check("things taken by hand never load by themselves", attrs.Carry == "Carpet")
check("arms -> bag refused for a heavy thing", not CG.move(fake, "Carry", 1, "Bag") and attrs.Carry == "Carpet")
check("arms -> camel", CG.move(fake, "Carry", 1, "Camel") and ride:GetAttribute("Cargo") == "Carpet" and attrs.Carry == "")
check("bag -> camel", CG.move(fake, "Bag", 1, "Camel") and ride:GetAttribute("Cargo") == "Carpet,Dates" and attrs.Bag == "")
CG.addToCamel(ride, "FeedSack")
check("camel -> bag again", CG.move(fake, "Camel", 3, "Bag") and attrs.Bag == "FeedSack")
local nLoose = #loose:GetChildren()
CG.equip(fake, 1)
check("drop what you hold", CG.drop(fake, "Bag", 1) and attrs.Bag == "" and attrs.Held == 0 and #loose:GetChildren() == nLoose + 1)
local dropped
for _, m in loose:GetChildren() do
	if m:GetAttribute("Item") == "FeedSack" and m:FindFirstChildOfClass("Highlight") then
		dropped = m
	end
end
check("a dropped thing glows", dropped ~= nil)
-- too far
at(ride.Root.CFrame * CFrame.new(0, 0, 60))
check("too far: no unloading", not CG.move(fake, "Camel", 1, "Carry") and ride:GetAttribute("Cargo") == "Carpet,Dates")
-- drag something heavy
local barrel = CG.spawnLoose("WaterBarrel", (ride.Root.CFrame * CFrame.new(0, 0, 50)).Position)
at(CFrame.new(barrel.PrimaryPart.Position + Vector3.new(0, 3, 3)))
check("a water barrel is dragged", CG.pickUp(fake, barrel) and attrs.DragSpeed == 9, attrs.DragSpeed)
attrs.Thirst = 10
check("a barrel is one long drink: water full, the barrel used up (v17)", CG.use(fake) and attrs.Thirst == 100 and attrs.Carry == "" and attrs.DragSpeed == nil, attrs.Thirst)
local barrel2 = CG.spawnLoose("WaterBarrel", (ride.Root.CFrame * CFrame.new(0, 0, 50)).Position)
at(CFrame.new(barrel2.PrimaryPart.Position + Vector3.new(0, 3, 3)))
CG.pickUp(fake, barrel2)
at(ride.Root.CFrame * CFrame.new(3, 0, 0))
CG.autoLoad(fake)
check("...and loads onto your camel", ride:GetAttribute("Cargo") == "Carpet,Dates,WaterBarrel" and attrs.DragSpeed == nil, ride:GetAttribute("Cargo"))
local spice = CG.spawnLoose("Spice", (ride.Root.CFrame * CFrame.new(0, 0, 40)).Position)
at(CFrame.new(spice.PrimaryPart.Position + Vector3.new(0, 3, 3)))
check("a small trade good goes in the bag first", CG.pickUp(fake, spice) and attrs.Bag == "Spice", attrs.Bag)
at(ride.Root.CFrame * CFrame.new(3, 0, 0))
CG.autoLoad(fake)
check("trade goods in the bag load onto your camel too", attrs.Bag == "" and ride:GetAttribute("Cargo") == "Carpet,Dates,WaterBarrel,Spice", ride:GetAttribute("Cargo"))
CG.move(fake, "Camel", 4, "Bag")
CG.drop(fake, "Bag", 1)
check("...and can be taken back out", ride:GetAttribute("Cargo") == "Carpet,Dates,WaterBarrel" and attrs.Bag == "", ride:GetAttribute("Cargo"))
-- weight slows the camel
for _ = 1, 4 do
	CG.addToCamel(ride, "Salt")
end
check("117 kg on the camel: still full speed", ride:GetAttribute("CargoKg") == 117 and ride:GetAttribute("LoadSpeed") == 1, ride:GetAttribute("CargoKg"))
local more = 0
while more < 20 and CG.addToCamel(ride, "Salt") do
	more += 1
end
check("a full camel refuses more (never over 120%)", more < 20 and ride:GetAttribute("CargoKg") <= 264, ride:GetAttribute("CargoKg"))
-- the bag
local smalls = {}
for k, id in { "Rope", "Torch", "Bandage", "Needle", "Dates" } do
	smalls[k] = CG.spawnLoose(id, (ride.Root.CFrame * CFrame.new(-30, 0, k * 2)).Position)
end
at(CFrame.new(smalls[1].PrimaryPart.Position + Vector3.new(0, 3, 0)))
for _, m in smalls do
	CG.pickUp(fake, m)
end
check("light things fill the 3 bag slots, the 4th stays on the ground", attrs.Bag == "Rope,Torch,Bandage" and smalls[4].Parent ~= nil, tostring(attrs.Bag))
check("the first find is held", attrs.Held == 1, attrs.Held)
check("3 holds the third", CG.equip(fake, 3) and attrs.Held == 3)
check("stow puts it away", CG.stow(fake) and attrs.Held == 0 and attrs.Bag == "Rope,Torch,Bandage")
smalls[4]:Destroy()
smalls[5]:Destroy()
-- a camel that leaves drops its load
local leaving = CS.spawn("Ride", start * CFrame.new(70, 0, 0), nil).model
CG.registerCamel(leaving, "Camel")
CG.addToCamel(leaving, "Silk")
local before = #loose:GetChildren()
CS.despawn(leaving)
check("a camel that leaves drops its load on the road", #loose:GetChildren() == before + 1)
CS.ownedBy = ownedBy

-- bag panel ---------------------------------------------------------------------------------------------------
local BagPanel = require(Shared.Ui.BagPanel)
local gui = Instance.new("ScreenGui")
local okB, refs = pcall(BagPanel.build, gui, false)
check("camel bags build", okB, refs)
if okB then
	local st = { camel = { items = { "Salt", "WaterBarrel" }, reach = true }, bag = { "Rope", "Dates" }, carry = { "Carpet" } }
	local okF, err = pcall(BagPanel.fill, refs, st)
	check("camel window fills", okF, err)
	local extra = 0
	for s, t in refs.camel do
		if s > 18 and t.button.Visible then
			extra += 1
		end
	end
	check("18 camel tiles shown for a plain camel (room for 28), scrolling grid, 3 bag tiles, arms", extra == 0 and #refs.camel == Cargo.MAX_CAMEL_SLOTS and refs.scroll:IsA("ScrollingFrame") and refs.scroll.CanvasSize.Y.Offset > refs.scroll.Size.Y.Offset and #refs.bag == 3 and refs.carry ~= nil)
	check("a 2-slot thing takes two tiles", refs.camel[1].button.Size.X.Offset > BagPanel.TILE + 5 and not refs.camel[2].button.Visible and refs.map[refs.camel[1].button].id == "WaterBarrel")
	check("weight line", refs.info.Text == "55 / 220 kg  ·  Full speed", refs.info.Text)
	check("slot count", refs.count.Text == "3 / 18 slots", refs.count.Text)
	check("tap: camel -> bag, heavy -> arms", BagPanel.target({ kind = "Camel", id = "Spice" }, st) == "Bag" and BagPanel.target({ kind = "Camel", id = "Salt" }, st) == "Carry")
	check("tap: yours -> camel", BagPanel.target({ kind = "Bag", id = "Dates" }, st) == "Camel" and BagPanel.target({ kind = "Carry", id = "Carpet" }, st) == "Camel")
	BagPanel.fill(refs, { camel = { items = {}, reach = false }, bag = {}, carry = {} })
	check("far from the camel says so", refs.far.Visible)
end
local Hotbar = require(Shared.Ui.Hotbar)
local okH, h = pcall(Hotbar.build, gui, false, 16)
check("hotbar builds", okH, h)
if okH then
	Hotbar.fill(h, { bag = { "Waterskin", "Dates" }, carry = {}, held = 1, near = true })
	check("hotbar: holding a waterskin raises its slot and names it", h.action.Visible and h.use == nil and string.find(h.name.Text, "Waterskin") ~= nil and h.slot[1].button.Position.Y.Offset < 0)
	Hotbar.fill(h, { bag = { "Rope" }, carry = { "Salt" }, held = 0, near = false })
	check("hotbar: carrying shows CARRYING and DROP", h.action.Visible and string.find(h.name.Text, "CARRYING") ~= nil and h.drop.Visible)
	Hotbar.fill(h, { bag = {}, carry = {}, held = 0, near = false })
	check("hotbar: nothing held, no action row", not h.action.Visible and #h.slot == 3)
end
gui:Destroy()

-- the camel look carries cargo ------------------------------------------------------------------------------
local look = Camel.visual("Ride")
look.Model.Parent = Workspace
local parts = {}
for k = 1, 3 do
	local q = Instance.new("Part")
	q.Size = Vector3.one
	q.Parent = look.Model
	look:Attach("body", q, CFrame.new(2, 6.8, k - 2))
	parts[k] = q
end
local Animator = require(Shared.Creatures.RigAnimator)
local anim = Animator.new(Camel.CLIPS)
anim:Play("Walk", true, 0)
local cf0 = CFrame.new(0, 50, 0)
local okU = pcall(function()
	look:Update(cf0, anim:Step(0.1))
end)
check("cargo parts move with the body", okU and (parts[2].Position - (cf0 * CFrame.new(0, -3.2, 0) * CFrame.new(2, 6.8, 0)).Position).Magnitude < 1.5, okU and (parts[2].Position - (cf0 * CFrame.new(0, -3.2, 0) * CFrame.new(2, 6.8, 0)).Position).Magnitude)
look:Detach(parts[2])
local okU2 = pcall(function()
	look:Update(cf0, anim:Step(0.1))
end)
check("detaching a cargo part keeps the look working", okU2 and #look.Parts == #look.Offsets and #look.Parts == #look.BoneOf)
look:Destroy()

do
	local chest = CG.spawnChest(CFrame.new(400, 0, 400), { "Lapis", "Spice" }, { site = 9999, key = "c1" })
	local prompt = chest:FindFirstChild("Open", true)
	check("a chest glows and has a tiny Open prompt", prompt ~= nil and prompt.Style == Enum.ProximityPromptStyle.Custom and chest:FindFirstChild("Glow") ~= nil and chest.Glow.Transparency < 1)
	local rel0 = chest.Lid.LidTop.Position - chest.Main.Position
	CG.openChest(nil, chest, { "Lapis", "Spice" }, function(a)
		for _, d in chest.Lid:GetChildren() do
			d:SetAttribute("A", a)
		end
	end, function()
		chest.Glow.Transparency = 1
		chest:SetAttribute("Opened", true)
	end)
	local out = 0
	for _, d in Workspace:GetDescendants() do
		if d:GetAttribute("FromChest") == 9999 then
			out += 1
			d:Destroy()
		end
	end
	check("opening a chest pops its things out and dims it", out == 2 and chest:GetAttribute("Opened") == true and chest.Glow.Transparency == 1, out)
	local again = CG.spawnChest(CFrame.new(410, 0, 400), { "Lapis" }, { site = 9999, key = "c1", opened = true })
	check("an opened chest comes back open, with no prompt", again:GetAttribute("Opened") == true and again:FindFirstChild("Open", true) == nil and ((again.Lid.LidTop.Position - again.Main.Position) - rel0).Magnitude > 0.3)
	chest:Destroy()
	again:Destroy()
end

-- v49 the cactus tap: a cactus by you gives water once
do
	local sites = Workspace:FindFirstChild("Journey") and Workspace.Journey:FindFirstChild("Sites")
	if sites then
		local cactus = Instance.new("Model")
		cactus.Name = "999_Cactus"
		local trunk = Instance.new("Part")
		trunk.Anchored = true
		trunk.Size = Vector3.new(2, 8, 2)
		trunk.CFrame = hrp.CFrame * CFrame.new(4, 0, 0)
		trunk.Parent = cactus
		cactus.PrimaryPart = trunk
		cactus.Parent = sites
		attrs.Thirst = 30
		local ok = CG.tapCactus(fake, hrp)
		check("v49: tapping a cactus gives water and marks it", ok == true and (attrs.Thirst or 0) >= 30 + Cargo.TAP.thirst and cactus:GetAttribute("Tapped") == true, attrs.Thirst)
		check("v49: a tapped cactus gives no more", CG.tapCactus(fake, hrp) == false)
		cactus:Destroy()
		check("v49: no cactus near, no water", CG.tapCactus(fake, hrp) == false)
	end
	check("v49: the tap and the binoculars are tapped in hand", Cargo.PLAY.CactusTap ~= nil and Cargo.PLAY.Binoculars ~= nil and Cargo.PLAY.Binoculars.client == true)
	local looks = 0
	for _, id in { "Binoculars", "Painting", "CactusTap" } do
		local m = Items.build(id)
		if m.PrimaryPart and #m:GetChildren() > 8 then
			looks += 1
		end
		m:Destroy()
	end
	check("v49: the three new things have their own looks", looks == 3, looks)
end

info(string.format("took %.1f s", os.clock() - t0))
CS.manual = false
-- v51 food -------------------------------------------------------------------------------------------------------------
check("v51: houses hold food more often", CG.LOOT.House.DriedMeat >= 5 and CG.LOOT.House.Dates >= 4 and CG.EMPTY.House <= 0.2)
check("v51: a memo with food is seen as fed", CG.hasFood({ "Kilim", "Dates" }) and not CG.hasFood({ "Kilim", false }))
check("v51: homes always hold something to eat", CG.FOOD_KINDS.House and CG.FOOD_KINDS.Tent and CG.FOOD_KINDS.Hamlet and CG.FOOD.DriedMeat ~= nil)

for _, r in results do
	print(r)
end
print(string.format("STEP9 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
