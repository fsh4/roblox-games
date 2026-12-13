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
for _, d in lobby:GetDescendants() do
	if d.Name == "ShopkeeperSpot" then
		spot = d
	elseif d.Name == "Station" and d:GetAttribute("Station") == "Shop" then
		station = d
	elseif d.Name == "ShopItem" then
		slots[d:GetAttribute("Slot")] = d:GetAttribute("Item")
	elseif d:IsA("ProximityPrompt") and d.Name == "ShopPrompt" then
		prompts += 1
	end
end
check("shop stall has merchant spot + station", spot ~= nil and station ~= nil)
local slotOk = #slots == #Shop.ITEMS
for i, it in Shop.ITEMS do
	slotOk = slotOk and slots[i] == it.id
end
check("eight shelf anchors match the item list", slotOk, #slots)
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
check("canBuy: full", select(2, Shop.canBuy(100, Shop.MAX_EACH, "rope")) == "full")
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

-- brick meshes (stall + goods) loaded from the uploaded Model assets
local stall
local t0 = os.clock()
while os.clock() - t0 < 25 do
	stall = spot and spot.Parent:FindFirstChild("StallMesh")
	if stall and #stall:GetChildren() >= 10 then
		break
	end
	task.wait(0.5)
end
check("stall mesh loaded (body + lantern glow)", stall ~= nil and stall:FindFirstChild("root") ~= nil and stall:FindFirstChild("root_glow2") ~= nil)
if stall then
	local origin = spot.Parent:FindFirstChild("ShopModel")
	local body = stall:FindFirstChild("root") :: MeshPart
	local glow = stall:FindFirstChild("root_glow2") :: MeshPart
	print("STALL yaw", stall:GetAttribute("Yaw"), "body", body.Position, body.Size, "glow", glow.Position, "origin", origin.Position)
	local bottom = body.Position.Y - body.Size.Y / 2
	check("stall mesh stands on the ground", math.abs(bottom - origin.Position.Y) < 0.3, string.format("%.2f vs %.2f", bottom, origin.Position.Y))
	local toStation = (station.Position - origin.Position) * Vector3.new(1, 0, 1)
	check("stall lanterns face the buyer", (glow.Position - body.Position):Dot(toStation.Unit) > 0.3)
	check("stall mesh is not huge or tiny", math.abs(body.Size.X - 19.58) < 0.5 or math.abs(body.Size.Z - 19.58) < 0.5, tostring(body.Size))
	local goods, onShelf = 0, true
	for _, m in stall:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("Item") then
			goods += 1
			local mp = m:FindFirstChild("root") :: MeshPart
			local a
			for _, d in spot.Parent:GetChildren() do
				if d.Name == "ShopItem" and d:GetAttribute("Item") == m:GetAttribute("Item") then
					a = d
				end
			end
			if not mp or not a or math.abs((mp.Position.Y - mp.Size.Y / 2) - a.Position.Y) > 0.25 or ((mp.Position - a.Position) * Vector3.new(1, 0, 1)).Magnitude > 1 then
				onShelf = false
				print("OFF SHELF", m.Name, mp and mp.Position, a and a.Position)
			end
		end
	end
	check("eight goods meshes", goods == 8, goods)
	check("goods sit on their shelf anchors", onShelf)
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
end

-- purchases against a memory profile (a Folder stands in for the player; distance check skipped with no station)
local DS = require(Services.DataService)
local fake = Instance.new("Folder")
fake.Name = "Buyer"
DS.load(fake)
check("memory profile has Supplies", type(DS.get(fake).Supplies) == "table")
local ok1, r1 = SS.buy(fake, "padlock")
check("buy padlock: silver -30, padlock 1", ok1 and DS.get(fake).Silver == 70 and DS.get(fake).Supplies.padlock == 1 and fake:GetAttribute("Has_padlock") == 1, tostring(r1))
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
local clean = DS.reconcile({ Supplies = { rope = 3, sword = 2, water = 99, bell = "x" } })
check("reconcile keeps known supplies, caps them", clean.Supplies.rope == 3 and clean.Supplies.sword == nil and clean.Supplies.water == Shop.MAX_EACH and clean.Supplies.bell == nil)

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
local okB, p = pcall(ShopPanel.build, g, false)
check("shop panel builds", okB and p.buy ~= nil and p.leave ~= nil and p.card ~= nil, not okB and p or nil)
if okB then
	local can = ShopPanel.fill(p, Shop.ITEMS[7], 0, 5, 10, 7, 8)
	check("card greys BUY when the purse is short", can == false and p.price.Text == "30")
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
for _, name in { "ShopController", "MerchantFace", "LobbyController", "SoundController", "SettingsController", "CamelController" } do
	local ok, err = pcall(require, client.Controllers[name])
	check("client module compiles: " .. name, ok, err)
end

print(table.concat(results, "\n"))
print(string.format("SUMMARY %d checks, %d failed", #results, failed))
return { failed }
