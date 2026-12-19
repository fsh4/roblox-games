-- Step 6 cloud test: lobby shop (merchant NPC under his counter, purchase rules, saved supplies, client modules).
-- Run: python3 tools/cloud.py run tests/step6_shop.luau <version>
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local Shared = ReplicatedStorage.Shared
local Shop = require(Shared.Shop)
local Services = ServerScriptService.Server.Services

Workspace:SetAttribute("Mode", "Lobby")
local WS = require(Services.WorldService)
check("WorldService starts", pcall(WS.start))
local lobby = Workspace:FindFirstChild("Lobby")

-- map: the stall, its spot, eight shelf anchors, no proximity prompt any more
local spot, station, slots, prompts = nil, nil, {}, 0
local shelfParts, displayA = nil, nil
for _, d in lobby:GetDescendants() do
	if d.Name == "ShopkeeperSpot" then
		spot = d
	elseif d.Name == "Station" and d:GetAttribute("Station") == "Shop" then
		station = d
	elseif d.Name == "ShopItem" then
		slots[d:GetAttribute("Slot")] = d:GetAttribute("Item")
		shelfParts = shelfParts or {}
		table.insert(shelfParts, d)
	elseif d.Name == "ShopDisplay" then
		displayA = d
	elseif d:IsA("ProximityPrompt") and d.Name == "ShopPrompt" then
		prompts += 1
	end
end
check("shop stall has merchant spot + station", spot ~= nil and station ~= nil)
local slotOk = #slots == #Shop.ITEMS
for i, it in Shop.ITEMS do
	slotOk = slotOk and slots[i] == it.id
end
check("seven shelf anchors match the item list", slotOk, #slots)
check("counter tray between the merchant and the buyer", displayA and spot and station and (displayA.Position - spot.Position):Dot(spot.CFrame.LookVector) > 1.5 and (station.Position - displayA.Position):Dot(spot.CFrame.LookVector) > 1)
local behind = shelfParts ~= nil and #shelfParts == #Shop.ITEMS
for _, a in shelfParts or {} do
	local rel = spot.CFrame:PointToObjectSpace(a.Position)
	if rel.Z < 0.8 or math.abs(rel.X) > 5.5 then
		behind = false
	end
end
check("all goods shelved behind the merchant", behind)
check("spot faces the counter / courtyard", spot and station and (station.Position - spot.Position).Unit:Dot(spot.CFrame.LookVector) > 0.7)

local LS = require(Services.LobbyService)
LS.start()
for _, d in lobby:GetDescendants() do
	if d:IsA("ProximityPrompt") and d.Name == "ShopPrompt" then
		prompts += 1
	end
end
check("no SHOP proximity prompt", prompts == 0, prompts)

-- rules
check("canBuy: ok", Shop.canBuy(100, 0, "padlock") == true)
check("canBuy: poor", select(2, Shop.canBuy(5, 0, "padlock")) == "poor")
check("canBuy: full", select(2, Shop.canBuy(100, Shop.MAX_EACH, "torch")) == "full")
check("canBuy: unknown item", select(2, Shop.canBuy(100, 0, "sword")) == "item")
check("canBuy: non-string id", select(2, Shop.canBuy(100, 0, { 1 })) == "item")
local lines = true
for k in Shop.LINES do
	lines = lines and type(Shop.line(k)) == "string"
end
check("merchant has a line for every moment", lines)

-- merchant NPC (outfit from the Creator Store; plain rig fallback)
local SS = require(Services.ShopService)
local okS, eS = pcall(SS.start)
check("ShopService starts", okS, eS)
local merchant = spot and spot.Parent:FindFirstChild("Merchant")
check("merchant model exists", merchant ~= nil)

-- the goods: brick meshes on the counter anchors, outlined
local goodsF
local t0 = os.clock()
while os.clock() - t0 < 25 do
	goodsF = spot and spot.Parent:FindFirstChild("ShopGoods")
	if goodsF and #goodsF:GetChildren() >= 8 then
		break
	end
	task.wait(0.5)
end
check("goods meshes loaded (7)", goodsF ~= nil and #goodsF:GetChildren() == #Shop.ITEMS, goodsF and #goodsF:GetChildren())
if goodsF then
	local onPlate, lit = true, 0
	for _, m in goodsF:GetChildren() do
		local mp = m:FindFirstChild("root") :: MeshPart
		local a
		for _, d in spot.Parent:GetChildren() do
			if d.Name == "ShopItem" and d:GetAttribute("Item") == m:GetAttribute("Item") then
				a = d
			end
		end
		if m:FindFirstChildOfClass("Highlight") then
			lit += 1
		end
		if not mp or not a or math.abs((mp.Position.Y - mp.Size.Y / 2) - a.Position.Y) > 0.3 or ((mp.Position - a.Position) * Vector3.new(1, 0, 1)).Magnitude > 1 then
			onPlate = false
			print("OFF PLATE", m.Name, mp and mp.Position, a and a.Position)
		end
	end
	check("goods sit on their shelf anchors", onPlate)
	-- neighbours on a shelf must not overlap
	local boxes = {}
	for _, m in goodsF:GetChildren() do
		local cf, size = m:GetBoundingBox()
		table.insert(boxes, { n = m.Name, lo = cf.Position - size / 2, hi = cf.Position + size / 2 })
	end
	local clash = nil
	for i = 1, #boxes do
		for j = i + 1, #boxes do
			local a, b = boxes[i], boxes[j]
			if a.lo.X < b.hi.X - 0.05 and b.lo.X < a.hi.X - 0.05 and a.lo.Y < b.hi.Y - 0.05 and b.lo.Y < a.hi.Y - 0.05 and a.lo.Z < b.hi.Z - 0.05 and b.lo.Z < a.hi.Z - 0.05 then
				clash = a.n .. "/" .. b.n
			end
		end
	end
	check("shelved goods do not overlap", clash == nil, clash)
	check("every good has an outline", lit == #Shop.ITEMS, lit)
	local counter = 0
	for _, d in spot.Parent:GetChildren() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			counter += 1
		end
	end
	check("the stall is built from visible lobby parts", counter > 60, counter)
end
if merchant then
	local hum = merchant:FindFirstChildOfClass("Humanoid")
	local root = merchant:FindFirstChild("HumanoidRootPart")
	check("merchant is R15 with an Animator", hum and hum.RigType == Enum.HumanoidRigType.R15 and hum:FindFirstChildOfClass("Animator") ~= nil)
	check("merchant hidden below the counter", root and root.Anchored and root.Position.Y < spot.Position.Y - 2, root and string.format("%.1f vs %.1f", root.Position.Y, spot.Position.Y))
	local acc = 0
	for _, a in merchant:GetChildren() do
		if a:IsA("Accessory") then
			acc += 1
		end
	end
	check("merchant wears turban + beard", acc >= 2, acc)
	check("merchant has shirt + pants", merchant:FindFirstChildOfClass("Shirt") ~= nil and merchant:FindFirstChildOfClass("Pants") ~= nil)
	local head = merchant:FindFirstChild("Head")
	check("dynamic head with FaceControls", head and head:FindFirstChildWhichIsA("FaceControls", true) ~= nil)
	check("no Animate script (client drives him)", merchant:FindFirstChild("Animate") == nil)
	local okRig, MR = pcall(require, StarterPlayer.StarterPlayerScripts.Client.Controllers.MerchantRig)
	if okRig then
		local r = MR.new(merchant)
		local n = 0
		for _ in r.joints do
			n += 1
		end
		check("merchant joints found for the reach/place poses", n >= 5, n)
		r:Destroy()
	else
		check("MerchantRig loads", false, MR)
	end
end

-- purchases against a memory profile (a Folder stands in for the player; distance check skipped with no station)
local DS = require(Services.DataService)
local fake = Instance.new("Folder")
fake.Name = "Buyer"
DS.load(fake)
check("memory profile has Supplies", type(DS.get(fake).Supplies) == "table")
local ok1, r1 = SS.buy(fake, "padlock")
check("buy padlock: silver -40, padlock 1", ok1 and DS.get(fake).Silver == 60 and DS.get(fake).Supplies.padlock == 1 and fake:GetAttribute("Has_padlock") == 1, tostring(r1))
local ok2, r2 = SS.buy(fake, "padlock")
check("cooldown blocks spam", not ok2 and r2 == "busy", r2)
task.wait(0.3)
local okBad, rBad = SS.buy(fake, "sword")
check("unknown item refused", not okBad and rBad == "item", rBad)
for _ = 1, 4 do
	task.wait(0.3)
	SS.buy(fake, "padlock")
end
check("padlocks stop at the limit or the purse", DS.get(fake).Supplies.padlock <= Shop.MAX_EACH and DS.get(fake).Silver >= 0, string.format("%d padlocks, %d silver", DS.get(fake).Supplies.padlock, DS.get(fake).Silver))
task.wait(0.3)
local okP, rP = SS.buy(fake, "padlock")
check("poor buyer refused", not okP and (rP == "poor" or rP == "full"), rP)
local clean = DS.reconcile({ Silver = 10, Supplies = { rope = 3, torch = 3, sword = 2, water = 99, bell = "x" } })
check("reconcile keeps known supplies, caps them", clean.Supplies.torch == 3 and clean.Supplies.sword == nil and clean.Supplies.water == Shop.MAX_EACH and clean.Supplies.bell == nil)
check("v45: the rope is gone from the shop and paid back", Shop.BY_ID.rope == nil and clean.Supplies.rope == nil and clean.Silver == 10 + 3 * Shop.RETIRED.rope, clean.Silver)
check("v45: prices went up", Shop.BY_ID.water.price == 14 and Shop.BY_ID.padlock.price == 40 and Shop.BY_ID.shovel.price == 24 and Shop.BY_ID.bell.price == 28)

-- far buyer: a character away from the stall is refused
if station then
	local far = Instance.new("Model")
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Position = station.Position + Vector3.new(80, 0, 0)
	hrp.Parent = far
	local okF, rF, why = pcall(SS.buy, { Character = far }, "rope", station)
	check("far buyer refused", okF and rF == false and why == "far", tostring(why))
end

-- sound ids are numbers from the licensed libraries
local Sounds = require(Shared.Sounds)
local idsOk = true
for _, t in Sounds.MUSIC do idsOk = idsOk and type(t.id) == "number" end
for _, t in Sounds.AMBIENCE do idsOk = idsOk and type(t.id) == "number" end
check("sound ids present", idsOk and #Sounds.SFX.grunt == 3)

-- UI + client modules
local ShopPanel = require(Shared.Ui.ShopPanel)
local g = Instance.new("ScreenGui")
local okB, p = pcall(ShopPanel.build, g, false, Shop.ITEMS)
check("shop window builds with 7 picture tiles", okB and p.buy ~= nil and p.close ~= nil and #p.tiles == #Shop.ITEMS, not okB and p or nil)
if okB then
	local can = ShopPanel.fill(p, Shop.ITEMS, 7, function()
		return 0
	end, 5, 10)
	check("BUY greys when the purse is short", can == false and string.find(p.buyLabel.Text, "NEED") ~= nil, p.buyLabel.Text)
	local can2 = ShopPanel.fill(p, Shop.ITEMS, 1, function(id)
		return if id == "water" then 2 else 0
	end, 5, 100)
	check("tile shows how many you carry", can2 and p.tiles[1].badge.Visible and p.tiles[1].have.Text == "2" and not p.tiles[2].badge.Visible)
	local Theme = require(Shared.Ui.Theme)
	local icons = true
	for _, it in Shop.ITEMS do
		if not string.find(Theme.IMG["item_" .. it.id] or "", "^rbxassetid://%d+$") then
			icons = false
		end
	end
	check("every item has an icon", icons)
end
local okSub, sub = pcall(ShopPanel.subtitle, g, false)
check("merchant subtitle builds at the bottom", okSub and sub ~= nil, not okSub and sub or nil)
g:Destroy()
local Hud = require(Shared.Ui.Hud)
local hg = Instance.new("ScreenGui")
local hr = Hud.build(hg, { touch = false, journey = false })
check("lobby HUD has no Shop button (the stall is the shop)", hr.shop == nil and hg:FindFirstChild("ShopButton", true) == nil)
hg:Destroy()
local client = StarterPlayer.StarterPlayerScripts:FindFirstChild("Client")
for _, name in { "ShopController", "MerchantFace", "MerchantRig", "LobbyController", "SoundController", "SettingsController", "CamelController" } do
	local ok, err = pcall(require, client.Controllers[name])
	check("client module compiles: " .. name, ok, err)
end

print(table.concat(results, "\n"))
print(string.format("SUMMARY %d checks, %d failed", #results, failed))
return { failed }
