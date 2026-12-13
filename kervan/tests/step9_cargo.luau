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
local _, stop = fill("Ride", { "Waterskin", "Waterskin", "Waterskin", "Waterskin", "Waterskin" })
check("your camel: 4 slots", stop == "Waterskin")
local r = fill("Ride", { "WaterBarrel", "Salt", "Carpet" })
check("your camel takes 70 kg (up to 120%)", #r == 3 and Cargo.kg(r) == 70, Cargo.kg(r))
check("past 120% is too heavy", select(2, Cargo.canAdd("Ride", { "WaterBarrel" }, "WaterBarrel")) == "heavy" and select(2, Cargo.canAdd("Ride", { "WaterBarrel", "Salt", "Salt" }, "Rope")) == "room")
local p = fill("Pack", { "WaterBarrel", "WaterBarrel", "Salt", "Salt", "Salt", "Salt" })
check("pack camel: 8 slots, 140 kg", #p == 6 and Cargo.used("Pack", p) == 8)
check("hands: 2 small", Cargo.canAdd("Hand", { "Rope" }, "Torch") and not Cargo.canAdd("Hand", { "Rope", "Torch" }, "Bandage"))
check("hands: 1 big", Cargo.canAdd("Hand", {}, "Waterskin") and not Cargo.canAdd("Hand", { "Waterskin" }, "Rope"))
check("hands drag one heavy thing", Cargo.canAdd("Hand", {}, "WaterBarrel") and Cargo.dragging({ "WaterBarrel" }) and not Cargo.dragging({ "Waterskin" }))
check("backpack: small only, 3 slots", select(2, Cargo.canAdd("Back", {}, "Waterskin")) == "small" and select(2, Cargo.canAdd("Back", { "Rope", "Torch", "Bandage" }, "Needle")) == "room")
check("E3 speed: <=50% full, <=100% -10%, more -30%", Cargo.speedFactor(30, 60) == 1 and Cargo.speedFactor(45, 60) == 0.9 and Cargo.speedFactor(66, 60) == 0.7)
check("speed text", Cargo.speedText(30, 60) == "Full speed" and Cargo.speedText(45, 60) == "10% slower")
check("encode / decode", table.concat(Cargo.decode(Cargo.encode({ "Rope", "Silk" })), ",") == "Rope,Silk" and #Cargo.decode("Rope,Nope,") == 1)

-- any load that fits by the rules also fits on the camel's back
local rng = Random.new(7)
local layoutBad = 0
for _ = 1, 3000 do
	local kind = if rng:NextNumber() < 0.5 then "Ride" else "Pack"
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
		slotOk = slotOk and math.abs(s[1]) > 0.5 and s[2] > 4 and s[2] < 8
	end
end
check("slot places: one per slot, on the back or flanks", slotOk)

-- the world: loot and the pack camel ----------------------------------------------------------------------
local loose = Workspace:FindFirstChild("Loose")
check("loose things folder", loose ~= nil)
local campLoose, promptsOk, n = 0, true, 0
for _, m in loose:GetChildren() do
	n += 1
	local pr = m.PrimaryPart and m.PrimaryPart:FindFirstChild("Take")
	promptsOk = promptsOk and pr ~= nil and pr:IsA("ProximityPrompt") and m:GetAttribute("Item") ~= nil
	local site = m:GetAttribute("Site")
	local plc = site and JS.state.plan.places[site]
	if plc and plc.kind == "StartCamp" then
		campLoose += 1
	end
end
info("loose things at boot: " .. n)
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
			table.insert(out, m:GetAttribute("Anchor") .. m:GetAttribute("Item"))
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

local pack = CS.packCamel()
check("pack camel leaves with water and feed", pack and pack:GetAttribute("Cargo") == "Waterskin,Waterskin,FeedSack", pack and pack:GetAttribute("Cargo"))
check("pack camel load speed published", pack and pack:GetAttribute("LoadSpeed") == 1 and pack:GetAttribute("CargoKg") == 30)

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
CG.registerCamel(ride, "Ride")
local ownedBy = CS.ownedBy
CS.ownedBy = function(pl)
	if pl == fake then
		return ride
	end
	return ownedBy(pl)
end

local thing = CG.spawnLoose("Waterskin", (start * CFrame.new(40, 0, -30)).Position)
at(CFrame.new(thing.PrimaryPart.Position + Vector3.new(0, 3, 3)))
local logN = #CG.log
check("pick up a thing", CG.pickUp(fake, thing) and attrs.Hand == "Waterskin" and thing.Parent == nil, attrs.Hand)
check("it shows in the hands", char:FindFirstChild("Held_Waterskin") ~= nil)
check("pick up writes a log line", CG.log[#CG.log] == "Tester picked up Waterskin", CG.log[#CG.log])
local farThing = CG.spawnLoose("Rope", (start * CFrame.new(40, 0, -80)).Position)
check("no picking up from afar", not CG.pickUp(fake, farThing) and farThing.Parent ~= nil)
-- walk to your camel: it loads by itself
at(ride.Root.CFrame * CFrame.new(3, 0, 0))
CG.autoLoad(fake)
check("walking up to your camel loads it", ride:GetAttribute("Cargo") == "Waterskin" and attrs.Hand == "", ride:GetAttribute("Cargo"))
check("...with a log line", CG.log[#CG.log] == "Tester put Waterskin on their camel", CG.log[#CG.log])
check("the hands are empty again", char:FindFirstChild("Held_Waterskin") == nil)
-- the pack camel: in reach, move a thing over
pack.Root.CFrame = ride.Root.CFrame * CFrame.new(-6, 0, 0)
check("move your camel -> pack camel", CG.move(fake, "Ride", 1, "Pack") and ride:GetAttribute("Cargo") == "" and pack:GetAttribute("Cargo") == "Waterskin,Waterskin,FeedSack,Waterskin")
check("take from the pack camel into the hands", CG.move(fake, "Pack", 3, "Hand") and attrs.Hand == "FeedSack")
CG.autoLoad(fake)
check("things taken by hand never load by themselves", attrs.Hand == "FeedSack")
check("hands -> backpack refused for a big thing", not CG.move(fake, "Hand", 1, "Back") and attrs.Hand == "FeedSack")
local nLoose = #loose:GetChildren()
check("drop from the hands", CG.drop(fake, "Hand", 1) and attrs.Hand == "" and #loose:GetChildren() == nLoose + 1)
local dropped
for _, m in loose:GetChildren() do
	if m:GetAttribute("Item") == "FeedSack" and m:FindFirstChildOfClass("Highlight") then
		dropped = m
	end
end
check("a dropped thing glows", dropped ~= nil)
-- too far
at(ride.Root.CFrame * CFrame.new(0, 0, 60))
check("too far: no unloading", not CG.move(fake, "Pack", 1, "Hand") and string.find(pack:GetAttribute("Cargo"), "Waterskin") ~= nil)
-- drag something heavy
local barrel = CG.spawnLoose("WaterBarrel", (ride.Root.CFrame * CFrame.new(0, 0, 50)).Position)
at(CFrame.new(barrel.PrimaryPart.Position + Vector3.new(0, 3, 3)))
check("a water barrel is dragged", CG.pickUp(fake, barrel) and attrs.DragSpeed == Cargo.DRAG_SPEED, attrs.DragSpeed)
at(ride.Root.CFrame * CFrame.new(3, 0, 0))
CG.autoLoad(fake)
check("...and loads onto your camel", ride:GetAttribute("Cargo") == "WaterBarrel" and attrs.DragSpeed == nil, ride:GetAttribute("Cargo"))
-- weight slows the camel
for _ = 1, 2 do
	CG.addToCamel(ride, "Salt")
end
check("70 kg on your camel: 30% slower", ride:GetAttribute("CargoKg") == 70 and ride:GetAttribute("LoadSpeed") == 0.7, ride:GetAttribute("LoadSpeed"))
check("a full camel refuses more", not CG.addToCamel(ride, "Rope"))
-- the backpack
local smalls = {}
for k, id in { "Rope", "Torch", "Bandage", "Needle" } do
	smalls[k] = CG.spawnLoose(id, (ride.Root.CFrame * CFrame.new(-30, 0, k * 2)).Position)
end
at(CFrame.new(smalls[1].PrimaryPart.Position + Vector3.new(0, 3, 0)))
for _, m in smalls do
	CG.pickUp(fake, m)
end
check("2 small in the hands, the rest in the backpack", attrs.Hand == "Rope,Torch" and attrs.Back == "Bandage,Needle", tostring(attrs.Hand) .. " / " .. tostring(attrs.Back))
-- a camel that leaves drops its load
local leaving = CS.spawn("Ride", start * CFrame.new(70, 0, 0), nil).model
CG.registerCamel(leaving, "Ride")
CG.addToCamel(leaving, "Silk")
local before = #loose:GetChildren()
CS.despawn(leaving)
check("a camel that leaves drops its load on the road", #loose:GetChildren() == before + 1)
CS.ownedBy = ownedBy

-- bag panel ---------------------------------------------------------------------------------------------------
local BagPanel = require(Shared.Ui.BagPanel)
local gui = Instance.new("ScreenGui")
local okB, refs = pcall(BagPanel.build, gui, false)
check("bag panel builds", okB, refs)
if okB then
	local okF, err = pcall(BagPanel.fill, refs, {
		holders = {
			Ride = { items = { "WaterBarrel", "Salt" }, reach = true },
			Pack = { items = { "Waterskin", "Carpet" }, reach = false },
			Hand = { items = { "Rope" }, reach = true },
			Back = { items = {}, reach = true },
		},
		sel = { kind = "Ride", index = 1 },
		log = { "a", "b" },
	})
	check("bag panel fills", okF, err)
	local row = refs.rows.Ride
	check("a 2-slot thing takes two tiles", row.tiles[1].button.Size.X.Offset > BagPanel.TILE + 10 and not row.tiles[2].button.Visible and row.slotItem[1] == 1 and row.slotItem[3] == 2)
	check("bag rows: 4 / 8 / 2 / 3 tiles", #refs.rows.Ride.tiles == 4 and #refs.rows.Pack.tiles == 8 and #refs.rows.Hand.tiles == 2 and #refs.rows.Back.tiles == 3)
	check("chosen thing: name and the ways it can go", refs.title.Text == "Water Barrel" and refs.actions.Pack.Visible and refs.actions.Drop.Visible and not refs.actions.Ride.Visible)
	check("too far shows on the row", refs.rows.Pack.far.Text == "too far away")
	check("weight line", refs.rows.Ride.info.Text == "55 / 60 kg  ·  10% slower", refs.rows.Ride.info.Text)
end
gui:Destroy()

-- the camel look carries cargo ------------------------------------------------------------------------------
local look = Camel.visual("Pack")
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

info(string.format("took %.1f s", os.clock() - t0))
CS.manual = false
for _, r in results do
	print(r)
end
print(string.format("STEP9 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
