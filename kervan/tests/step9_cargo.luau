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
check("E4 list: 36 things", #Items.LIST == 36, #Items.LIST)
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
check("item looks are cheap (<= 6 parts) and hand-sized (<= 3.2 studs)", maxParts <= 6 and maxSize <= 3.2, maxParts .. " parts, " .. string.format("%.2f", maxSize))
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
local _, stop = fill("Camel", { "Waterskin", "Waterskin", "Waterskin", "Waterskin", "Waterskin", "Waterskin", "Waterskin", "Waterskin", "Waterskin" })
check("one camel: 8 slots", stop == "Waterskin")
local r = fill("Camel", { "WaterBarrel", "WaterBarrel", "Salt", "Salt", "Salt", "Salt" })
check("the camel takes 140 kg (up to 120%)", #r == 6 and Cargo.kg(r) == 140, Cargo.kg(r))
local four = fill("Camel", { "WaterBarrel", "WaterBarrel", "WaterBarrel", "WaterBarrel" })
check("4 barrels: over the limit, 30% slower, full", #four == 4 and Cargo.speedFactor(Cargo.kg(four), 150) == 0.7 and select(2, Cargo.canAdd("Camel", four, "Rope")) == "room")
check("hands: one thing of any size", Cargo.canAdd("Hand", {}, "WaterBarrel") and Cargo.canAdd("Hand", {}, "Rope") and select(2, Cargo.canAdd("Hand", { "Rope" }, "Torch")) == "room")
check("heavy hands slow you down", Cargo.carrySpeed({ "Rope" }) == nil and Cargo.carrySpeed({ "Salt" }) == 12 and Cargo.carrySpeed({ "WaterBarrel" }) == 9 and Cargo.dragging({ "WaterBarrel" }))
check("pockets: small only, 4", select(2, Cargo.canAdd("Pocket", {}, "Waterskin")) == "small" and Cargo.canAdd("Pocket", { "Rope", "Torch", "Bandage" }, "Needle") and select(2, Cargo.canAdd("Pocket", { "Rope", "Torch", "Bandage", "Dates" }, "Needle")) == "room")
check("no pack camel, no backpack", Cargo.HOLDERS.Pack == nil and Cargo.HOLDERS.Back == nil and Cargo.HOLDERS.Ride == nil)
check("E3 speed: <=50% full, <=100% -10%, more -30%", Cargo.speedFactor(30, 60) == 1 and Cargo.speedFactor(45, 60) == 0.9 and Cargo.speedFactor(66, 60) == 0.7)
check("speed text", Cargo.speedText(30, 60) == "Full speed" and Cargo.speedText(45, 60) == "10% slower")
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
	slotOk = slotOk and #list == Cargo.HOLDERS[kind].slots
	for _, s in list do
		slotOk = slotOk and math.abs(s[1]) > 0.5 and s[2] > 4 and s[2] < 8 and s[3] > 0.5
	end
end
check("slot places: one per slot, on the back or flanks", slotOk)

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
check("the start camp always has its 6 first finds", campLoose == #CG.CAMP, campLoose)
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

local thing = CG.spawnLoose("Waterskin", (start * CFrame.new(40, 0, -30)).Position)
check("loose things use the small custom prompt", thing.PrimaryPart.Take.Style == Enum.ProximityPromptStyle.Custom and thing.PrimaryPart.Take:GetAttribute("Short") == "Take Waterskin")
at(CFrame.new(thing.PrimaryPart.Position + Vector3.new(0, 3, 3)))
check("pick up a big thing: into the hand", CG.pickUp(fake, thing) and attrs.Hand == "Waterskin" and thing.Parent == nil, attrs.Hand)
check("it shows in the hands", char:FindFirstChild("Held_Waterskin") ~= nil)
check("pick up writes a log line", CG.log[#CG.log] == "Tester found Waterskin", CG.log[#CG.log])
local farThing = CG.spawnLoose("Rope", (start * CFrame.new(40, 0, -80)).Position)
check("no picking up from afar", not CG.pickUp(fake, farThing) and farThing.Parent ~= nil)
local second = CG.spawnLoose("Carpet", (start * CFrame.new(40, 0, -30)).Position)
check("full hands refuse a second big thing", not CG.pickUp(fake, second) and second.Parent ~= nil)
second:Destroy()
-- walk to your camel: it loads by itself
at(ride.Root.CFrame * CFrame.new(3, 0, 0))
CG.autoLoad(fake)
check("walking up to your camel loads it", ride:GetAttribute("Cargo") == "Waterskin" and attrs.Hand == "", ride:GetAttribute("Cargo"))
check("...with a log line", CG.log[#CG.log] == "Tester put Waterskin in their camel bags", CG.log[#CG.log])
check("the hands are empty again", char:FindFirstChild("Held_Waterskin") == nil)
-- the bags: tap to move
check("camel bags -> hand", CG.move(fake, "Camel", 1, "Hand") and ride:GetAttribute("Cargo") == "" and attrs.Hand == "Waterskin")
CG.autoLoad(fake)
check("things taken by hand never load by themselves", attrs.Hand == "Waterskin")
check("hand -> pocket refused for a big thing", not CG.move(fake, "Hand", 1, "Pocket") and attrs.Hand == "Waterskin")
check("hand -> camel bags", CG.move(fake, "Hand", 1, "Camel") and ride:GetAttribute("Cargo") == "Waterskin" and attrs.Hand == "")
CG.addToCamel(ride, "FeedSack")
check("camel bags -> hand again", CG.move(fake, "Camel", 2, "Hand") and attrs.Hand == "FeedSack")
local nLoose = #loose:GetChildren()
check("drop from the hand", CG.drop(fake, "Hand", 1) and attrs.Hand == "" and #loose:GetChildren() == nLoose + 1)
local dropped
for _, m in loose:GetChildren() do
	if m:GetAttribute("Item") == "FeedSack" and m:FindFirstChildOfClass("Highlight") then
		dropped = m
	end
end
check("a dropped thing glows", dropped ~= nil)
-- too far
at(ride.Root.CFrame * CFrame.new(0, 0, 60))
check("too far: no unloading", not CG.move(fake, "Camel", 1, "Hand") and ride:GetAttribute("Cargo") == "Waterskin")
-- drag something heavy
local barrel = CG.spawnLoose("WaterBarrel", (ride.Root.CFrame * CFrame.new(0, 0, 50)).Position)
at(CFrame.new(barrel.PrimaryPart.Position + Vector3.new(0, 3, 3)))
check("a water barrel is dragged", CG.pickUp(fake, barrel) and attrs.DragSpeed == 9, attrs.DragSpeed)
at(ride.Root.CFrame * CFrame.new(3, 0, 0))
CG.autoLoad(fake)
check("...and loads into your camel bags", ride:GetAttribute("Cargo") == "Waterskin,WaterBarrel" and attrs.DragSpeed == nil, ride:GetAttribute("Cargo"))
-- weight slows the camel
for _ = 1, 4 do
	CG.addToCamel(ride, "Salt")
end
check("110 kg on the camel: 10% slower", ride:GetAttribute("CargoKg") == 110 and ride:GetAttribute("LoadSpeed") == 0.9, ride:GetAttribute("LoadSpeed"))
CG.addToCamel(ride, "Salt")
check("a full camel refuses more", not CG.addToCamel(ride, "Rope"))
-- pockets
local smalls = {}
for k, id in { "Rope", "Torch", "Bandage", "Needle", "Dates" } do
	smalls[k] = CG.spawnLoose(id, (ride.Root.CFrame * CFrame.new(-30, 0, k * 2)).Position)
end
at(CFrame.new(smalls[1].PrimaryPart.Position + Vector3.new(0, 3, 0)))
for _, m in smalls do
	CG.pickUp(fake, m)
end
check("small things fill the 4 pockets, the 5th goes in the hand", attrs.Pocket == "Rope,Torch,Bandage,Needle" and attrs.Hand == "Dates", tostring(attrs.Pocket) .. " / " .. tostring(attrs.Hand))
check("1-4 swaps a pocket with a small thing in the hand", CG.equip(fake, 2) and attrs.Hand == "Torch" and attrs.Pocket == "Rope,Dates,Bandage,Needle")
check("stow refused when the pockets are full", not CG.stow(fake))
CG.drop(fake, "Hand", 1)
check("equip into an empty hand", CG.equip(fake, 1) and attrs.Hand == "Rope" and attrs.Pocket == "Dates,Bandage,Needle")
check("stow puts it back", CG.stow(fake) and attrs.Hand == "" and attrs.Pocket == "Dates,Bandage,Needle,Rope")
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
	local st = { camel = { items = { "Salt", "WaterBarrel" }, reach = true }, hand = { "Rope" }, pocket = { "Dates" } }
	local okF, err = pcall(BagPanel.fill, refs, st)
	check("camel bags fill", okF, err)
	check("8 camel tiles, a hand, 4 pockets", #refs.camel == 8 and refs.hand ~= nil and #refs.pocket == 4)
	check("a 2-slot thing takes two tiles", refs.camel[1].button.Size.X.Offset > BagPanel.TILE + 10 and not refs.camel[2].button.Visible and refs.map[refs.camel[1].button].id == "WaterBarrel")
	check("weight line", refs.info.Text == "55 / 150 kg  ·  Full speed", refs.info.Text)
	check("tap: camel -> pocket when the hand is busy", BagPanel.target({ kind = "Camel", id = "Spice" }, st) == "Pocket" and BagPanel.target({ kind = "Camel", id = "Salt" }, { hand = {}, pocket = {} }) == "Hand")
	check("tap: yours -> camel", BagPanel.target({ kind = "Pocket", id = "Dates" }, st) == "Camel" and BagPanel.target({ kind = "Hand", id = "Rope" }, st) == "Camel")
	BagPanel.fill(refs, { camel = { items = {}, reach = false }, hand = {}, pocket = {} })
	check("far from the camel says so", refs.far.Visible)
end
local Hotbar = require(Shared.Ui.Hotbar)
local okH, h = pcall(Hotbar.build, gui, false, 150)
check("hotbar builds", okH, h)
if okH then
	Hotbar.fill(h, { hand = { "Rope" }, pocket = { "Dates" }, near = true })
	check("hotbar: drop shows only with something in hand", h.drop.Visible)
	Hotbar.fill(h, { hand = {}, pocket = {}, near = false })
	check("hotbar: no drop with empty hands", not h.drop.Visible and #h.pocket == 4)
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

info(string.format("took %.1f s", os.clock() - t0))
CS.manual = false
for _, r in results do
	print(r)
end
print(string.format("STEP9 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
